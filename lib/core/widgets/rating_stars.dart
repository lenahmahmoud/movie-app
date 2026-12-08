import 'package:cinelog/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A read-only or interactive star rating display.
///
/// Read-only shows full, half and empty stars for [rating]. When
/// [onRatingChanged] is provided, tapping a star (left half for a half star,
/// right half for a full star) reports the new rating in 0.5 steps.
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.size = 20,
    this.color,
    this.onRatingChanged,
  });

  final double rating;
  final double size;
  final Color? color;
  final void Function(double rating)? onRatingChanged;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? kCineLogGold;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return _Star(
          rating: rating,
          starValue: index + 1,
          size: size,
          color: effectiveColor,
          onTap: onRatingChanged,
        );
      }),
    );
  }
}

/// A single star within [RatingStars].
class _Star extends StatelessWidget {
  const _Star({
    required this.rating,
    required this.starValue,
    required this.size,
    required this.color,
    this.onTap,
  });

  final double rating;
  final int starValue;
  final double size;
  final Color color;
  final void Function(double)? onTap;

  @override
  Widget build(BuildContext context) {
    final fill = _fill(rating, starValue);
    final icon = fill >= 1.0
        ? Icons.star
        : fill > 0.0
        ? Icons.star_half
        : Icons.star_border;

    final child = Icon(icon, size: size, color: color);
    if (onTap == null) {
      return child;
    }

    return GestureDetector(
      onTapDown: (details) {
        final leftHalf = details.localPosition.dx < size / 2;
        onTap!(leftHalf ? starValue - 0.5 : starValue.toDouble());
      },
      child: child,
    );
  }
}

/// How much of [starValue] is filled by [rating]: 0.0, 0.5 or 1.0.
double _fill(double rating, int starValue) {
  if (rating >= starValue) {
    return 1.0;
  }
  if (rating > starValue - 1) {
    return 0.5;
  }
  return 0.0;
}
