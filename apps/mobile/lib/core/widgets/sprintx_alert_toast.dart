import 'package:flutter/material.dart';

enum SprintXAlertType {
  success('Done!', Color(0xFF16A34A), Color(0xFF4ADE80), Icons.check_rounded, 17.0),
  error('Caution!', Color(0xFFDC2626), Color(0xFFF87171), Icons.priority_high_rounded, 18.0),
  info('Info!', Color(0xFF2563EB), Color(0xFF60A5FA), Icons.info_outline_rounded, 18.0),
  warning('Warning!', Color(0xFFD97706), Color(0xFFFBBF24), Icons.priority_high_rounded, 18.0);

  const SprintXAlertType(
    this.defaultTitle,
    this.color,
    this.accent,
    this.icon,
    this.iconSize,
  );
  final String defaultTitle;
  final Color color;
  final Color accent;
  final IconData icon;
  final double iconSize;
}

/// Smart helper that replaces raw `showSnackBar` calls everywhere:
/// auto-selects **Red (`!`)** for cautions/errors and **Green (`✓`)** for completed work.
void showSprintXSnack(
  BuildContext context,
  String message, {
  SprintXAlertType? type,
  String? title,
}) {
  final lower = message.toLowerCase();
  final resolvedType = type ??
      ((lower.contains('fail') ||
              lower.contains('error') ||
              lower.contains('could not') ||
              lower.contains('unable') ||
              lower.contains('invalid') ||
              lower.contains('wrong') ||
              lower.contains('denied') ||
              lower.contains('required') ||
              lower.contains('must ') ||
              lower.contains('delete') ||
              lower.contains('cannot') ||
              lower.contains("can't"))
          ? SprintXAlertType.error
          : (lower.contains('phase ') || lower.contains('coming soon') || lower.contains('start\'s here'))
              ? SprintXAlertType.info
              : SprintXAlertType.success);
  showSprintXAlertToast(
    context,
    type: resolvedType,
    title: title,
    message: message,
  );
}

/// Shows a floating **Reference-3 style Alert Toast Banner** with an animated
/// bottom countdown progress bar and dismiss button.
void showSprintXAlertToast(
  BuildContext context, {
  required SprintXAlertType type,
  String? title,
  required String message,
  Duration duration = const Duration(seconds: 3),
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      duration: duration,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
      content: _AlertBannerBody(
        type: type,
        title: title ?? type.defaultTitle,
        message: message,
        duration: duration,
        onDismiss: () => messenger.hideCurrentSnackBar(),
      ),
    ),
  );
}

class _AlertBannerBody extends StatefulWidget {
  const _AlertBannerBody({
    required this.type,
    required this.title,
    required this.message,
    required this.duration,
    required this.onDismiss,
  });

  final SprintXAlertType type;
  final String title;
  final String message;
  final Duration duration;
  final VoidCallback onDismiss;

  @override
  State<_AlertBannerBody> createState() => _AlertBannerBodyState();
}

class _AlertBannerBodyState extends State<_AlertBannerBody> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration)..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              widget.type.color,
              Color.lerp(widget.type.color, Colors.black, 0.16)!,
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.28),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: Icon(
                      widget.type.icon,
                      color: widget.type.color,
                      size: widget.type.iconSize,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.message,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onDismiss,
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                  ),
                ],
              ),
            ),
            // Animated bottom countdown bar (Reference 3!)
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) => Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (1.0 - _ctrl.value).clamp(0.0, 1.0),
                  child: Container(
                    height: 4,
                    color: Colors.white.withValues(alpha: 0.65),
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
