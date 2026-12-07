import 'package:cinelog/features/movies/presentation/screens/movie_details_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatRuntime', () {
    test('returns null for null', () {
      expect(formatRuntime(null), isNull);
    });

    test('returns null for 0', () {
      expect(formatRuntime(0), isNull);
    });

    test('formats minutes under an hour', () {
      expect(formatRuntime(59), '59m');
    });

    test('formats exact hour', () {
      expect(formatRuntime(60), '1h');
    });

    test('formats hours and minutes', () {
      expect(formatRuntime(112), '1h 52m');
    });
  });
}
