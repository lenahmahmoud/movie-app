// Shows left/right arrow buttons over a horizontal scroll view.
// Hides arrows at the start/end or when the content cannot scroll.

import 'package:material_ui/material_ui.dart';

class ScrollArrows extends StatefulWidget {
  const ScrollArrows({super.key, required this.controller, required this.child});

  final ScrollController controller;
  final Widget child;

  @override
  State<ScrollArrows> createState() => _ScrollArrowsState();
}

class _ScrollArrowsState extends State<ScrollArrows> {
  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_updateArrows);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
  }

  @override
  void didUpdateWidget(covariant ScrollArrows oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_updateArrows);
      widget.controller.addListener(_updateArrows);
    }
    // Recheck after rebuild because content size may have changed.
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateArrows);
    super.dispose();
  }

  void _updateArrows() {
    if (!widget.controller.hasClients) {
      _setArrows(false, false);
      return;
    }
    final position = widget.controller.position;
    final max = position.maxScrollExtent;
    final offset = position.pixels;
    final canLeft = offset > 0.5;
    final canRight = offset < max - 0.5;
    _setArrows(canLeft, canRight);
  }

  void _setArrows(bool canLeft, bool canRight) {
    if (!mounted) return;
    if (_canScrollLeft == canLeft && _canScrollRight == canRight) return;
    setState(() {
      _canScrollLeft = canLeft;
      _canScrollRight = canRight;
    });
  }

  void _scrollBy(double delta) {
    if (!widget.controller.hasClients) return;
    final position = widget.controller.position;
    final target = (position.pixels + delta).clamp(0.0, position.maxScrollExtent);
    widget.controller.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return LayoutBuilder(
      builder: (context, constraints) {
        final step = constraints.maxWidth * 0.8;
        return Stack(
          children: [
            widget.child,
            if (_canScrollLeft)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _ArrowButton(
                    icon: isRtl ? Icons.chevron_right : Icons.chevron_left,
                    tooltip: 'Scroll left',
                    onPressed: () => _scrollBy(-step),
                  ),
                ),
              ),
            if (_canScrollRight)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _ArrowButton(
                    icon: isRtl ? Icons.chevron_left : Icons.chevron_right,
                    tooltip: 'Scroll right',
                    onPressed: () => _scrollBy(step),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = (isDark ? Colors.black : Colors.white).withValues(alpha: 0.72);
    final fgColor = isDark ? Colors.white : Colors.black87;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: bgColor,
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Tooltip(
              message: tooltip,
              child: Icon(icon, size: 24, color: fgColor),
            ),
          ),
        ),
      ),
    );
  }
}
