import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Black rounded header that collapses as the content scrolls up.
/// [builder] receives t in 0 (expanded) .. 1 (collapsed).
class CollapsingHeader extends SliverPersistentHeaderDelegate {
  CollapsingHeader({required this.min, required this.max, required this.builder});
  final double min;
  final double max;
  final Widget Function(BuildContext context, double t) builder;

  @override
  double get minExtent => min;
  @override
  double get maxExtent => max;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final t = (shrinkOffset / (max - min)).clamp(0.0, 1.0);
    // The child must fill the extent, otherwise the sliver geometry is invalid.
    return SizedBox.expand(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.pal.header,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
        ),
        child: builder(context, t),
      ),
    );
  }

  @override
  bool shouldRebuild(CollapsingHeader old) => true;
}
