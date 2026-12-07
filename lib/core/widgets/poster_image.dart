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
    final width = size?.width ?? double.infinity;
    final height = size?.height ?? width * 1.5;

    if (path == null || path!.isEmpty) {
      return _PosterPlaceholder(size: Size(width, height));
    }

    final url = '${Constants.tmdbImageBaseUrl}${Constants.imageSizeW185}$path';
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      placeholder: (_, _) => _PosterPlaceholder(size: Size(width, height)),
      errorWidget: (_, _, _) => _PosterPlaceholder(size: Size(width, height)),
    );
  }
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder({required this.size});
  final Size size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size.width,
      height: size.height,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: const Icon(Icons.movie, size: 48, color: kCineLogMutedText),
    );
  }
}
