import 'dart:async';
import 'dart:convert';
import 'scripture.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

String durationLabel(int seconds) {
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return [
    if (minutes > 0) '$minutes min',
    if (rest > 0 || minutes == 0) '$rest sec',
  ].join(' ');
}

class AndroidPlan extends ChangeNotifier with WidgetsBindingObserver {
  static const channel = MethodChannel('eden/monitor');
  Map<String, dynamic> state = {};
  Map<String, String> apps = {};
  final selected = <String>{};
  List<Map<String,dynamic>> history = [];
  int minutes = 1;

  bool get hasPlan => (state['apps'] as List?)?.isNotEmpty == true;

  Future<void> loadHistory() async {
    try {
      final rows = await channel.invokeListMethod<String>('history');
      history = [for(final row in rows ?? <String>[]) jsonDecode(row) as Map<String,dynamic>];
    } on PlatformException {
      error = 'Could not load reading history.';
    }
    if (!_closed) notifyListeners();
  }

  void edit(int target) {
    final pending = (state['nextMinutes'] ?? 0) > 0;
    minutes = pending ? state['nextMinutes'] as int : savedMinutes;
    selected..clear()..addAll((state[pending ? 'nextApps' : 'apps'] as List).cast<String>());
    go(target);
  }
  int step = -1;
  String? error;
  bool busy = false;
  bool _closed = false;
  bool _resumed = true;
  bool _polling = false;
  bool reading = false;
  late final Timer _timer;
  final void Function(bool) onOpen;

