import 'package:eden/discipline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late SimulatedDay day;
  setUp(() => day = SimulatedDay());

  test('only selected use counts and the halfway boundary is exact', () {
    day.addUsage('YouTube', 90);
    day.addUsage('Instagram', 25);
    expect(day.due, isFalse);
    day.addUsage('TikTok', 35);
    expect(day.due, isTrue);
    day.addReading(29);
    day.endSession();
    expect(day.remaining, 1);
    expect(day.due, isTrue);
    day.addReading(1);
    expect(day.due, isTrue);
    day.endSession();
    day.addUsage('TikTok', 70);
    expect(day.due, isFalse);
    expect(day.complete, isFalse);
    day.nextDay();
    expect([day.used, day.read, day.released], [0, 0, false]);
  });

  test('voluntary reading, automatic completion and early release', () {
    day.addReading(10);
    day.addUsage('Instagram', 60);
    expect(day.remaining, 20);
    day.addReading(50);
    expect(day.complete && day.released, isTrue);
    day.nextDay();
    day.addReading(30);
    day.addUsage('Instagram', 60);
    expect(day.released, isTrue);
  });

  test('emergency exit retains reading credit', () {
    day.addUsage('TikTok', 60);
    day.addReading(29);
    day.endSession(emergency: true);
    expect(day.released, isFalse);
    day.addReading(1);
    day.endSession(emergency: true);
    expect(day.read, 30);
    expect(day.released, isTrue);
  });
}
