import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import 'android_plan.dart';
import 'discipline.dart';
import 'reading_landscape.dart';
import 'scripture.dart';
import 'passage_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const simulate = bool.fromEnvironment('EDEN_SIMULATION');
  runApp(Eden(
      android: !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          !(kDebugMode && simulate)));
}

const lime = Color(0xff39ff14);
const forest = Color(0xff102314);
const headings = 'Playfair Display';
const labels = ['Home', 'Bible', 'Insights', 'Settings'];
const symbols = [
  HugeIcons.strokeRoundedHome01,
  HugeIcons.strokeRoundedBookOpen01,
  HugeIcons.strokeRoundedChartBarLine,
  HugeIcons.strokeRoundedSettings01,
];

ThemeData edenTheme(bool dark) {
  final action = Color(dark ? 0xff87f974 : 0xff20651a);
  final surface = Color(dark ? 0xff172019 : 0xffffffff);
  final scheme = ColorScheme.fromSeed(
    seedColor: forest,
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(
    surface: surface,
    onSurface: Color(dark ? 0xfff2f9ef : 0xff142013),
    onSurfaceVariant: Color(dark ? 0xffb6c9b6 : 0xff4d604c),
    primary: action,
    primaryContainer: Color(dark ? 0xff1d4021 : 0xffdff9d8),
    outlineVariant: Color(dark ? 0xff354536 : 0xffd9e4d6),
    error: Color(dark ? 0xffffabb2 : 0xffac2a37),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Color(dark ? 0xff0c120d : 0xfff6f9f4),
    fontFamily: 'Hanken Grotesk',
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: lime,
        foregroundColor: const Color(0xff0d2109),
        minimumSize: const Size(0, 48),
        side: BorderSide(color: action),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      indicatorColor: scheme.primaryContainer,
    ),
  );
}

class Eden extends StatefulWidget {
  const Eden({super.key, this.android = false});
  final bool android;

  @override
  State<Eden> createState() => _EdenState();
}

class _EdenState extends State<Eden> {
  bool dark = false;
  SharedPreferences? prefs;

  @override
  void initState() {
    super.initState();
    restoreTheme();
  }

  Future<void> restoreTheme() async {
    try {
      prefs = await SharedPreferences.getInstance();
      if (mounted) setState(() => dark = prefs?.getBool('dark') ?? dark);
    } catch (_) {
      // Keep the current theme when storage is unavailable.
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Eden',
        debugShowCheckedModeBanner: false,
        theme: edenTheme(false),
        darkTheme: edenTheme(true),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        home: Shell(
            android: widget.android,
            dark: dark,
            changeTheme: (value) {
              prefs?.setBool('dark', value);
              setState(() => dark = value);
            }),
      );
}

class Panel extends StatelessWidget {
  const Panel(this.content, {super.key, this.featured = false});
  final List<Widget> content;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: featured ? forest : colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      child: CustomPaint(
          painter: featured
              ? ReadingLandscape(colors.brightness == Brightness.dark)
              : null,
          child: Padding(
              padding: const EdgeInsets.all(20),
              child: Material(
                  type: MaterialType.transparency,
                  child: DefaultTextStyle.merge(
                    style: TextStyle(
                      fontFamily: 'Hanken Grotesk',
                      color: colors.onSurface,
                      fontSize: 16,
                      height: 1.5,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item in content) ...[
                          if (item != content.first) const SizedBox(height: 12),
                          item,
                        ],
                      ],
                    ),
                  )))),
    );
  }
}

