import 'dart:async';

import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:cinelog/features/auth/presentation/providers/auth_providers.dart';
import 'package:cinelog/features/auth/domain/app_user.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shows the app name and a progress indicator while the auth state loads.
///
/// If the auth state is still loading after 8 seconds, shows an error with a
/// Retry action. The timer is cancelled on dispose.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _retryTimer;
  bool _showTimeoutError = false;

  @override
  void initState() {
    super.initState();
    _startTimeoutTimer();
  }

  void _startTimeoutTimer() {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 8), _onTimeout);
  }

  void _onTimeout() {
    if (!mounted) {
      return;
    }
    final auth = ref.read(authStateProvider);
    if (auth.isLoading && !_showTimeoutError) {
      setState(() => _showTimeoutError = true);
    }
  }

  void _onRetry() {
    ref.invalidate(authStateProvider);
    setState(() => _showTimeoutError = false);
    _startTimeoutTimer();
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  String? _errorMessage(AsyncValue<AppUser?> auth) {
    if (auth.hasError) {
      final error = auth.error;
      if (error is AppException) {
        return error.message;
      }
      return 'Something went wrong.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final errorMessage = _errorMessage(auth);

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
            ] else if (auth.isLoading) ...[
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
