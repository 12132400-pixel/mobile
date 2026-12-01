import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weather_outfit_advisor/main.dart';

void main() {
  testWidgets('Sample weather opens outfit checklist without a network', (tester) async {
    await tester.pumpWidget(const WeatherApp());
    await tester.tap(find.text('Try sample weather (offline)'));
    await tester.pumpAndSettle();
    expect(find.text('Current weather'), findsOneWidget);
    expect(find.text('Sample weather — not live data.'), findsOneWidget);
    await tester.ensureVisible(find.text('View outfit advice'));
    await tester.tap(find.text('View outfit advice'));
    await tester.pumpAndSettle();
    expect(find.text('Suggested outfit'), findsOneWidget);
    expect(find.text('Warm jacket'), findsOneWidget);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Warm jacket'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 of '), findsOneWidget);
  });
}
