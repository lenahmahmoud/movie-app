import 'package:cinelog/features/movies/presentation/providers/genre_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Horizontally scrollable genre filter chips for the Home screen.
class HomeGenreChips extends ConsumerStatefulWidget {
  /// Creates [HomeGenreChips].
  const HomeGenreChips({super.key});

  @override
  ConsumerState<HomeGenreChips> createState() => _HomeGenreChipsState();
}

class _HomeGenreChipsState extends ConsumerState<HomeGenreChips> {
  late final ScrollController _controller;
  bool _canScrollLeft = false;
  bool _canScrollRight = false;
  int _lastItemCount = -1;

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
    return width * 0.6;
  }

  @override
  Widget build(BuildContext context) {
    final genresAsync = ref.watch(movieGenresProvider);
    final selected = ref.watch(selectedHomeGenreProvider);

    final genres = genresAsync.value ?? const [];
    final itemCount = genres.length + 1;
    if (_lastItemCount != itemCount) {
      _lastItemCount = itemCount;
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateArrows());
    }
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ListView.separated(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: genres.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                final isSelected = selected == null;
                return ChoiceChip(
                  label: const Text('All'),
                  selected: isSelected,
                  onSelected: (_) {
                    ref.read(selectedHomeGenreProvider.notifier).select(null);
                  },
                );
              }
              final genre = genres[index - 1];
              final isSelected = selected == genre.id;
              return ChoiceChip(
                label: Text(genre.name),
                selected: isSelected,
                onSelected: (_) {
                  ref.read(selectedHomeGenreProvider.notifier).select(genre.id);
                },
              );
            },
          ),
          if (_canScrollLeft)
            Positioned(
              left: 0,
              child: _ChipArrowButton(
                icon: isRtl ? Icons.chevron_right : Icons.chevron_left,
                tooltip: 'Scroll left',
                onPressed: () => _scrollBy(-_scrollStep(context)),
              ),
            ),
          if (_canScrollRight)
            Positioned(
              right: 0,
              child: _ChipArrowButton(
                icon: isRtl ? Icons.chevron_left : Icons.chevron_right,
                tooltip: 'Scroll right',
                onPressed: () => _scrollBy(_scrollStep(context)),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChipArrowButton extends StatelessWidget {
  const _ChipArrowButton({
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
            width: 32,
            height: 32,
            child: Icon(
              icon,
              size: 18,
              color: fgColor,
              semanticLabel: tooltip,
            ),
          ),
        ),
      ),
    );
  }
}
