import 'package:cinelog/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'poster_image.dart';

/// A compact movie card showing a poster, title, year and vote average.
///
/// Takes plain values so it can be used before the [Movie] model exists.
class MovieCard extends StatelessWidget {
  const MovieCard({
    super.key,
    required this.posterPath,
    required this.title,
    this.year,
    this.vote,
  });

  final String? posterPath;
  final String title;
  final String? year;
  final double? vote;

  @override
  Widget build(BuildContext context) {
    final mutedStyle = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: kCineLogMutedText);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PosterImage(path: posterPath),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (year != null || vote != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  if (year != null) Text(year!, style: mutedStyle),
                  if (vote != null) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.star, size: 16, color: kCineLogGold),
                    const SizedBox(width: 4),
                    Text(vote!.toStringAsFixed(1), style: mutedStyle),
                  ],
                ],
              ),
            ),
          ],
          const Padding(padding: EdgeInsets.all(8)),
        ],
      ),
    );
  }
}
