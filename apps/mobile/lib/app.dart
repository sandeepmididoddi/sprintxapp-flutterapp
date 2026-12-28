import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';

/// Strict zero-bounce scrolling with a silky 0.5%–1% micro-stretch on overscroll.
class _SprintXScrollBehavior extends MaterialScrollBehavior {
  const _SprintXScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return _MicroStretchOverscroll(axisDirection: details.direction, child: child);
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics();
  }
}

class _MicroStretchOverscroll extends StatefulWidget {
  const _MicroStretchOverscroll({
    required this.axisDirection,
    required this.child,
  });

  final AxisDirection axisDirection;
  final Widget child;

  @override
  State<_MicroStretchOverscroll> createState() => _MicroStretchOverscrollState();
}

class _MicroStretchOverscrollState extends State<_MicroStretchOverscroll> {
  double _stretch = 0.0;
  bool _fromTop = true;

  @override
  Widget build(BuildContext context) {
    final isVertical = widget.axisDirection == AxisDirection.down ||
        widget.axisDirection == AxisDirection.up;
    if (!isVertical) return widget.child;

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is OverscrollNotification) {
          final delta = notification.overscroll;
          if (delta != 0) {
            final next = (_stretch + delta.abs() * 0.00012).clamp(0.0, 0.006);
            if (next != _stretch || (_fromTop != (delta < 0))) {
              setState(() {
                _fromTop = delta < 0;
                _stretch = next;
              });
            }
          }
        } else if (notification is ScrollEndNotification && _stretch != 0.0) {
          setState(() => _stretch = 0.0);
        }
        return false;
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: _stretch),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Transform.scale(
          scaleX: 1.0,
          scaleY: 1.0 + value,
          alignment: _fromTop ? Alignment.topCenter : Alignment.bottomCenter,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

class SprintXApp extends ConsumerWidget {
  const SprintXApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final settings = ref.watch(appSettingsProvider);

    return MaterialApp.router(
      title: 'SprintX',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _SprintXScrollBehavior(),
      themeMode: settings.themeMode,
      theme: AppTheme.build(
        settings.preset,
        brightness: Brightness.light,
        fontPairing: settings.fontPairing,
        fontWeight: settings.fontWeight,
      ),
      darkTheme: AppTheme.build(
        settings.preset,
        brightness: Brightness.dark,
        fontPairing: settings.fontPairing,
        fontWeight: settings.fontWeight,
      ),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(settings.textScale)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      routerConfig: router,
    );
  }
}
