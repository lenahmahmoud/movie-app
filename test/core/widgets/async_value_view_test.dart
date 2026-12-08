import 'package:cinelog/core/widgets/async_value_view.dart';
import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows LoadingView while loading', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AsyncValueView<String>(
          asyncValue: const AsyncLoading<String>(),
          builder: (data) => Text(data),
        ),
      ),
    );

    expect(find.byType(LoadingView), findsOneWidget);
  });

  testWidgets('shows data when loaded', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AsyncValueView<String>(
          asyncValue: const AsyncData<String>('hello'),
          builder: (data) => Text(data),
        ),
      ),
    );

    expect(find.text('hello'), findsOneWidget);
    expect(find.byType(LoadingView), findsNothing);
  });

  testWidgets('shows empty when data is null', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AsyncValueView<String?>(
          asyncValue: const AsyncData<String?>(null),
          builder: (data) => Text(data!),
          empty: const Text('empty'),
        ),
      ),
    );

    expect(find.text('empty'), findsOneWidget);
  });

  testWidgets('shows ErrorView on error', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AsyncValueView<String>(
          asyncValue: AsyncError<String>(Exception('boom'), StackTrace.empty),
          builder: (data) => Text(data),
        ),
      ),
    );

    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Something went wrong.'), findsOneWidget);
  });
}
