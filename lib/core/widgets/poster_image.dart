import 'package:cached_network_image/cached_network_image.dart';
import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// A TMDB poster image with a fixed 2:3 aspect ratio.
///
/// Handles a null poster path by rendering a placeholder. Shows a placeholder
/// while loading and an error icon on failure.
class PosterImage extends StatelessWidget {
  const PosterImage({super.key, required this.path, this.size});

  final String? path;
  final Size? size;

  @override
  Widget build(BuildContext context) {
    Widget image;
    if (path == null || path!.isEmpty) {
      image = const _PosterPlaceholder();
    } else {
      final url =
          '${Constants.tmdbImageBaseUrl}${Constants.imageSizeW185}$path';
      image = CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, _) => const _PosterPlaceholder(),
        errorWidget: (_, _, _) => const _PosterPlaceholder(),
      );
    }

    final child = AspectRatio(aspectRatio: 2 / 3, child: image);
    if (size != null) {
      return SizedBox(width: size!.width, height: size!.height, child: child);
    }
    return child;
  }
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: const Icon(Icons.movie, size: 48, color: kCineLogMutedText),
    );
  }
}
