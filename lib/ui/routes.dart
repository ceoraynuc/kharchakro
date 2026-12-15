import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageRoute;
import 'package:material_ui/material_ui.dart';

/// Modal screen that slides up from the bottom (iOS full-screen modal),
/// with the interactive swipe-down/back gesture.
class SlideUpRoute<T> extends CupertinoPageRoute<T> {
  SlideUpRoute(Widget page, {this.dark = false}) : super(builder: (_) => page, fullscreenDialog: true);
  final bool dark;
}

/// iOS push with parallax and edge swipe-back.
class PushRoute<T> extends CupertinoPageRoute<T> {
  PushRoute(Widget page) : super(builder: (_) => page);
}

/// Cross-fade + slight zoom (auth screens, success).
class FadeRoute<T> extends PageRouteBuilder<T> {
  FadeRoute(Widget page)
    : super(
        transitionDuration: const Duration(milliseconds: 460),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (context, a, _, child) {
          final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: c,
            child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(c), child: child),
          );
        },
      );
}
