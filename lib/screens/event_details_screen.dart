import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/event.dart';
import '../services/call_service.dart';
import '../services/date_calculator.dart';
import '../services/event_database.dart';
import '../services/notification_service.dart';
import '../strings.dart';
import '../widgets/event_card.dart';
import 'event_form_screen.dart';

class EventDetailsScreen extends StatefulWidget {
  const EventDetailsScreen({
    super.key,
    required this.eventId,
    required this.onChanged,
  });

  final int eventId;
  final VoidCallback onChanged;

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  FamilyEvent? _event;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final event = await EventDatabase.instance.getEvent(widget.eventId);
      if (!mounted) return;
      setState(() {
        _event = event;
        _loading = false;
        _error = null;
      });
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final event = _event;
    if (event == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error ?? tr(context, 'empty_search')),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(event.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _largePhoto(event),
          const SizedBox(height: 16),
          EventCard(event: event, showCountdown: true, onTap: () {}),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat.yMMMMd(
                      Localizations.localeOf(context).toLanguageTag(),
                    ).format(nextOccurrence(event)),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    event.notes.isEmpty ? tr(context, 'no_notes') : event.notes,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => _call(event),
            icon: const Icon(Icons.call, size: 28),
            label: Text(tr(context, 'call')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _edit(event),
            icon: const Icon(Icons.edit_outlined),
            label: Text(tr(context, 'edit')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
            label: Text(tr(context, 'delete')),
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }

  Widget _largePhoto(FamilyEvent event) {
    final photo = event.photoPath;
    return Semantics(
      image: true,
      label: '${event.name}, ${event.relationship}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child:
            photo != null &&
                (kIsWeb
                    ? photo.startsWith('data:image/')
                    : File(photo).existsSync())
            ? (kIsWeb
                  ? Image.network(
                      photo,
                      height: 250,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _photoPlaceholder(),
                    )
                  : Image.file(
                      File(photo),
                      height: 250,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _photoPlaceholder(),
                    ))
            : _photoPlaceholder(),
      ),
    );
  }

  Widget _photoPlaceholder() => Container(
    height: 220,
    color: const Color(0xFFDCEDEA),
    alignment: Alignment.center,
    child: const Icon(Icons.person, size: 100, color: Color(0xFF14324A)),
  );

  Future<void> _call(FamilyEvent event) async {
    final launched = await CallService.call(event.phoneNumber);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr(context, 'call_failed'))));
    }
  }

  Future<void> _edit(FamilyEvent event) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventFormScreen(
          defaultReminder: TimeOfDay(
            hour: event.reminderHour,
            minute: event.reminderMinute,
          ),
          event: event,
        ),
      ),
    );
    widget.onChanged();
    await _load();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'delete_confirm')),
        content: Text(_event!.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await EventDatabase.instance.deleteEvent(widget.eventId);
      await NotificationService.instance.cancelForEvent(widget.eventId);
      widget.onChanged();
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete event: $error')),
        );
      }
    }
  }
}
