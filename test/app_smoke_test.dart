import 'package:cinelog/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('CineLogApp shows CineLog title', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: CineLogApp()));

    expect(find.text('CineLog'), findsOneWidget);
  });

  testWidgets('CineLogApp shows missing token screen when token is empty', (
    WidgetTester tester,
  ) async {
    // tmdbReadToken is not injected via --dart-define in tests, so it is empty.
    await tester.pumpWidget(const ProviderScope(child: CineLogApp()));

    expect(find.text('Missing TMDB token'), findsOneWidget);
    expect(
      find.text('flutter run --dart-define-from-file=env.json'),
      findsOneWidget,
    );
  });
}