class Shell extends StatefulWidget {
  final bool android;
  const Shell(
      {required this.android,
      required this.dark,
      required this.changeTheme,
      super.key});
  final bool dark;
  final ValueChanged<bool> changeTheme;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final day = SimulatedDay();
  AndroidPlan? plan;
  bool get simulation => kDebugMode && plan == null;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    loadReader();
    if (widget.android) {
      plan = AndroidPlan((reader) => navigate(reader ? 1 : 0));
    }
  }

  bool prompt = false;
  final scripture = ReaderState();
  final selectedVerse = GlobalKey();
  bool picking = false;

  Future<void> loadReader([String? edition]) async {
    plan?.setReading(false);
    final future = edition == null
        ? scripture.restore()
        : scripture.changeEdition(edition);
    if (edition != null) setState(() {});
    await future;
    if (!mounted) return;
    setState(() {});
    if (scripture.bible == null) {
      if (plan?.active == true) await plan?.run('stop');
      return;
    }
    plan?.setReading(tab == 1 && !picking);
    if (tab == 1 && scripture.current.verse > 1) revealVerse();
  }

  void revealVerse() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = selectedVerse.currentContext;
      if (anchor != null) Scrollable.ensureVisible(anchor, alignment: 0.2);
    });
  }

  void selectPassage(Passage passage) {
    setState(() => scripture.open(passage));
    revealVerse();
  }

  Future<void> choosePassage() async {
    picking = true;
    plan?.setReading(false);
    final passage = await Navigator.push<Passage>(
        context,
        MaterialPageRoute(
            builder: (_) =>
                PassagePicker(scripture.bible!, scripture.current)));
    if (!mounted) return;
    picking = false;
    if (passage != null) selectPassage(passage);
    plan?.setReading(tab == 1);
  }

  @override
  void dispose() {
    plan?.dispose();
    day.dispose();
    super.dispose();
  }

  void navigate(int index) => setState(() {
        plan?.setReading(index == 1 &&
            !picking &&
            scripture.bible != null &&
            !scripture.loading);
        if (index == 1 && scripture.current.verse > 1) revealVerse();
        if (index == 2) plan?.loadHistory();
        tab = index;
        prompt = false;
      });

  void addUsage(String app, int seconds) {
    day.addUsage(app, seconds);
    if (day.due) setState(() => prompt = true);
  }

  void newDay() {
    day.nextDay();
    navigate(0);
  }

  void end({bool emergency = false}) {
    day.endSession(emergency: emergency);
    navigate(0);
  }

  Widget title(String text, [double fontSize = 26]) => Text(
        text,
        style:
            TextStyle(fontFamily: headings, fontSize: fontSize, height: 1.25),
      );

  Widget progress(int value, String label) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('$label · ${value}s of 60s'),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (value / day.goal).clamp(0.0, 1.0).toDouble(),
            minHeight: 8,
            color: lime,
            backgroundColor: const Color(0xff456c47),
            borderRadius: BorderRadius.circular(8),
            semanticsLabel: label,
          ),
        ],
      );

  String get status {
    if (day.complete) return 'Goal reached. Your apps are available.';
    if (day.released) return 'Your apps are available for the rest of today.';
    if (!day.due) return '${day.goal - day.used}s until your reading prompt.';
    if (day.eligible) return 'You can end today’s session now.';
    return 'Read for ${day.remaining}s more to use your selected apps again.';
  }

  Widget get sessionActions => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: day.eligible ? () => end() : null,
            child: const Text('End session'),
          ),
          if (day.eligible)
            TextButton(
              onPressed: () => end(emergency: true),
              child: Text('Emergency exit',
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
        ],
      );

  Widget get usagePanel => Panel([
        title('Selected apps', 22),
        progress(day.used, 'App time'),
        if (day.used == 0 && !day.released)
          const Text('Choose your apps, then add time to try the prompt.')
        else
          const Text('Start a new day to change your selection.'),
        for (final app in SimulatedDay.apps) ...[
          CheckboxListTile(
            title: Text('$app · ${day.usage[app] ?? 0}s'),
            contentPadding: EdgeInsets.zero,
            value: day.selected.contains(app),
            onChanged:
                day.used == 0 && !day.released ? (_) => day.toggle(app) : null,
          ),
          if (day.selected.contains(app))
            Wrap(
              spacing: 8,
              children: [
                for (final seconds in [25, 35])
                  OutlinedButton(
                    onPressed: () => addUsage(app, seconds),
                    child: Text(day.due ? 'Open $app' : '+${seconds}s'),
                  ),
              ].take(day.due ? 1 : 2).toList(),
            ),
        ],
      ]);

  Widget trackingPanel(AndroidPlan monitor) {
    final snapshot = monitor.state;
    final minutes = monitor.savedMinutes;
    final halfway = minutes * 30000;
    final canEnd = monitor.read >= halfway;
    return Panel([
      title(monitor.status, 22),
      Text('Reading · ${durationLabel(monitor.read ~/ 1000)} of $minutes min'),
      LinearProgressIndicator(
          value: (monitor.read / (minutes * 60000)).clamp(0.0, 1.0).toDouble(),
          semanticsLabel: 'Daily reading'),
      if (monitor.read >= minutes * 60000)
        const Text('You reached your reading goal today.'),
      if (snapshot['incomplete'] == true)
        const Text('Eden missed some app activity. This total may be low.'),
      if ((snapshot['nextMinutes'] ?? 0) > 0)
        Text(
            'Tomorrow · ${snapshot['nextMinutes']} min across ${(snapshot['nextApps'] as List).length} apps'),
      Text(
          'Selected apps · ${durationLabel(monitor.used ~/ 1000)} of $minutes min'),
      if (monitor.error != null) Text(monitor.error!),
      if (monitor.due) ...[
        if (!canEnd)
          Text(
              'Read for ${durationLabel(((halfway - monitor.read) / 1000).ceil())} more to end the session.'),
        OutlinedButton(
          onPressed: canEnd ? () => monitor.run('release') : null,
          child: const Text('End session'),
        ),
        if (canEnd)
          TextButton(
            onPressed: () => monitor.run('emergency'),
            child: const Text('Emergency exit'),
          ),
      ],
      if (tab != 1) ...[
        if (snapshot['enabled'] == true)
          OutlinedButton(
              onPressed: () => monitor.run('stop'),
              child: const Text('Stop tracking')),
        TextButton(
          onPressed: () => monitor
              .edit(!monitor.active && snapshot['enabled'] == true ? 5 : 1),
          child: Text(snapshot['enabled'] == true
              ? 'Review tracking'
              : 'Set up reminders'),
        ),
        if (monitor.active)
          TextButton(
              onPressed: () => monitor.edit(5),
              child: const Text('Permissions')),
      ],
    ]);
  }

  Future<void> deleteData() async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: const Text('Delete Eden data?'),
              content: const Text(
                  'This permanently removes your history, app choices, preferences and saved passage.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const Text('Cancel')),
                TextButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: const Text('Delete permanently')),
              ],
            ));
    if (confirmed != true || !mounted) return;
    await plan!.run('delete');
    if (!mounted || plan!.error != null) return;
    await scripture.preferences?.clear();
    if (!mounted) return;
    widget.changeTheme(false);
    scripture.current = (book: 'Psalms', chapter: 23, verse: 1);
    await loadReader();
  }

  List<Widget> insights(AndroidPlan monitor) {
    final days = [monitor.state, ...monitor.history];
    final today =
        DateTime.tryParse(monitor.state['date'] ?? '') ?? DateTime.now();
    return [
      Panel([
        title('Reading history'),
        Text('${readingStreak(days, today)} day streak'),
        const Text('Full reading goals count towards your streak.'),
      ]),
      for (final row in days)
        Panel([
          title(row == monitor.state ? 'Today' : row['date'] as String, 22),
          Text(dayOutcome(row)),
          Text(
              'Read ${durationLabel((row['read'] ?? 0) ~/ 1000)} of ${row['minutes']} min'),
          Text('App time · ${durationLabel((row['used'] ?? 0) ~/ 1000)}'),
          if (row['incomplete'] == true)
            const Text('Some usage data is missing.'),
        ]),
    ];
  }

  List<Widget> home() => [
        Panel([
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: .70,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('TODAY’S READING',
                  style: TextStyle(
                      color: widget.dark ? lime : const Color(0xff205c29),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      letterSpacing: 1.5)),
              const SizedBox(height: 10),
              title(scripture.current.label, 32),
              const SizedBox(height: 10),
              Text(scripture.bible?.text(scripture.current) ??
                  'Open your offline Bible'),
            ]),
          ),
          if (simulation) progress(day.read, 'Bible reading'),
          Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: () => navigate(1),
                child: Text((plan?.read ?? day.read) == 0
                    ? 'Open Bible'
                    : 'Continue reading'),
              )),
        ], featured: true),
        if (plan != null) trackingPanel(plan!),
        if (simulation) ...[
          Panel([Text(status), if (day.due) sessionActions]),
          usagePanel,
        ],
      ];

  List<Widget> reader() {
    final bible = scripture.bible;
    final p = scripture.current;
    final previous = bible?.adjacent(p, -1);
    final next = bible?.adjacent(p, 1);
    return [
      if (plan != null) trackingPanel(plan!),
      if (simulation)
        Panel([
          progress(day.read, 'Reading'),
          Text(status),
          if (!day.complete)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final seconds in [1, 10, 29, 30])
                  OutlinedButton(
                    onPressed: () => day.addReading(seconds),
                    child: Text('+${seconds}s'),
                  ),
              ],
            ),
          if (day.due) sessionActions,
        ]),
      Panel([
        title('${p.book} ${p.chapter} · ${scripture.edition}'),
        if (scripture.notice != null) Text(scripture.notice!),
        if (scripture.loading)
          const Text('Opening your Bible…')
        else if (bible == null)
          FilledButton(
              onPressed: () => loadReader(),
              child: const Text('Retry offline Bible'))
        else ...[
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            OutlinedButton.icon(
                onPressed: choosePassage,
                icon: const Icon(Icons.search),
                label: const Text('Choose passage')),
            for (final version in ['KJV', 'WEB'])
              ChoiceChip(
                  label: Text(version),
                  selected: scripture.edition == version,
                  onSelected: (_) => loadReader(version)),
            IconButton(
                tooltip: 'Decrease text size',
                onPressed: scripture.size > 16
                    ? () => setState(() => scripture.resize(-2))
                    : null,
                icon: const Icon(Icons.text_decrease)),
            IconButton(
                tooltip: 'Increase text size',
                onPressed: scripture.size < 36
                    ? () => setState(() => scripture.resize(2))
                    : null,
                icon: const Icon(Icons.text_increase)),
          ]),
          const Text('Tap a verse to save your place.'),
          for (final entry in bible.verses(p.book, p.chapter).entries)
            InkWell(
              key: entry.key == '${p.verse}' ? selectedVerse : null,
              onTap: () => setState(() => scripture.open((
                    book: p.book,
                    chapter: p.chapter,
                    verse: int.parse(entry.key)
                  ))),
              child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                        text: '${entry.key}  ',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary)),
                    TextSpan(text: entry.value as String),
                  ]),
                  style: TextStyle(
                      fontSize: scripture.size,
                      height: 1.64,
                      backgroundColor: entry.key == '${p.verse}'
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null)),
            ),
          Wrap(alignment: WrapAlignment.spaceBetween, children: [
            TextButton(
                onPressed:
                    previous == null ? null : () => selectPassage(previous),
                child: const Text('Previous chapter')),
            TextButton(
                onPressed: next == null ? null : () => selectPassage(next),
                child: const Text('Next chapter')),
          ]),
          Text(scripture.edition == 'WEB'
              ? 'World English Bible · Protestant edition · eBible.org'
              : 'King James Version · 1769 text · eBible.org'),
        ],
      ]),
    ];
  }

  List<Widget> page() {
    if (prompt) {
      return [
        Panel([
          title('Time to read', 36),
          Text('${day.selected.join(' and ')} paused. $status'),
          FilledButton(
              onPressed: () => navigate(1), child: const Text('Open Bible')),
          sessionActions,
        ]),
      ];
    }
    switch (tab) {
      case 0:
        return home();
      case 1:
        return reader();
      case 2:
        if (plan != null) return insights(plan!);
        return [
          Panel([
            title('Today'),
            if (day.used + day.read == 0)
              const Text('Your first reading session will appear here.')
            else ...[
              progress(day.read, 'Reading'),
              progress(day.used, 'Selected apps'),
              Text(day.complete
                  ? 'Daily goal reached'
                  : 'Daily goal in progress'),
              for (final entry in day.usage.entries)
                Text('${entry.key} · ${entry.value}s'),
            ],
          ])
        ];
      default:
        return [
          Panel([
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Dark mode'),
              value: widget.dark,
              onChanged: widget.changeTheme,
            ),
            if (plan != null) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Daily reading reminder'),
                subtitle: const Text(
                    'Around 8 PM if you haven’t read in Eden today.'),
                value: plan!.state['dailyReminder'] != false,
                onChanged: (enabled) => plan!.run('dailyReminder', enabled),
              ),
              if (plan!.state['dailyReminder'] != false &&
                  plan!.state['dailyAllowed'] == false)
                TextButton(
                  onPressed: () => plan!.run('permission', 'alerts'),
                  child: const Text('Allow notifications for daily reminders'),
                ),
            ],
            if (simulation)
              const Text(
                  'Simulation uses sample apps. Time moves only when you add seconds. A new day keeps your app choices.'),
          ]),
          if (plan != null) ...[
            trackingPanel(plan!),
            Panel([
              title('Privacy and data', 22),
              const Text(
                  'Reading history and app totals stay on this phone. Deleting your data also stops tracking.'),
              TextButton(
                  onPressed: deleteData,
                  child: Text('Delete my Eden data',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error))),
            ]),
          ],
          if (simulation) usagePanel,
        ];
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: plan ?? day,
        builder: (context, _) {
          final monitor = plan;
          if (monitor != null) {
            if (monitor.state.isEmpty) {
              return Scaffold(
                  body: Center(
                      child: monitor.error == null
                          ? const CircularProgressIndicator()
                          : TextButton(
                              onPressed: monitor.refresh,
                              child: const Text('Retry setup'))));
            }
            if (monitor.step >= 0)
              return SetupFlow(monitor, scripture, loadReader);
          }
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SingleChildScrollView(
                    key: ValueKey((tab, prompt, day.day)),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [
                            Expanded(child: title('Eden', 32)),
                            IconButton(
                              tooltip: 'Toggle theme',
                              onPressed: () => widget.changeTheme(!widget.dark),
                              icon: Icon(widget.dark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined),
                            ),
                          ]),
                          if (simulation)
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text('Simulation · Day ${day.day}'),
                                TextButton(
                                    onPressed: newDay,
                                    child: const Text('New day')),
                              ],
                            ),
                          const SizedBox(height: 12),
                          if (!prompt && tab != 0)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: title(labels[tab], 36),
                            ),
                          ...page(),
                        ]),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: navigate,
              destinations: [
                for (int i = 0; i < labels.length; i++)
                  NavigationDestination(
                    icon: HugeIcon(
                        icon: symbols[i],
                        color: Theme.of(context).colorScheme.primary,
                        size: 24,
                        strokeWidth: 1.7),
                    label: labels[i],
                  ),
              ],
            ),
          );
        },
      );
}
