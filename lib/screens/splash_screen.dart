// Splash screen shown while the app is checking the sign-in state.
// Shows a timeout message with Retry if sign-in takes too long.

import 'dart:async';

import 'package:cinelog/widgets/error_view.dart';
import 'package:cinelog/widgets/loading_view.dart';
import 'package:material_ui/material_ui.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.errorMessage, this.onRetry});

  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _retryTimer;
  bool _showTimeoutError = false;

  @override
  void initState() {
    super.initState();
    _startTimeoutTimer();
  }

  @override
  void didUpdateWidget(covariant SplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If the error state changed, restart the timer logic.
    if (widget.errorMessage == null && oldWidget.errorMessage != null) {
      _showTimeoutError = false;
      _startTimeoutTimer();
    }
  }

  void _startTimeoutTimer() {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 8), _onTimeout);
  }

  void _onTimeout() {
    if (!mounted) return;
    // Only show the timeout message if we are still in loading mode.
    if (widget.errorMessage == null && !_showTimeoutError) {
      setState(() => _showTimeoutError = true);
    }
  }

  void _onRetry() {
    setState(() => _showTimeoutError = false);
    _startTimeoutTimer();
    widget.onRetry?.call();
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final errorMessage = widget.errorMessage;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'CineLog',
              style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            if (errorMessage != null) ...[
              ErrorView(message: errorMessage, onRetry: _onRetry),
            ] else ...[
              const LoadingView(),
              if (_showTimeoutError) ...[
                const SizedBox(height: 24),
                ErrorView(
                  message: 'Sign-in is taking longer than expected.',
                  onRetry: _onRetry,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