  AndroidPlan(this.onOpen) {
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_resumed &&
          step < 0 &&
          (active || reading || state['enabled'] == true)) refresh();
    });
    refresh();
  }

  bool get active => state['active'] == true && state['usage'] == true;
  bool get released => state['released'] == true;
  int get savedMinutes => state['minutes'] as int? ?? 1;
  int get used => state['used'] as int? ?? 0;
  int get read => state['read'] as int? ?? 0;
  bool get due => active && !released && used >= savedMinutes * 60000;
  bool get canStart =>
      state['usage'] == true &&
      (state['overlay'] == true || state['alerts'] == true);

  String get status {
    if (state['enabled'] != true) return 'Tracking off';
    if (!active) return 'Tracking paused';
    if (released) return 'Apps available for the rest of today';
    if (state['overlay'] == true && state['overlayFailed'] != true) return 'Tracking on';
    return state['alerts'] == true ? 'Reminders only' : 'Prompts unavailable';
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState life) {
    _resumed = life == AppLifecycleState.resumed;
    if (_resumed) refresh();
  }

  void setReading(bool value) {
    if (reading == value) return;
    reading = value;
    channel.invokeMethod<void>('reading', value);
  }

  void apply(Map<String, dynamic> data) {
    final initial = state.isEmpty;
    final rolled = !initial && data['date'] != state['date'];
    state = data;
    if (rolled) loadHistory();
    if (initial) {
      minutes = savedMinutes;
      selected.addAll((state['apps'] as List).cast<String>());
      if (state['configured'] != true) step = 0;
    }
    if (data['openReader'] == true) {
      step = -1;
      onOpen(true);
    }
  }

  Future<void> refresh() async {
    if (_closed || busy || _polling) return;
    _polling = true;
    try {
      final data = await channel.invokeMapMethod<String, dynamic>('state');
      if (!_closed && data != null) apply(data);
    } on PlatformException {
      error = 'Could not check tracking. Try again.';
    } finally {
      _polling = false;
      if (!_closed) notifyListeners();
    }
  }

  void go(int target) {
    error = null;
    step = target;
    notifyListeners();
  }

  Future<void> run(String method, [Object? args]) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      if (method == 'apps') {
        final result = await channel.invokeMapMethod<String, String>('apps');
        apps = result ?? {};
        selected.removeWhere((id) => !apps.containsKey(id));
        step = 2;
      } else if (method == 'permission') {
        await channel.invokeMethod<void>(method, args);
      } else {
        final result =
            await channel.invokeMapMethod<String, dynamic>(method, args);
        if (_closed) return;
        apply(result!);
        if (method == 'delete') {
          history = [];
          apps.clear();
          selected.clear();
          minutes = 1;
          step = 0;
          onOpen(false);
        }
        if (method == 'save') {
          step = -1;
          onOpen((args as Map)['enable'] != true);
        }
      }
    } on PlatformException {
      error =
          'Could not complete this step. Review the apps and permissions, then try again.';
    } finally {
      busy = false;
      if (!_closed) notifyListeners();
    }
  }

  void save(bool enable) => run('save', {
        'minutes': minutes,
        'apps': selected.toList(),
        'enable': enable,
      });

  @override
  void dispose() {
    _closed = true;
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

class SetupFlow extends StatefulWidget {
  const SetupFlow(this.plan, this.reader, this.selectEdition, {super.key});
  final ReaderState reader;
  final Future<void> Function(String) selectEdition;
  final AndroidPlan plan;

  @override
  State<SetupFlow> createState() => _SetupFlowState();
}

class _SetupFlowState extends State<SetupFlow> {
  AndroidPlan get plan => widget.plan;
  late final duration = TextEditingController(text: plan.minutes.toString());
  String filter = '';

  @override
  void dispose() {
    duration.dispose();
    super.dispose();
  }

  Widget permission(String key, String title, String copy) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: Text(copy),
        trailing: plan.state[key] == true
            ? const Icon(Icons.check_circle_outline, semanticLabel: 'Allowed')
            : const Icon(Icons.chevron_right),
        onTap: () => plan.run('permission', key),
      );

  List<Widget> content() {
    final minutes = int.tryParse(duration.text) ?? 0;
    final valid = minutes >= 1 && minutes <= 1440;
    switch (plan.step) {
      case 0:
        return [
          const Text(
              'Choose which apps to pause when it’s time to read. You can also read without tracking any apps.'),
          FilledButton(
              onPressed: () => plan.go(1), child: const Text('Set up my day')),
        ];
      case 1:
        return [
          const Text(
              'Your daily app allowance matches your reading goal. Try 1 minute for a quick test.'),
          Wrap(spacing: 8, children: [
            for (final preset in [1, 10, 15, 30, 60])
              ChoiceChip(
                label: Text(preset == 60 ? '1 hour' : '$preset min'),
                selected: minutes == preset,
                onSelected: (_) => setState(() => duration.text = '$preset'),
              ),
          ]),
          TextField(
            controller: duration,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Daily minutes',
              errorText: valid ? null : 'Choose 1 to 1,440 minutes.',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (valid)
            Text(
                'You can end the session after ${durationLabel(minutes * 30)}.'),
          FilledButton(
              onPressed: valid
                  ? () {
                      plan.minutes = minutes;
                      plan.run('apps');
                    }
                  : null,
              child: const Text('Choose apps')),
        ];
      case 2:
        final matches = plan.apps.keys
            .where((id) =>
                plan.apps[id]!.toLowerCase().contains(filter.toLowerCase()))
            .toList()
          ..sort((a, b) => plan.apps[a]!.compareTo(plan.apps[b]!));
        return [
          TextField(
            decoration: const InputDecoration(labelText: 'Search apps'),
            onChanged: (value) => setState(() => filter = value),
          ),
          FilledButton(
            onPressed: plan.selected.isEmpty ? null : () => plan.go(3),
            child: Text('Continue · ${plan.selected.length} selected'),
          ),
          if (matches.isEmpty)
            const Text('No matching apps. Try another search.'),
          for (final id in matches)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: plan.selected.contains(id),
              title: Text(plan.apps[id]!),
              subtitle: Text(id),
              onChanged: (value) => setState(() {
                if (value == true) {
                  plan.selected.add(id);
                } else {
                  plan.selected.remove(id);
                }
              }),
            ),
        ];
      case 3:
        return [
          const Text('Available offline · 66 books'),
          if (widget.reader.notice != null) Text(widget.reader.notice!),
          for (final entry in {
            'KJV': 'King James Version',
            'WEB': 'World English Bible'
          }.entries)
            FilledButton(
                onPressed: widget.reader.loading
                    ? null
                    : () async {
                        if (widget.reader.edition != entry.key ||
                            widget.reader.bible == null) {
                          await widget.selectEdition(entry.key);
                        }
                        if (mounted &&
                            widget.reader.edition == entry.key &&
                            widget.reader.bible != null) plan.go(4);
                      },
                child: Text('Use ${entry.key} · ${entry.value}')),
        ];
      case 4:
        return [
          if (plan.hasPlan) const Text('Your app and time changes start tomorrow.'),
          Text(
              'Read for ${plan.minutes} min each day in ${widget.reader.edition}.'),
          Text(
              'After ${plan.minutes} min of combined use, pause ${plan.selected.map((id) => plan.apps[id]).join(', ')}.'),
          Text(
              'Read for ${durationLabel(plan.minutes * 30)} to end your session. Your day resets at midnight.'),
          FilledButton(
              onPressed: () => plan.go(5),
              child: const Text('Continue to permissions')),
        ];
      default:
        return [
          const Text(
              'Tracking starts only when you tap Start tracking. Your usage stays on this device.'),
          permission('usage', 'Usage access',
              'Choose Eden and allow usage access to count time in selected apps.'),
          permission('overlay', 'Display over other apps',
              'Show the reading prompt over a selected app where Android allows it.'),
          permission('alerts', 'Notifications',
              'Send a reminder if a prompt is hidden.'),
          Text(plan.canStart
              ? (plan.state['overlay'] == true
                  ? 'Ready for reading prompts'
                  : 'Reminders only')
              : 'Allow usage access and either notifications or display over other apps.'),
          FilledButton(
              onPressed: plan.canStart ? () => plan.save(true) : null,
              child: Text(plan.active ? 'Save for tomorrow' : 'Start tracking')),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = plan.step;
    const titles = [
      'Welcome to Eden',
      'Daily goal',
      'Select apps',
      'Your Bible',
      'Review your day',
      'Permissions'
    ];
    return Scaffold(
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          key: ValueKey(step),
          padding: const EdgeInsets.all(24),
          children: [
            if (step > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: BackButton(onPressed: () {
                  filter = '';
                  plan.go(step - 1);
                }),
              ),
            Text(titles[step],
                style: const TextStyle(
                    fontFamily: 'Playfair Display', fontSize: 36)),
            const SizedBox(height: 24),
            if (plan.busy) const LinearProgressIndicator(),
            if (plan.error != null) Text(plan.error!),
            for (final child in content())
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: child,
              ),
            TextButton(
                onPressed: () => plan.save(false),
                child: Text(plan.active ? 'Stop tracking and read' : 'Just open the Bible')),
            if (plan.state['configured'] == true)
              TextButton(
                  onPressed: () => plan.go(-1), child: const Text('Cancel')),
          ],
        ),
      ))),
    );
  }
}
bool metGoal(Map<String,dynamic> day) =>
    (day['read'] ?? 0) >= (day['minutes'] ?? 1) * 60000;

String dayOutcome(Map<String,dynamic> day) {
  if (day['emergency'] == true) {
    return metGoal(day) ? 'Emergency exit · Goal reached later' : 'Emergency exit';
  }
  if (metGoal(day)) return 'Full goal reached';
  if (day['released'] == true) return 'Ended after halfway';
  if ((day['read'] ?? 0) > 0) return 'Partial reading';
  return 'No reading recorded';
}

int readingStreak(List<Map<String,dynamic>> days, DateTime today) {
  final dates = days.where(metGoal).map((day)=>day['date']).toSet();
  var cursor=DateTime.utc(today.year,today.month,today.day);
  String key()=>cursor.toIso8601String().substring(0,10);
  if(!dates.contains(key())) cursor=cursor.subtract(const Duration(days:1));
  var count=0;
  while(dates.contains(key())){
    count++;
    cursor=cursor.subtract(const Duration(days:1));
  }
  return count;
}
