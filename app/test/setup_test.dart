import 'package:eden/android_plan.dart';
import 'package:eden/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('reader-only setup and a 15 minute reminder plan',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Decode the large offline asset outside the simulated frame clock.
    await tester.runAsync(() => rootBundle.loadString('assets/bible/KJV.json'));
    final messenger = tester.binding.defaultBinaryMessenger;
    final state = <String, dynamic>{
      'configured': false,
      'apps': <String>[],
      'usage': false,
      'alerts': false,
      'overlay': false,
      'dailyAllowed': false,
      'dailyReminder': true,
    };
    messenger.setMockMethodCallHandler(AndroidPlan.channel, (call) async {
      switch (call.method) {
        case 'apps':
          return {'example.one': 'One', 'example.two': 'Two'};
        case 'save':
          final data = call.arguments as Map;
          state.addAll({
            'configured': true,
            'minutes': data['minutes'],
            'apps': data['apps'],
            'enabled': data['enable'],
            'active': data['enable'],
          });
          return state;
        case 'dailyReminder':
          state['dailyReminder'] = call.arguments;
          return state;
        case 'state':
          return state;
        case 'reading':
          return null;
        default:
          throw StateError(call.method);
      }
    });
    addTearDown(
        () => messenger.setMockMethodCallHandler(AndroidPlan.channel, null));

    Future<void> tap(String label) async {
      final target = find.text(label).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const Eden(android: true));
    await tester.pumpAndSettle();
    await tap('Just open the Bible');
    expect(find.text('Psalms 23 · KJV'), findsOneWidget);
    expect(state['enabled'], false);
    await tap('Settings');
    final allow = find.text('Allow notifications for daily reminders');
    expect(allow, findsOneWidget);
    await tap('Daily reading reminder');
    expect(state['dailyReminder'], false);
    expect(allow, findsNothing);
    await tap('Daily reading reminder');
    expect(state['dailyReminder'], true);
    await tap('Set up reminders');
    await tap('15 min');
    await tap('Choose apps');
    await tap('One');
    await tap('Two');
    await tap('Continue · 2 selected');
    final flow = tester.widget<SetupFlow>(find.byType(SetupFlow));
    expect(flow.plan.minutes, 15);
    if (flow.reader.loading) {
      await tester.runAsync(() async {
        for (var i = 0; i < 100 && flow.reader.loading; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });
      await tester.pumpAndSettle();
    }
    expect(flow.reader.loading, isFalse);
    expect(flow.reader.bible, isNotNull, reason: flow.reader.notice);
    await tap('Use KJV · King James Version');
    expect(flow.plan.step, 4);
    expect(find.textContaining('7 min 30 sec'), findsOneWidget);
    state['usage'] = true;
    state['alerts'] = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tap('Continue to permissions');
    expect(find.text('Reminders only'), findsOneWidget);
    await tap('Start tracking');
    expect(state['minutes'], 15);
    expect(state['apps'], ['example.one', 'example.two']);
    expect(state['enabled'], true);
    state.addAll({'used': 900000, 'read': 449999});
    await flow.plan.refresh();
    await tester.pumpAndSettle();
    await tap('Bible');
    expect(find.text('Emergency exit'), findsNothing);
    state['read'] = 450000;
    await flow.plan.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Emergency exit'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
