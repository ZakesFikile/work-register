import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:work_register/data/work_session_repository.dart';
import 'package:work_register/models/work_session.dart';
import 'package:work_register/services/csv_export_service.dart';
import 'package:work_register/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WorkRegisterApp());
}

class WorkRegisterApp extends StatefulWidget {
  const WorkRegisterApp({super.key});

  @override
  State<WorkRegisterApp> createState() => _WorkRegisterAppState();
}

class _WorkRegisterAppState extends State<WorkRegisterApp> {
  static const _hourlyReminderKey = 'hourly_reminder_enabled';

  final WorkSessionRepository _repository = WorkSessionRepository();
  final NotificationService _notificationService = NotificationService();
  final CsvExportService _csvExportService = CsvExportService();
  final TextEditingController _noteController = TextEditingController();

  bool _loading = true;
  bool _hourlyReminderEnabled = false;
  int _selectedTab = 0;
  WorkSession? _activeSession;
  List<WorkSession> _sessions = <WorkSession>[];

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await _repository.init();
    await _notificationService.init();

    final prefs = await SharedPreferences.getInstance();
    final reminderEnabled = prefs.getBool(_hourlyReminderKey) ?? false;

    if (reminderEnabled) {
      await _notificationService.scheduleHourlyReminder();
    }

    final sessions = await _repository.fetchAllSessions();
    final activeSession = await _repository.fetchActiveSession();

    if (!mounted) {
      return;
    }

    setState(() {
      _hourlyReminderEnabled = reminderEnabled;
      _sessions = sessions;
      _activeSession = activeSession;
      _loading = false;
    });
  }

  Future<void> _refreshSessions() async {
    final sessions = await _repository.fetchAllSessions();
    final activeSession = await _repository.fetchActiveSession();

    if (!mounted) {
      return;
    }

    setState(() {
      _sessions = sessions;
      _activeSession = activeSession;
    });
  }

  Future<void> _clockIn() async {
    if (_activeSession != null) {
      _showMessage('You are already clocked in.');
      return;
    }

    final note = _noteController.text;
    await _repository.clockIn(note: note);
    _noteController.clear();
    await _refreshSessions();
    _showMessage('Clock-in recorded.');
  }

  Future<void> _clockOut() async {
    if (_activeSession == null) {
      _showMessage('No active work session found.');
      return;
    }

    final note = _noteController.text;
    final closed = await _repository.clockOutActiveSession(note: note);
    _noteController.clear();
    await _refreshSessions();

    if (closed == null) {
      _showMessage('No active work session found.');
      return;
    }

    _showMessage('Clock-out recorded.');
  }

  Future<void> _toggleHourlyReminder(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    if (value) {
      final granted = await _notificationService.requestPermissions();
      if (!granted) {
        _showMessage(
          'Notifications are disabled. Enable them in iOS Settings.',
        );
        return;
      }
      await _notificationService.scheduleHourlyReminder();
    } else {
      await _notificationService.cancelHourlyReminder();
    }

    await prefs.setBool(_hourlyReminderKey, value);
    if (!mounted) {
      return;
    }

    setState(() {
      _hourlyReminderEnabled = value;
    });
  }

  Future<void> _exportCsv() async {
    if (_sessions.isEmpty) {
      _showMessage('No data to export yet.');
      return;
    }

    final file = await _csvExportService.exportSessions(
      _sessions.reversed.toList(),
    );
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path)],
        subject: 'Work Register Export',
        text: 'Work register export attached.',
      ),
    );
  }

  void _openSystemSettings() {
    AppSettings.openAppSettings(type: AppSettingsType.settings);
  }

  void _showMessage(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: const Color(0xFF005F73),
            brightness: Brightness.light,
          ).copyWith(
            secondary: const Color(0xFFEE9B00),
            surface: const Color(0xFFFDF8F1),
          ),
      scaffoldBackgroundColor: const Color(0xFFF8F4EE),
      textTheme: GoogleFonts.spaceGroteskTextTheme(),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF001219),
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: 0.9),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );

    return MaterialApp(
      title: 'Work Register',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: _loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : Scaffold(
              extendBodyBehindAppBar: true,
              appBar: AppBar(title: const Text('Work Register')),
              body: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[Color(0xFFE9D8A6), Color(0xFF94D2BD)],
                  ),
                ),
                child: SafeArea(
                  child: IndexedStack(
                    index: _selectedTab,
                    children: <Widget>[
                      HomeTab(
                        activeSession: _activeSession,
                        noteController: _noteController,
                        onClockIn: _clockIn,
                        onClockOut: _clockOut,
                      ),
                      HistoryTab(
                        sessions: _sessions,
                        onRefresh: _refreshSessions,
                      ),
                      SettingsTab(
                        hourlyReminderEnabled: _hourlyReminderEnabled,
                        onHourlyReminderChanged: _toggleHourlyReminder,
                        onExportCsv: _exportCsv,
                        onOpenSystemSettings: _openSystemSettings,
                      ),
                    ],
                  ),
                ),
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: _selectedTab,
                onDestinationSelected: (index) {
                  setState(() {
                    _selectedTab = index;
                  });
                },
                destinations: const <NavigationDestination>[
                  NavigationDestination(
                    icon: Icon(Icons.punch_clock_outlined),
                    selectedIcon: Icon(Icons.punch_clock),
                    label: 'Now',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.history_toggle_off),
                    selectedIcon: Icon(Icons.history),
                    label: 'History',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.settings_suggest_outlined),
                    selectedIcon: Icon(Icons.settings_suggest),
                    label: 'Settings',
                  ),
                ],
              ),
            ),
    );
  }
}

