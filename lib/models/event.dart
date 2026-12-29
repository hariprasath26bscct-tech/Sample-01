class FamilyEvent {
  const FamilyEvent({
    this.id,
    required this.name,
    required this.relationship,
    required this.type,
    required this.date,
    required this.phoneNumber,
    this.photoPath,
    this.notes = '',
    required this.reminderHour,
    required this.reminderMinute,
    required this.reminderChoice,
  });

  final int? id;
  final String name;
  final String relationship;
  final String type;
  final DateTime date;
  final String phoneNumber;
  final String? photoPath;
  final String notes;
  final int reminderHour;
  final int reminderMinute;
  final String reminderChoice;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'relationship': relationship,
    'type': type,
    'date':
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}',
    'phone_number': phoneNumber,
    'photo_path': photoPath,
    'notes': notes,
    'reminder_hour': reminderHour,
    'reminder_minute': reminderMinute,
    'reminder_choice': reminderChoice,
  };

  factory FamilyEvent.fromMap(Map<String, Object?> map) => FamilyEvent(
    id: map['id'] as int?,
    name: map['name'] as String,
    relationship: map['relationship'] as String,
    type: map['type'] as String,
    date: _parseMonthDay(map['date'] as String),
    phoneNumber: map['phone_number'] as String,
    photoPath: map['photo_path'] as String?,
    notes: map['notes'] as String? ?? '',
    reminderHour: map['reminder_hour'] as int? ?? 9,
    reminderMinute: map['reminder_minute'] as int? ?? 0,
    reminderChoice: map['reminder_choice'] as String? ?? 'on',
  );

  static DateTime _parseMonthDay(String value) {
    final parts = value.split('-');
    return DateTime(2000, int.parse(parts[0]), int.parse(parts[1]));
  }
}
