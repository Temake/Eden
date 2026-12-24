import 'package:eden/android_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a pending day preserves a streak and missing days break it', () {
    final today = DateTime(2026, 12, 22);
    final rows = [
      {'date': '2026-12-22', 'minutes': 1, 'read': 30000, 'released': true},
      {'date': '2026-12-21', 'minutes': 1, 'read': 60000},
      {'date': '2026-12-20', 'minutes': 2, 'read': 121000},
      {'date': '2026-12-18', 'minutes': 1, 'read': 60000},
    ];
    expect(dayOutcome(rows.first), 'Ended after halfway');
    expect(readingStreak(rows, today), 2);
    rows.first['read'] = 60000;
    rows.first['emergency'] = true;
    expect(dayOutcome(rows.first), 'Emergency exit · Goal reached later');
    expect(readingStreak(rows, today), 3);
    expect(readingStreak(rows, DateTime(2026, 12, 24)), 0);
  });

  test('half of an odd-minute goal keeps the seconds', () {
    expect(durationLabel(15 * 30), '7 min 30 sec');
  });
}
