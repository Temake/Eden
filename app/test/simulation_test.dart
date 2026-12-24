import 'package:eden/main.dart';
import 'package:eden/reading_landscape.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('halfway release stays in effect when switching tabs',
      (tester) async {
    await tester.pumpWidget(const Eden());

    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    final art = find.byWidgetPredicate((widget) =>
        widget is CustomPaint && widget.painter is ReadingLandscape);
    bool moonlit() =>
        (tester.widget<CustomPaint>(art).painter as ReadingLandscape).dark;
    expect(moonlit(), isFalse);
    await tap(find.text('+25s').first);
    await tap(find.text('+35s').last);
    expect(find.text('Time to read'), findsOneWidget);
    await tap(find.text('Open Bible'));
    await tap(find.text('+29s'));

    final end = find.widgetWithText(OutlinedButton, 'End session');
    expect(tester.widget<OutlinedButton>(end).onPressed, isNull);
    expect(find.text('Emergency exit'), findsNothing);
    await tap(find.text('+1s'));
    expect(find.text('Emergency exit'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(end).onPressed, isNotNull);
    await tap(end);
    expect(find.text('Emergency exit'), findsNothing);
    expect(find.text('Your apps are available for the rest of today.'),
        findsOneWidget);

    await tap(find.text('Insights').last);
    expect(find.text('Reading · 30s of 60s'), findsOneWidget);
    await tap(find.text('Settings').last);
    await tap(find.text('Dark mode'));
    await tap(find.text('Home').last);
    expect(moonlit(), isTrue);
    await tap(find.text('+35s').first);
    expect(find.text('Time to read'), findsNothing);
    await tap(find.text('New day'));
    expect(find.text('Simulation · Day 2'), findsOneWidget);
    expect(find.text('Bible reading · 0s of 60s'), findsOneWidget);
  });
}
