import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/event.dart';
import '../screens/event_form_screen.dart';
import '../screens/settings_screen.dart';
import '../services/date_calculator.dart';
import '../services/event_database.dart';
import '../services/notification_service.dart';
import '../strings.dart';
import '../widgets/event_card.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.locale,
    required this.textScale,
    required this.onLanguageChanged,
    required this.onTextScaleChanged,
  });

  final Locale locale;
  final double textScale;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<double> onTextScaleChanged;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedTab = 0;
  List<FamilyEvent> _events = [];
  bool _loading = true;
  String? _error;
  TimeOfDay _defaultReminder = const TimeOfDay(hour: 9, minute: 0);

  @override
  void initState() {
    super.initState();
    _loadEvents();
    _loadReminderTime();
  }

  Future<void> _loadReminderTime() async {
    final preferences = await SharedPreferences.getInstance();
    final parts = (preferences.getString('default_reminder') ?? '09:00')
        .split(':')
        .map(int.parse)
        .toList();
    if (mounted) {
      setState(
        () => _defaultReminder = TimeOfDay(hour: parts[0], minute: parts[1]),
      );
    }
  }

  Future<void> _loadEvents() async {
    try {
      final events = await EventDatabase.instance.getEvents();
      if (!mounted) return;
      setState(() {
        _events = events;
        _loading = false;
        _error = null;
      });
      for (final event in events) {
        await NotificationService.instance.scheduleForEvent(event);
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _addEvent() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EventFormScreen(defaultReminder: _defaultReminder),
      ),
    );
    await _loadEvents();
  }

  Future<void> _openEvent(FamilyEvent event) async {
    await Navigator.of(context).pushNamed('/details', arguments: event.id);
    await _loadEvents();
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      tr(context, 'home'),
      tr(context, 'all_events'),
      tr(context, 'settings'),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(titles[_selectedTab])),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _errorPanel()
          : IndexedStack(
              index: _selectedTab,
              children: [
                _homeScreen(),
                _allEventsScreen(),
                SettingsScreen(
                  languageCode: widget.locale.languageCode,
                  textScale: widget.textScale,
                  defaultReminder: _defaultReminder,
                  onLanguageChanged: widget.onLanguageChanged,
                  onTextScaleChanged: widget.onTextScaleChanged,
                  onReminderChanged: (time) async {
                    final preferences = await SharedPreferences.getInstance();
                    await preferences.setString(
                      'default_reminder',
                      '${time.hour.toString().padLeft(2, '0')}:'
                          '${time.minute.toString().padLeft(2, '0')}',
                    );
                    if (mounted) setState(() => _defaultReminder = time);
                  },
                ),
              ],
            ),
      floatingActionButton: _selectedTab == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: _addEvent,
              icon: const Icon(Icons.add, size: 28),
              label: Text(tr(context, 'add_event')),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: tr(context, 'home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.event_note_outlined),
            selectedIcon: const Icon(Icons.event_note),
            label: tr(context, 'all_events'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: tr(context, 'settings'),
          ),
        ],
      ),
    );
  }

  Widget _homeScreen() {
    final sorted = [..._events]
      ..sort((a, b) => nextOccurrence(a).compareTo(nextOccurrence(b)));
    final today = sorted
        .where((event) => daysUntilNextOccurrence(event) == 0)
        .toList();
    final upcoming = sorted
        .where((event) => daysUntilNextOccurrence(event) != 0)
        .toList();
    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          Text(
            tr(context, 'today'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          if (today.isEmpty)
            _sectionMessage(tr(context, 'upcoming_empty'))
          else
            ...today.map(
              (event) =>
                  EventCard(event: event, onTap: () => _openEvent(event)),
            ),
          const SizedBox(height: 20),
          Text(
            tr(context, 'upcoming'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          if (_events.isEmpty)
            _sectionMessage(tr(context, 'empty_home'))
          else if (upcoming.isEmpty)
            _sectionMessage(tr(context, 'upcoming_empty'))
          else
            ...upcoming.map(
              (event) =>
                  EventCard(event: event, onTap: () => _openEvent(event)),
            ),
        ],
      ),
    );
  }

  Widget _allEventsScreen() =>
      _AllEventsList(events: _events, onOpen: _openEvent);

  Widget _sectionMessage(String message) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          const Icon(Icons.event_available, size: 36, color: Color(0xFF087E78)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    ),
  );

  Widget _errorPanel() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48),
          const SizedBox(height: 12),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: _loadEvents, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

class _AllEventsList extends StatefulWidget {
  const _AllEventsList({required this.events, required this.onOpen});

  final List<FamilyEvent> events;
  final ValueChanged<FamilyEvent> onOpen;

  @override
  State<_AllEventsList> createState() => _AllEventsListState();
}

class _AllEventsListState extends State<_AllEventsList> {
  String _query = '';
  String? _type;

  @override
  Widget build(BuildContext context) {
    final filtered = widget.events.where((event) {
      final matchesName = event.name.toLowerCase().contains(
        _query.toLowerCase(),
      );
      final matchesType = _type == null || event.type == _type;
      return matchesName && matchesType;
    }).toList()..sort((a, b) => nextOccurrence(a).compareTo(nextOccurrence(b)));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: tr(context, 'search'),
                  prefixIcon: const Icon(Icons.search, size: 28),
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: _type,
                decoration: InputDecoration(labelText: tr(context, 'filter')),
                items: [
                  DropdownMenuItem(
                    value: null,
                    child: Text(tr(context, 'all_types')),
                  ),
                  for (final type in [
                    'Birthday',
                    'Anniversary',
                    'Family event',
                  ])
                    DropdownMenuItem(
                      value: type,
                      child: Text(eventTypeLabel(context, type)),
                    ),
                ],
                onChanged: (value) => setState(() => _type = value),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      widget.events.isEmpty
                          ? tr(context, 'empty_home')
                          : tr(context, 'empty_search'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  children: [
                    for (final event in filtered)
                      EventCard(
                        event: event,
                        onTap: () => widget.onOpen(event),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
