import 'package:flutter/material.dart';

/// Makes a stat card tappable with the ripple drawn over the card, so the
/// tap shows at once instead of being hidden behind the card's background.
///
/// With a null [onTap] the card stays a plain number.
class StatCardTap extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final Key? inkKey;

  const StatCardTap({
    super.key,
    required this.child,
    required this.onTap,
    this.radius = 14,
    this.inkKey,
  });

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return child;
    return Stack(
      // Keep the card's own size (stretched grid rows included).
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned.fill(
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: inkKey,
              borderRadius: BorderRadius.circular(radius),
              onTap: onTap,
            ),
          ),
        ),
      ],
    );
  }
}

/// Web "open or scroll to the matching list": brings the widget holding
/// [anchor] into view once the current frame is drawn.
void revealStatList(GlobalKey anchor) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final context = anchor.currentContext;
    if (context == null || !context.mounted) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  });
}
