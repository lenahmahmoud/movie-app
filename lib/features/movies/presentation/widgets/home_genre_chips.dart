import 'package:cinelog/features/movies/presentation/providers/genre_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Horizontally scrollable genre filter chips for the Home screen.
class HomeGenreChips extends ConsumerWidget {
  /// Creates [HomeGenreChips].
  const HomeGenreChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final genresAsync = ref.watch(movieGenresProvider);
    final selected = ref.watch(selectedHomeGenreProvider);

    final genres = genresAsync.value ?? const [];

    return SizedBox(
      height: 44,
      child: ListView.separated(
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
    );
  }
}