class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.activeSession,
    required this.noteController,
    required this.onClockIn,
    required this.onClockOut,
  });

  final WorkSession? activeSession;
  final TextEditingController noteController;
  final Future<void> Function() onClockIn;
  final Future<void> Function() onClockOut;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final Timer _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _now = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEE, MMM d • HH:mm:ss');
    final active = widget.activeSession;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  dateFormat.format(_now),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  active == null
                      ? 'You are currently OFF shift'
                      : 'You are ON shift',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (active != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    'Clocked in at ${DateFormat('HH:mm').format(active.clockIn)}',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Session Note',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: widget.noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Optional note (project, place, reason...)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Optional location fields are included in export for future upgrades.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton.icon(
                onPressed: widget.onClockIn,
                icon: const Icon(Icons.login),
                label: const Text('Clock In'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.onClockOut,
                icon: const Icon(Icons.logout),
                label: const Text('Clock Out'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class HistoryTab extends StatelessWidget {
  const HistoryTab({
    super.key,
    required this.sessions,
    required this.onRefresh,
  });

  final List<WorkSession> sessions;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const <Widget>[
            SizedBox(height: 120),
            Center(child: Text('No entries yet. Start with Clock In.')),
          ],
        ),
      );
    }

    final grouped = <String, List<WorkSession>>{};
    for (final session in sessions) {
      final key = DateFormat('yyyy-MM-dd').format(session.clockIn);
      grouped.putIfAbsent(key, () => <WorkSession>[]).add(session);
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: grouped.entries.map((entry) {
          final date = DateTime.parse(entry.key);
          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    DateFormat('EEEE, MMM d').format(date),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...entry.value.map(
                    (session) => _SessionListTile(session: session),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SessionListTile extends StatelessWidget {
  const _SessionListTile({required this.session});

  final WorkSession session;

  @override
  Widget build(BuildContext context) {
    final start = DateFormat('HH:mm').format(session.clockIn);
    final end = session.clockOut == null
        ? 'Active'
        : DateFormat('HH:mm').format(session.clockOut!);
    final worked = session.workedDuration == null
        ? 'In progress'
        : '${(session.workedDuration!.inMinutes / 60).toStringAsFixed(2)}h';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: session.isOpen
            ? const Color(0xFF0A9396).withValues(alpha: 0.2)
            : const Color(0xFFBB3E03).withValues(alpha: 0.2),
        child: Icon(
          session.isOpen ? Icons.play_arrow : Icons.stop,
          color: session.isOpen
              ? const Color(0xFF005F73)
              : const Color(0xFFBB3E03),
        ),
      ),
      title: Text('$start - $end'),
      subtitle: Text(
        session.note == null || session.note!.isEmpty
            ? 'No note'
            : session.note!,
      ),
      trailing: Text(
        worked,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class SettingsTab extends StatelessWidget {
  const SettingsTab({
    super.key,
    required this.hourlyReminderEnabled,
    required this.onHourlyReminderChanged,
    required this.onExportCsv,
    required this.onOpenSystemSettings,
  });

  final bool hourlyReminderEnabled;
  final ValueChanged<bool> onHourlyReminderChanged;
  final Future<void> Function() onExportCsv;
  final VoidCallback onOpenSystemSettings;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: SwitchListTile(
            title: const Text('Enable hourly reminder'),
            subtitle: const Text('Sends a local reminder every hour.'),
            value: hourlyReminderEnabled,
            onChanged: onHourlyReminderChanged,
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'iOS setup checklist',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text('1. Allow notifications for this app.'),
                const Text('2. Keep Background App Refresh enabled.'),
                const Text('3. Open settings anytime from below.'),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onOpenSystemSettings,
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open iOS Settings'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onExportCsv,
          icon: const Icon(Icons.ios_share),
          label: const Text('Export CSV and Share'),
        ),
      ],
    );
  }
}
