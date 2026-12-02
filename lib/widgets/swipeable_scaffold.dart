import 'package:flutter/material.dart';
import '../theme.dart';

class SwipeableScaffold extends StatelessWidget {
  final Widget child;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onBackSwipe;

  const SwipeableScaffold({
    super.key,
    required this.child,
    this.onRefresh,
    this.onBackSwipe,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        if (details.primaryDelta! > 40 && onBackSwipe != null) {
          onBackSwipe!();
        }
      },
      child: RefreshIndicator(
        onRefresh: onRefresh ?? () async {},
        color: AppColors.yellow,
        backgroundColor: AppColors.black,
        child: child,
      ),
    );
  }
}
