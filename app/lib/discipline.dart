import 'package:flutter/foundation.dart';

/// Phase 3 can supply Android usage events behind this read-only contract.
abstract class DisciplineService extends ChangeNotifier {
  int get goal;
  int get read;
  int get used;
  bool get released;
  bool get due => used >= goal && !released;
  bool get eligible => read * 2 >= goal;
  int get remaining => ((goal - 2 * read) / 2).ceil().clamp(0, goal).toInt();
  bool get complete => read >= goal;
  void endSession({bool emergency = false});
}

/// An in-memory test day. No phone permissions or timers are involved.
class SimulatedDay extends DisciplineService {
  static const apps = ['Instagram', 'TikTok', 'YouTube'];
  final selected = <String>{apps.first, apps[1]};
  final usage = <String, int>{};
  int _read = 0;
  bool _released = false;
  int day = 1;

  @override
  int get goal => 60;
  @override
  int get read => _read;
  @override
  int get used => usage.values.fold<int>(0, (total, value) => total + value);
  @override
  bool get released => _released;

  void toggle(String app) {
    if (!apps.contains(app) || used > 0 || released) return;
    if (!selected.remove(app)) selected.add(app);
    notifyListeners();
  }

  void addUsage(String app, int seconds) {
    if (seconds <= 0 || !selected.contains(app) || due) return;
    usage[app] = (usage[app] ?? 0) + seconds;
    if (used >= goal && eligible) _released = true;
    notifyListeners();
  }

  void addReading(int seconds) {
    if (seconds <= 0 || complete) return;
    _read = (_read + seconds).clamp(0, goal).toInt();
    if (complete) _released = true;
    notifyListeners();
  }

  @override
  void endSession({bool emergency = false}) {
    if (!due || !eligible) return;
    _released = true;
    notifyListeners();
  }

  void nextDay() {
    day++;
    usage.clear();
    _read = 0;
    _released = false;
    notifyListeners();
  }
}
