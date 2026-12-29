import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/event.dart';
import '../services/event_database.dart';
import '../services/notification_service.dart';
import '../services/photo_service.dart';
import '../strings.dart';

class EventFormScreen extends StatefulWidget {
  const EventFormScreen({super.key, required this.defaultReminder, this.event});

  final TimeOfDay defaultReminder;
  final FamilyEvent? event;

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _relationshipController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  final _photoService = PhotoService();

  DateTime? _date;
  String _type = 'Birthday';
  String _reminderChoice = 'on';
  String? _photoPath;
  int _reminderHour = 9;
  int _reminderMinute = 0;
  bool _saving = false;

  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    if (event != null) {
      _nameController.text = event.name;
      _relationshipController.text = event.relationship;
      _phoneController.text = event.phoneNumber;
      _notesController.text = event.notes;
      final currentYearDate = DateTime(
        DateTime.now().year,
        event.date.month,
        event.date.day,
      );
      _date = currentYearDate.month == event.date.month
          ? currentYearDate
          : event.date;
      _type = event.type;
      _reminderChoice = event.reminderChoice;
      _photoPath = event.photoPath;
      _reminderHour = event.reminderHour;
      _reminderMinute = event.reminderMinute;
    } else {
      _reminderHour = widget.defaultReminder.hour;
      _reminderMinute = widget.defaultReminder.minute;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _relationshipController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, _isEditing ? 'edit_event' : 'add_event')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
          children: [
            _photoPicker(),
            const SizedBox(height: 18),
            TextFormField(
              controller: _nameController,
              autofocus: !_isEditing,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: tr(context, 'name')),
              validator: (value) => value == null || value.trim().isEmpty
                  ? tr(context, 'required_name')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _relationshipController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: tr(context, 'relationship'),
                hintText: tr(context, 'relationship_hint'),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: InputDecoration(labelText: tr(context, 'event_type')),
              items: [
                for (final value in ['Birthday', 'Anniversary', 'Family event'])
                  DropdownMenuItem(
                    value: value,
                    child: Text(eventTypeLabel(context, value)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _type = value);
              },
            ),
            const SizedBox(height: 14),
            _datePicker(),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: tr(context, 'phone'),
                prefixIcon: const Icon(Icons.phone, size: 26),
              ),
              validator: (value) {
                final number = value?.trim() ?? '';
                if (!RegExp(r'^\+?[0-9][0-9 ()-]{5,19}$').hasMatch(number)) {
                  return tr(context, 'invalid_phone');
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: tr(context, 'notes')),
            ),
            const SizedBox(height: 16),
            Text(
              tr(context, 'reminders'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            SegmentedButton<String>(
              segments: [
                for (final choice in ['before', 'on', 'both'])
                  ButtonSegment(
                    value: choice,
                    label: Text(
                      tr(context, choice == 'on' ? 'on_day' : choice),
                    ),
                  ),
              ],
              selected: {_reminderChoice},
              onSelectionChanged: (selection) =>
                  setState(() => _reminderChoice = selection.first),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(tr(context, 'save')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _datePicker() {
    final language = Localizations.localeOf(context).toLanguageTag();
    return FormField<DateTime>(
      validator: (_) => _date == null ? tr(context, 'required_date') : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            label: tr(context, 'date'),
            child: OutlinedButton.icon(
              onPressed: _chooseDate,
              icon: const Icon(Icons.calendar_month, size: 30),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  _date == null
                      ? tr(context, 'choose_date')
                      : DateFormat.yMMMMd(language).format(_date!),
                ),
              ),
            ),
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(left: 14, top: 6),
              child: Text(
                field.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }

  Widget _photoPicker() {
    final hasPhoto =
        _photoPath != null &&
        (kIsWeb
            ? _photoPath!.startsWith('data:image/')
            : File(_photoPath!).existsSync());
    final photo = _photoPath;
    return Column(
      children: [
        if (hasPhoto)
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: kIsWeb
                ? Image.network(
                    photo!,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                : Image.file(
                    File(photo!),
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
          )
        else
          Container(
            height: 122,
            width: 122,
            decoration: BoxDecoration(
              color: const Color(0xFFDCEDEA),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.person, size: 70, color: Color(0xFF14324A)),
          ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _choosePhoto,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: Text(tr(context, 'photo')),
        ),
      ],
    );
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      helpText: tr(context, 'choose_date'),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _choosePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!kIsWeb)
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined, size: 30),
                  title: Text(tr(context, 'camera')),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, size: 30),
                title: Text(tr(context, 'gallery')),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    try {
      final saved = await _photoService.pickAndSave(source);
      if (saved != null && mounted) setState(() => _photoPath = saved);
    } on Exception catch (error) {
      if (mounted) _showMessage('Could not select the photo: $error');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_date == null) {
      setState(() {});
      return;
    }
    setState(() => _saving = true);
    final event = FamilyEvent(
      id: widget.event?.id,
      name: _nameController.text.trim(),
      relationship: _relationshipController.text.trim().isEmpty
          ? 'Family'
          : _relationshipController.text.trim(),
      type: _type,
      date: _date!,
      phoneNumber: _phoneController.text.trim(),
      photoPath: _photoPath,
      notes: _notesController.text.trim(),
      reminderHour: _reminderHour,
      reminderMinute: _reminderMinute,
      reminderChoice: _reminderChoice,
    );

    try {
      final id = _isEditing
          ? event.id!
          : await EventDatabase.instance.addEvent(event);
      final savedEvent = _isEditing
          ? event
          : FamilyEvent(
              id: id,
              name: event.name,
              relationship: event.relationship,
              type: event.type,
              date: event.date,
              phoneNumber: event.phoneNumber,
              photoPath: event.photoPath,
              notes: event.notes,
              reminderHour: event.reminderHour,
              reminderMinute: event.reminderMinute,
              reminderChoice: event.reminderChoice,
            );
      await NotificationService.instance.scheduleForEvent(savedEvent);
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        _showMessage('${tr(context, 'save_failed')} $error');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
