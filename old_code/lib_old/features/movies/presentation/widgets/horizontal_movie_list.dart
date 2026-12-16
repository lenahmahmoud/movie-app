import 'package:cinelog/core/widgets/movie_card.dart';
import 'package:cinelog/features/movies/domain/movie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

/// Horizontally scrollable movie list with left/right arrow controls.
class HorizontalMovieList extends StatefulWidget {
  /// Creates a [HorizontalMovieList].
  const HorizontalMovieList({super.key, required this.items});

  /// Movies to display.
  final List<Movie> items;

  @override
  State<HorizontalMovieList> createState() => _HorizontalMovieListState();
}

class _HorizontalMovieListState extends State<HorizontalMovieList> {
  late final ScrollController _controller;
  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  static const double _cardWidth = 150;
  static const double _separatorWidth = 12;
  static const Duration _scrollDuration = Duration(milliseconds: 300);
  static const Curve _scrollCurve = Curves.easeInOut;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _controller.addListener(_updateArrows);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
  }

  @override
  void didUpdateWidget(covariant HorizontalMovieList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_updateArrows);
    _controller.dispose();
    super.dispose();
  }

  void _updateArrows() {
    if (!_controller.hasClients) {
      _setArrows(canScrollLeft: false, canScrollRight: false);
      return;
    }
    final position = _controller.position;
    final max = position.maxScrollExtent;
    final offset = position.pixels;
    final canScrollLeft = offset > 0.5;
    final canScrollRight = offset < max - 0.5;
    _setArrows(canScrollLeft: canScrollLeft, canScrollRight: canScrollRight);
  }

  void _setArrows({required bool canScrollLeft, required bool canScrollRight}) {
    if (!mounted) return;
    if (_canScrollLeft == canScrollLeft && _canScrollRight == canScrollRight) {
      return;
    }
    setState(() {
      _canScrollLeft = canScrollLeft;
      _canScrollRight = canScrollRight;
    });
  }

  void _scrollBy(double delta) {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final target = (position.pixels + delta).clamp(
      0.0,
      position.maxScrollExtent,
    );
    _controller.animateTo(target, duration: _scrollDuration, curve: _scrollCurve);
  }

  double _scrollStep(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // About 80% of visible width, but at least one card.
    final byViewport = width * 0.8;
    final byCard = _cardWidth + _separatorWidth;
    return byViewport > byCard ? byViewport : byCard;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }

    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Stack(
      alignment: Alignment.center,
      children: [
        ListView.separated(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          itemCount: widget.items.length,
          separatorBuilder: (_, __) => const SizedBox(width: _separatorWidth),
          itemBuilder: (context, index) {
            final movie = widget.items[index];
            return SizedBox(
              width: _cardWidth,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.push('/movie/${movie.id}'),
                child: MovieCard(
                  posterPath: movie.posterPath,
                  title: movie.title,
                  year: movie.releaseYear?.toString(),
                  vote: movie.voteAverage,
                ),
              ),
            );
          },
        ),
        if (_canScrollLeft)
          Positioned(
            left: 0,
            child: _ArrowButton(
              icon: isRtl ? Icons.chevron_right : Icons.chevron_left,
              tooltip: 'Scroll left',
              onPressed: () => _scrollBy(-_scrollStep(context)),
            ),
          ),
        if (_canScrollRight)
          Positioned(
            right: 0,
            child: _ArrowButton(
              icon: isRtl ? Icons.chevron_left : Icons.chevron_right,
              tooltip: 'Scroll right',
              onPressed: () => _scrollBy(_scrollStep(context)),
            ),
          ),
      ],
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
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
            width: 36,
            height: 36,
            child: Icon(
              icon,
              size: 20,
              color: fgColor,
              semanticLabel: tooltip,
            ),
          ),
        ),
      ),
    );
  }
}
