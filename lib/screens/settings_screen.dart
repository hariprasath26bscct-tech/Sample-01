import 'package:material_ui/material_ui.dart';

import '../strings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.languageCode,
    required this.textScale,
    required this.defaultReminder,
    required this.onLanguageChanged,
    required this.onTextScaleChanged,
    required this.onReminderChanged,
  });

  final String languageCode;
  final double textScale;
  final TimeOfDay defaultReminder;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<double> onTextScaleChanged;
  final ValueChanged<TimeOfDay> onReminderChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
      children: [
        Text(
          tr(context, 'text_size'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Semantics(
          label: tr(context, 'text_size'),
          child: Slider(
            min: 1,
            max: 1.5,
            divisions: 5,
            value: textScale.clamp(1, 1.5),
            label: '${(textScale * 100).round()}%',
            onChanged: onTextScaleChanged,
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.notifications_active_outlined, size: 30),
            title: Text(tr(context, 'default_time')),
            subtitle: Text(defaultReminder.format(context)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final time = await showTimePicker(
                context: context,
                initialTime: defaultReminder,
              );
              if (time != null) onReminderChanged(time);
            },
          ),
        ),
        const SizedBox(height: 18),
        Text(
          tr(context, 'language'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(
              value: 'en',
              label: Text(tr(context, 'english')),
              icon: const Icon(Icons.language),
            ),
            ButtonSegment(
              value: 'ta',
              label: Text(tr(context, 'tamil')),
              icon: const Icon(Icons.translate),
            ),
          ],
          selected: {languageCode},
          onSelectionChanged: (selection) => onLanguageChanged(selection.first),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lock_outline, size: 28),
                const SizedBox(width: 14),
                Expanded(child: Text(tr(context, 'notifications'))),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
