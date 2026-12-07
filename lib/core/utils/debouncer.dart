import 'dart:async';

/// A cancelable debouncer backed by a [Timer].
///
/// Use [run] to schedule an action; any previously scheduled action is
/// cancelled. Call [dispose] when the debouncer is no longer needed.
class Debouncer {
  Timer? _timer;

  /// Schedules [action] to run after [delay], cancelling any pending call.
  void run(
    void Function() action, {
    Duration delay = const Duration(milliseconds: 400),
  }) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  /// Cancels any pending call.
  void cancel() {
    _timer?.cancel();
  }

  /// Releases the timer. Do not use the debouncer after calling this.
  void dispose() {
    cancel();
  }
}
