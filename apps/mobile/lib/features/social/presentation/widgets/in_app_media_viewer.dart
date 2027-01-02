import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/glass_widgets.dart';
import '../../../../core/widgets/sprintx_alert_toast.dart';
import '../../domain/social_models.dart';

/// Heuristic to skip noisy raw picker filenames (`1000000022.jpg`, `IMG_1234.png`)
/// so uploaded photos render clean & full-bleed like X/Threads.
bool isMeaningfulMediaCaption(String? caption) {
  if (caption == null) return false;
  final c = caption.trim();
  if (c.isEmpty) return false;
  final lower = c.toLowerCase();
  final looksLikeFile = RegExp(
    r'\.(jpe?g|png|webp|gif|heic|bmp|mp4|mov|mkv|webm)$',
    caseSensitive: false,
  ).hasMatch(lower);
  return !looksLikeFile;
}

/// Global token identifying whichever video currently owns audio (prevents multiple
/// ExoPlayer instances inside `IndexedStack` from triggering `AUDIOFOCUS_LOSS = -1`).
final ValueNotifier<Object?> _activeAudioOwner = ValueNotifier<Object?>(null);

/// Global pause signal incremented whenever a full/detail video opens above the feed.
final ValueNotifier<int> _backgroundFeedPauseDepth = ValueNotifier<int>(0);

VideoPlayerController? _createVideoController(ThreadVideoMedia video) {
  final uriStr = video.contentUri?.trim();
  final localPath = video.localPath?.trim();
  final options = VideoPlayerOptions(mixWithOthers: true);
  if (uriStr != null && (uriStr.startsWith('https://') || uriStr.startsWith('http://'))) {
    return VideoPlayerController.networkUrl(Uri.parse(uriStr), videoPlayerOptions: options);
  }
  if (!kIsWeb && localPath != null && localPath.isNotEmpty) {
    final file = File(localPath);
    if (file.existsSync()) {
      return VideoPlayerController.file(file, videoPlayerOptions: options);
    }
  }
  if (!kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      uriStr != null &&
      uriStr.startsWith('content://')) {
    return VideoPlayerController.contentUri(Uri.parse(uriStr), videoPlayerOptions: options);
  }
  return null;
}

/// Real **X / Threads-style inline auto-playing video player** supporting:
/// - **Landscape (`16:9`) & Portrait (`9:16` / `4:5`) & Square (`1:1`)** aspect ratios seamlessly!
/// - Muted looping autoplay on feeds (`autoPlay: true`, `initialMuted: true`).
/// - Minimal translucent countdown pill (`0:24`) + Mute/Unmute toggle.
/// - Tap video body → **Full-Screen uncropped in-app player with scrubbing**.
/// - Future-ready for AWS S3 / CloudFront `https://` URLs via `networkUrl`.
class SprintXInlineVideoPlayer extends StatefulWidget {
  const SprintXInlineVideoPlayer({
    super.key,
    required this.video,
    this.maxHeight = 340,
    this.borderRadius = 18,
    this.autoPlay = true,
    this.initialMuted = true,
    this.isForegroundDetail = false,
  });

  final ThreadVideoMedia video;
  final double maxHeight;
  final double borderRadius;
  final bool autoPlay;
  final bool initialMuted;
  final bool isForegroundDetail;

  @override
  State<SprintXInlineVideoPlayer> createState() => _SprintXInlineVideoPlayerState();
}

class _SprintXInlineVideoPlayerState extends State<SprintXInlineVideoPlayer> {
  final Object _ownerToken = Object();
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _failed = false;
  late bool _muted;

  @override
  void initState() {
    super.initState();
    _muted = widget.initialMuted;
    _activeAudioOwner.addListener(_onAudioOwnerChanged);
    if (!widget.isForegroundDetail) {
      _backgroundFeedPauseDepth.addListener(_onBackgroundPauseChanged);
    } else {
      // Defer notifying feed players cleanly after build
      Future.microtask(() {
        _backgroundFeedPauseDepth.value += 1;
      });
    }
    _initPlayer();
  }

  void _onAudioOwnerChanged() {
    if (!mounted) return;
    final ctrl = _controller;
    if (ctrl == null || !_initialized) return;
    if (!_muted && _activeAudioOwner.value != _ownerToken) {
      setState(() => _muted = true);
      ctrl.setVolume(0.0);
    }
  }

