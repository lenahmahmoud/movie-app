import 'package:cinelog/features/movies/domain/search_filters.dart';
import 'package:cinelog/features/movies/presentation/providers/genre_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom sheet for Search screen filters and sorting.
class SearchFiltersSheet extends ConsumerStatefulWidget {
  /// Creates a [SearchFiltersSheet].
  const SearchFiltersSheet({super.key, required this.initial});

  /// Current filters to edit.
  final SearchFilters initial;

  @override
  ConsumerState<SearchFiltersSheet> createState() => _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends ConsumerState<SearchFiltersSheet> {
  late int? _genreId;
  late int? _year;
  late double _minRating;
  late SearchSortBy _sortBy;
  late bool _descending;

  @override
  void initState() {
    super.initState();
    _genreId = widget.initial.genreId;
    _year = widget.initial.year;
    _minRating = widget.initial.minRating;
    _sortBy = widget.initial.sortBy;
    _descending = widget.initial.descending;
  }

  @override
  Widget build(BuildContext context) {
    final genresAsync = ref.watch(movieGenresProvider);
    final genres = genresAsync.value ?? const [];
    final theme = Theme.of(context);
    final currentYear = DateTime.now().year;
    final years = List<int>.generate(60, (i) => currentYear - i);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: 16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Filters & sort', style: theme.textTheme.titleLarge),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _genreId = null;
                        _year = null;
                        _minRating = 0;
                        _sortBy = SearchSortBy.popularity;
                        _descending = true;
                      });
                    },
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Genre', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                value: _genreId,
                isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Any'),
                  ),
                  for (final g in genres)
                    DropdownMenuItem<int?>(
                      value: g.id,
                      child: Text(g.name),
                    ),
                ],
                onChanged: (value) => setState(() => _genreId = value),
              ),
              const SizedBox(height: 16),
              Text('Release year', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              DropdownButtonFormField<int?>(
                value: _year,
                isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Any'),
                  ),
                  for (final y in years)
                    DropdownMenuItem<int?>(
                      value: y,
                      child: Text('$y'),
                    ),
                ],
                onChanged: (value) => setState(() => _year = value),
              ),
              const SizedBox(height: 16),
              Text(
                _minRating == 0
                    ? 'Minimum rating: Any'
                    : 'Minimum rating: ${_minRating.toStringAsFixed(1)}+',
                style: theme.textTheme.titleSmall,
              ),
              Slider(
                value: _minRating,
                min: 0,
                max: 9,
                divisions: 18,
                label: _minRating == 0
                    ? 'Any'
                    : _minRating.toStringAsFixed(1),
                onChanged: (value) => setState(() => _minRating = value),
              ),
              const SizedBox(height: 8),
              Text('Sort by', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Popularity'),
                    selected: _sortBy == SearchSortBy.popularity,
                    onSelected: (_) =>
                        setState(() => _sortBy = SearchSortBy.popularity),
                  ),
                  ChoiceChip(
                    label: const Text('Rating'),
                    selected: _sortBy == SearchSortBy.rating,
                    onSelected: (_) =>
                        setState(() => _sortBy = SearchSortBy.rating),
                  ),
                  ChoiceChip(
                    label: const Text('Release date'),
                    selected: _sortBy == SearchSortBy.releaseDate,
                    onSelected: (_) =>
                        setState(() => _sortBy = SearchSortBy.releaseDate),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('Order', style: theme.textTheme.bodyMedium),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text('Descending'),
                    selected: _descending,
                    onSelected: (_) => setState(() => _descending = true),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Ascending'),
                    selected: !_descending,
                    onSelected: (_) => setState(() => _descending = false),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop(
                      SearchFilters(
                        genreId: _genreId,
                        year: _year,
                        minRating: _minRating,
                        sortBy: _sortBy,
                        descending: _descending,
                      ),
                    );
                  },
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
