import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Wraps an [AsyncValue] with loading, error and empty handling.
///
/// Shows [LoadingView] while loading, [ErrorView] on error, [empty] when the
/// data is null, otherwise [builder] with the data. When [onRetry] is provided
/// the error view offers a retry action.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.asyncValue,
    required this.builder,
    this.empty,
    this.onRetry,
  });

  final AsyncValue<T> asyncValue;
  final Widget Function(T data) builder;
  final Widget? empty;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return asyncValue.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(message: _message(error), onRetry: onRetry),
      data: (value) {
        if (value == null) {
          return empty ?? const SizedBox.shrink();
        }
        return builder(value);
      },
    );
  }
}

String _message(Object error) {
  if (error is AppException) {
    return error.message;
  }
  return 'Something went wrong.';
}