  void _onBackgroundPauseChanged() {
    final ctrl = _controller;
    if (ctrl == null || !_initialized || widget.isForegroundDetail) return;
    if (_backgroundFeedPauseDepth.value > 0) {
      if (ctrl.value.isPlaying) ctrl.pause();
    } else if (widget.autoPlay && mounted && !ctrl.value.isPlaying) {
      ctrl.play();
    }
  }

  @override
  void didUpdateWidget(covariant SprintXInlineVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.video.contentUri != widget.video.contentUri ||
        oldWidget.video.localPath != widget.video.localPath) {
      _disposeController();
      _initPlayer();
    }
  }

  void _disposeController() {
    _controller?.removeListener(_onControllerTick);
    _controller?.dispose();
    _controller = null;
    _initialized = false;
    _failed = false;
  }

  void _onControllerTick() {
    if (!mounted) return;
    // Rebuild minimally for smooth countdown pill updates
    setState(() {});
  }

  Future<void> _initPlayer() async {
    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (isTest || !widget.video.hasRealSource) {
      return;
    }
    try {
      final ctrl = _createVideoController(widget.video);
      if (ctrl == null) {
        if (mounted) setState(() => _failed = true);
        return;
      }
      _controller = ctrl;
      await ctrl.initialize();
      await ctrl.setLooping(true);
      if (!_muted) {
        _activeAudioOwner.value = _ownerToken;
      }
      await ctrl.setVolume(_muted ? 0.0 : 1.0);
      final pausedByForeground =
          !widget.isForegroundDetail && _backgroundFeedPauseDepth.value > 0;
      if (widget.autoPlay && !pausedByForeground) {
        await ctrl.play();
      }
      ctrl.addListener(_onControllerTick);
      if (mounted) {
        setState(() {
          _initialized = true;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _initialized = false;
        });
      }
    }
  }

  void _toggleMute() {
    final ctrl = _controller;
    if (ctrl == null || !_initialized) return;
    setState(() => _muted = !_muted);
    if (!_muted) {
      _activeAudioOwner.value = _ownerToken;
    } else if (_activeAudioOwner.value == _ownerToken) {
      _activeAudioOwner.value = null;
    }
    ctrl.setVolume(_muted ? 0.0 : 1.0);
  }

  String _formatDuration(Duration d) {
    final totalSec = d.inSeconds.clamp(0, 3599);
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _activeAudioOwner.removeListener(_onAudioOwnerChanged);
    if (_activeAudioOwner.value == _ownerToken) {
      _activeAudioOwner.value = null;
    }
    if (!widget.isForegroundDetail) {
      _backgroundFeedPauseDepth.removeListener(_onBackgroundPauseChanged);
    } else {
      Future.microtask(() {
        if (_backgroundFeedPauseDepth.value > 0) {
          _backgroundFeedPauseDepth.value -= 1;
        }
      });
    }
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;

    // Seed demo video fallback (no real local file/URI yet) OR widget test mode
    if (!widget.video.hasRealSource || _failed || (!_initialized && ctrl == null)) {
      return GestureDetector(
        onTap: () => showInAppVideoPreview(context, widget.video),
        child: Container(
          height: 178,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF090814), Color(0xFF1E1B4B), Color(0xFF0C4A6E)],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                      ),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        widget.video.title ?? widget.video.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.video.hasRealSource
                          ? 'Tap to open video player'
                          : 'Sample demo clip · Upload a video to autoplay',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.68), fontSize: 11),
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.56),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '0:${widget.video.durationSeconds.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Loading real ExoPlayer / AVPlayer first frame
    if (!_initialized || ctrl == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: Container(
          height: 220,
          width: double.infinity,
          color: const Color(0xFF090814),
          child: const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: Color(0xFF8B5CF6),
            ),
          ),
        ),
      );
    }

    // Real hardware-decoded frame — seamlessly matches Landscape 16:9 AND Portrait 9:16!
    final rawAr = ctrl.value.aspectRatio;
    final safeAr = (rawAr.isFinite && rawAr > 0) ? rawAr : (16 / 9);
    // Clamp tall portrait reels inside feed nicely (0.78 = ~4:5 vertical, 1.91 = wide landscape)
    final displayAr = safeAr.clamp(0.78, 1.91);
    final videoSize = ctrl.value.size;
    final remaining = ctrl.value.duration - ctrl.value.position;

    return GestureDetector(
      onTap: () async {
        final wasPlaying = ctrl.value.isPlaying;
        await ctrl.pause();
        if (context.mounted) {
          await showInAppVideoPreview(context, widget.video);
        }
        if (mounted && wasPlaying && widget.autoPlay) {
          await ctrl.play();
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: widget.maxHeight),
          child: Container(
            width: double.infinity,
            color: Colors.black,
            child: AspectRatio(
              aspectRatio: displayAr,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Edge-to-edge crisp fill with zero black bars on both portrait & landscape!
                  FittedBox(
                    fit: BoxFit.cover,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: videoSize.width > 0 ? videoSize.width : 1280,
                      height: videoSize.height > 0 ? videoSize.height : 720,
                      child: VideoPlayer(ctrl),
                    ),
                  ),
                  // Subtle bottom scrim so duration & mute icons pop clearly on bright video frames
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 56,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.56),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Bottom-left remaining time pill (X / Instagram style)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.58),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _formatDuration(
                            remaining.isNegative ? Duration.zero : remaining,
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Bottom-right Mute / Unmute circle button
                  Positioned(
                    right: 10,
                    bottom: 8,
                    child: GestureDetector(
                      onTap: _toggleMute,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                    ),
                  ),
                  // Subtle top-right orientation/fullscreen affordance
                  Positioned(
                    top: 10,
                    right: 10,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.48),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Icon(
                          Icons.open_in_full_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-bleed swipeable image carousel shared cleanly by **Home `ThreadPostRow`**
/// and **`ArticleDetailScreen`** (with tap-to-zoom in-app viewer!).
class SprintXMediaCarousel extends StatefulWidget {
  const SprintXMediaCarousel({
    super.key,
    required this.images,
    this.height = 224,
    this.borderRadius = 18,
  });

  final List<ThreadImageMedia> images;
  final double height;
  final double borderRadius;

  @override
  State<SprintXMediaCarousel> createState() => _SprintXMediaCarouselState();
}

class _SprintXMediaCarouselState extends State<SprintXMediaCarousel> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradients = const [
      [Color(0xFF4C1D95), Color(0xFF4F46E5), Color(0xFF0EA5E9)],
      [Color(0xFF581C87), Color(0xFF9333EA), Color(0xFF7C3AED)],
      [Color(0xFF065F46), Color(0xFF0D9488), Color(0xFF0891B2)],
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: widget.images.length,
              onPageChanged: (idx) => setState(() => _page = idx),
              itemBuilder: (context, idx) {
                final media = widget.images[idx];
                final grad = gradients[idx % gradients.length];
                final caption = isMeaningfulMediaCaption(media.caption) ? media.caption! : null;

                // Uploaded user photo bytes → FULL-BLEED edge-to-edge (exact X/Threads feel!)
                if (media.bytes != null) {
                  return GestureDetector(
                    onTap: () => showInAppImageViewer(
                      context,
                      widget.images,
                      initialIndex: idx,
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(
                          media.bytes!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (_, _, _) => Container(
                            color: const Color(0xFF121122),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: Colors.white54,
                              size: 36,
                            ),
                          ),
                        ),
                        if (caption != null)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(12, 24, 12, 12),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.68),
                                  ],
                                ),
                              ),
                              child: Text(
                                caption,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }

                // Editorial bundled asset slide (seed demo showcase)
                return GestureDetector(
                  onTap: () => showInAppImageViewer(
                    context,
                    widget.images,
                    initialIndex: idx,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: grad,
                      ),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        if (media.assetPath != null)
                          Container(
                            width: 82,
                            height: 82,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Image.asset(
                              media.assetPath!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.auto_awesome_rounded,
                                color: Colors.white,
                                size: 32,
                              ),
                            ),
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            caption ?? 'SprintX Highlight',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              height: 1.28,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (widget.images.length > 1)
              Positioned(
                top: 10,
                right: 10,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.52),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${_page + 1} / ${widget.images.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            if (widget.images.length > 1)
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(widget.images.length, (i) {
                      final active = i == _page;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: active ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active ? Colors.white : Colors.white.withValues(alpha: 0.50),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen **In-App Zoomable Image Gallery Viewer** (pinch-to-zoom + swipe).
Future<void> showInAppImageViewer(
  BuildContext context,
  List<ThreadImageMedia> images, {
  int initialIndex = 0,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _InAppImageGalleryScreen(images: images, initialIndex: initialIndex),
    ),
  );
}

class _InAppImageGalleryScreen extends StatefulWidget {
  const _InAppImageGalleryScreen({
    required this.images,
    required this.initialIndex,
  });

  final List<ThreadImageMedia> images;
  final int initialIndex;

  @override
  State<_InAppImageGalleryScreen> createState() => _InAppImageGalleryScreenState();
}

class _InAppImageGalleryScreenState extends State<_InAppImageGalleryScreen> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.images.length - 1);
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.images[_index];
    final caption = isMeaningfulMediaCaption(current.caption) ? current.caption : null;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: widget.images.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, idx) {
                final m = widget.images[idx];
                Widget img;
                if (m.bytes != null) {
                  img = Image.memory(m.bytes!, fit: BoxFit.contain);
                } else if (m.assetPath != null) {
                  img = Image.asset(m.assetPath!, fit: BoxFit.contain);
                } else {
                  img = const Icon(Icons.image_outlined, color: Colors.white54, size: 64);
                }
                return Center(
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: img,
                  ),
                );
              },
            ),
            Positioned(
              top: 10,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${_index + 1} / ${widget.images.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.56),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            if (caption != null)
              Positioned(
                bottom: 20,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Opens **Full-Screen Uncropped In-App Video Player** (exact native portrait / landscape ratio,
/// play/pause, mute/unmute, scrubbing bar).
Future<void> showInAppVideoPreview(BuildContext context, ThreadVideoMedia video) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _FullScreenVideoPlayerScreen(video: video),
    ),
  );
}

class _FullScreenVideoPlayerScreen extends StatefulWidget {
  const _FullScreenVideoPlayerScreen({required this.video});

  final ThreadVideoMedia video;

  @override
  State<_FullScreenVideoPlayerScreen> createState() => _FullScreenVideoPlayerScreenState();
}

class _FullScreenVideoPlayerScreenState extends State<_FullScreenVideoPlayerScreen> {
  final Object _ownerToken = Object();
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _failed = false;
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      _backgroundFeedPauseDepth.value += 1;
      _activeAudioOwner.value = _ownerToken;
    });
    _init();
  }

  Future<void> _init() async {
    final isTest = !kIsWeb && const bool.fromEnvironment('FLUTTER_TEST');
    if (isTest || !widget.video.hasRealSource) {
      setState(() => _failed = true);
      return;
    }
    try {
      final ctrl = _createVideoController(widget.video);
      if (ctrl == null) {
        if (mounted) setState(() => _failed = true);
        return;
      }
      _controller = ctrl;
      await ctrl.initialize();
      await ctrl.setLooping(true);
      await ctrl.setVolume(1.0);
      await ctrl.play();
      ctrl.addListener(_onTick);
      if (mounted) setState(() => _initialized = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  String _fmt(Duration d) {
    final sec = d.inSeconds.clamp(0, 3599);
    return '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    if (_activeAudioOwner.value == _ownerToken) {
      _activeAudioOwner.value = null;
    }
    Future.microtask(() {
      if (_backgroundFeedPauseDepth.value > 0) {
        _backgroundFeedPauseDepth.value -= 1;
      }
    });
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_failed)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.videocam_off_outlined, color: Colors.white54, size: 52),
                      const SizedBox(height: 12),
                      Text(
                        widget.video.hasRealSource
                            ? 'Could not decode this video on device.'
                            : 'Sample demo video — upload a real video from Create to play it here.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
              )
            else if (!_initialized || ctrl == null)
              const Center(child: CircularProgressIndicator(color: Color(0xFF8B5CF6)))
            else
              GestureDetector(
                onTap: () {
                  if (ctrl.value.isPlaying) {
                    ctrl.pause();
                  } else {
                    ctrl.play();
                  }
                  setState(() {});
                },
                child: Center(
                  child: AspectRatio(
                    aspectRatio: ctrl.value.aspectRatio.isFinite && ctrl.value.aspectRatio > 0
                        ? ctrl.value.aspectRatio
                        : 16 / 9,
                    child: VideoPlayer(ctrl),
                  ),
                ),
              ),
            // Top bar
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isMeaningfulMediaCaption(widget.video.title)
                          ? widget.video.title!
                          : 'Video',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.56),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            // Bottom controls (scrubber + play/pause + mute)
            if (_initialized && ctrl != null)
              Positioned(
                left: 16,
                right: 16,
                bottom: 18,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    VideoProgressIndicator(
                      ctrl,
                      allowScrubbing: true,
                      colors: const VideoProgressColors(
                        playedColor: Color(0xFF8B5CF6),
                        bufferedColor: Colors.white30,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            if (ctrl.value.isPlaying) {
                              ctrl.pause();
                            } else {
                              ctrl.play();
                            }
                            setState(() {});
                          },
                          icon: Icon(
                            ctrl.value.isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_filled_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${_fmt(ctrl.value.position)} / ${_fmt(ctrl.value.duration)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () {
                            setState(() => _muted = !_muted);
                            ctrl.setVolume(_muted ? 0.0 : 1.0);
                          },
                          icon: Icon(
                            _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Opens **ANY file (`PDF`, `TXT`, `MD`, `CSV`, `JSON`, `PNG/JPG`, `DOC/PPT/XLS`, etc.)**
/// strictly **inside SprintX** — zero external app redirects!
Future<void> openInAppFilePreview(BuildContext context, ThreadDocMedia doc) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => InAppFilePreviewScreen(doc: doc),
    ),
  );
}

class InAppFilePreviewScreen extends StatelessWidget {
  const InAppFilePreviewScreen({super.key, required this.doc});

  final ThreadDocMedia doc;

  bool get _isPdf => doc.extension.toUpperCase() == 'PDF';
  bool get _isImage =>
      const {'PNG', 'JPG', 'JPEG', 'WEBP', 'GIF'}.contains(doc.extension.toUpperCase());
  bool get _isText => const {
        'TXT',
        'MD',
        'CSV',
        'JSON',
        'LOG',
        'XML',
        'YAML',
        'YML',
      }.contains(doc.extension.toUpperCase());

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final subColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final bytes = doc.bytes;

    Widget body;
    if (_isPdf && bytes != null && bytes.isNotEmpty) {
      // Real multi-page PDF viewer natively inside Flutter via `printing`!
      body = PdfPreview(
        build: (_) async => bytes,
        pdfFileName: doc.fileName,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        allowPrinting: true,
        allowSharing: true,
      );
    } else if (_isImage && bytes != null && bytes.isNotEmpty) {
      body = Center(
        child: InteractiveViewer(
          minScale: 1.0,
          maxScale: 4.0,
          child: Image.memory(bytes, fit: BoxFit.contain),
        ),
      );
    } else if (_isText && bytes != null && bytes.isNotEmpty) {
      final content = utf8.decode(bytes, allowMalformed: true);
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: GlassContainer(
          borderRadius: 20,
          blurSigma: 20,
          boxShadow: const [],
          padding: const EdgeInsets.all(16),
          child: SelectableText(
            content,
            style: TextStyle(
              fontSize: 13,
              height: 1.55,
              color: titleColor,
            ),
          ),
        ),
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GlassContainer(
            borderRadius: 24,
            blurSigma: 22,
            boxShadow: const [],
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: isDark ? 0.24 : 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        doc.extension.toUpperCase(),
                        style: TextStyle(
                          color: primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            doc.fileName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: titleColor,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${doc.extension.toUpperCase()} Document · ${doc.sizeLabel}',
                            style: TextStyle(fontSize: 12, color: subColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Divider(color: titleColor.withValues(alpha: 0.10)),
                const SizedBox(height: 14),
                Text(
                  'In-App Secure Preview',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: titleColor),
                ),
                const SizedBox(height: 6),
                Text(
                  bytes == null
                      ? 'This attachment is a preview placeholder deck. Newly uploaded PDF, TXT, MD, CSV, JSON, and image files render directly inside SprintX.'
                      : 'Binary ${doc.extension.toUpperCase()} format captured safely inside SprintX (${doc.sizeLabel}). Full multi-slide Office rendering will stream via secure cloud preview once object storage is connected.',
                  style: TextStyle(fontSize: 12.8, height: 1.5, color: subColor),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: doc.fileName));
                      showSprintXSnack(context, 'File reference copied inside SprintX.');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy File Reference'),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: SprintXGlassColors.opaqueCanvas(Theme.of(context).brightness),
      appBar: AppBar(
        title: Text(
          doc.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: isDark ? 0.24 : 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  doc.extension.toUpperCase(),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: primary),
                ),
              ),
            ),
          ),
        ],
      ),
      body: MeshGradientBackdrop(child: body),
    );
  }
}
