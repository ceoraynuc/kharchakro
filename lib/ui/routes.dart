import 'package:material_ui/material_ui.dart';

/// Slide-up + fade page route used across the app (keeps hero transitions).
class SlideUpRoute<T> extends PageRouteBuilder<T> {
  SlideUpRoute(Widget page, {super.fullscreenDialog, this.dark = false})
      : super(
          transitionDuration: const Duration(milliseconds: 480),
          reverseTransitionDuration: const Duration(milliseconds: 360),
          opaque: true,
          pageBuilder: (_, _, _) => page,
          transitionsBuilder: (context, a, secondary, child) {
            final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(curved), child: child),
            );
          },
        );
  final bool dark;
}

/// Horizontal push used for detail screens.
class PushRoute<T> extends PageRouteBuilder<T> {
  PushRoute(Widget page)
      : super(
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 340),
          pageBuilder: (_, _, _) => page,
          transitionsBuilder: (context, a, secondary, child) {
            final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
            return SlideTransition(
              position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(curved),
              child: SlideTransition(position: Tween(begin: Offset.zero, end: const Offset(-0.25, 0)).animate(secondary), child: child),
            );
          },
        );
}

/// Cross-fade + slight zoom (auth screens, success).
class FadeRoute<T> extends PageRouteBuilder<T> {
  FadeRoute(Widget page)
      : super(
          transitionDuration: const Duration(milliseconds: 420),
          pageBuilder: (_, _, _) => page,
          transitionsBuilder: (context, a, _, child) => FadeTransition(
            opacity: a,
            child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
          ),
        );
}
