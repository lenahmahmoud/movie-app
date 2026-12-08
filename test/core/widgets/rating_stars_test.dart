import 'package:cinelog/core/widgets/rating_stars.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('rating 0 shows five empty stars', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: RatingStars(rating: 0)));

    expect(find.byIcon(Icons.star_border), findsNWidgets(5));
    expect(find.byIcon(Icons.star_half), findsNothing);
    expect(find.byIcon(Icons.star), findsNothing);
  });

  testWidgets('rating 0.5 shows one half star', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: RatingStars(rating: 0.5)));

    expect(find.byIcon(Icons.star_half), findsNWidgets(1));
    expect(find.byIcon(Icons.star_border), findsNWidgets(4));
  });

  testWidgets('rating 3.5 shows three full, one half, one empty', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: RatingStars(rating: 3.5)));

    expect(find.byIcon(Icons.star), findsNWidgets(3));
    expect(find.byIcon(Icons.star_half), findsNWidgets(1));
    expect(find.byIcon(Icons.star_border), findsNWidgets(1));
  });

  testWidgets('rating 5 shows five full stars', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: RatingStars(rating: 5)));

    expect(find.byIcon(Icons.star), findsNWidgets(5));
  });

  testWidgets('interactive reports rating on tap', (WidgetTester tester) async {
    double? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: RatingStars(
          rating: 0,
          onRatingChanged: (rating) => selected = rating,
        ),
      ),
    );

    // Tap the centre of the first (empty) star: right half -> full star 1.0.
    await tester.tap(find.byIcon(Icons.star_border).first);
    expect(selected, 1.0);
  });
}
