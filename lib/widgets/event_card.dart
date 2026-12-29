import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/event.dart';
import '../services/date_calculator.dart';
import '../strings.dart';

class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.showCountdown = true,
  });

  final FamilyEvent event;
  final VoidCallback onTap;
  final bool showCountdown;

  @override
  Widget build(BuildContext context) {
    final days = daysUntilNextOccurrence(event);
    final photo = event.photoPath;
    return Semantics(
      button: true,
      label:
          '${event.name}, ${event.relationship}, ${eventTypeLabel(context, event.type)}',
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child:
                      photo != null &&
                          (kIsWeb
                              ? photo.startsWith('data:image/')
                              : File(photo).existsSync())
                      ? (kIsWeb
                            ? Image.network(
                                photo,
                                width: 104,
                                height: 118,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    _photoPlaceholder(),
                              )
                            : Image.file(
                                File(photo),
                                width: 104,
                                height: 118,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    _photoPlaceholder(),
                              ))
                      : _photoPlaceholder(),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        event.relationship,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${eventTypeLabel(context, event.type)} · '
                        '${DateFormat.MMMd().format(nextOccurrence(event))}',
                        maxLines: 2,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (showCountdown) ...[
                        const SizedBox(height: 5),
                        Text(
                          days == 0
                              ? tr(context, 'days_today')
                              : days == 1
                              ? tr(context, 'days_tomorrow')
                              : '$days ${tr(context, 'days_remaining')}',
                          style: const TextStyle(
                            color: Color(0xFF075B56),
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _photoPlaceholder() => Container(
    width: 104,
    height: 118,
    color: const Color(0xFFDCEDEA),
    alignment: Alignment.center,
    child: const Icon(Icons.person, size: 52, color: Color(0xFF14324A)),
  );
}
