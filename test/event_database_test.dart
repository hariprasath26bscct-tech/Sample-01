import 'package:flutter_test/flutter_test.dart';
import 'package:notifydesk/models/event.dart';
import 'package:notifydesk/services/event_database.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final databasesPath = await databaseFactoryFfi.getDatabasesPath();
    await databaseFactoryFfi.deleteDatabase(
      path.join(databasesPath, 'notifydesk.db'),
    );
  });

  test('adds, reads, updates and deletes an event', () async {
    final database = EventDatabase.instance;
    final id = await database.addEvent(
      FamilyEvent(
        name: 'Meena',
        relationship: 'Aunt',
        type: 'Birthday',
        date: DateTime(2000, 6, 14),
        phoneNumber: '+91 98765 43210',
        reminderHour: 9,
        reminderMinute: 0,
        reminderChoice: 'both',
      ),
    );

    final created = await database.getEvent(id);
    expect(created?.name, 'Meena');
    expect((await database.getEvents()).length, 1);

    await database.updateEvent(
      FamilyEvent(
        id: id,
        name: 'Meena R.',
        relationship: 'Aunt',
        type: 'Birthday',
        date: DateTime(2000, 6, 14),
        phoneNumber: '+91 98765 43210',
        reminderHour: 10,
        reminderMinute: 15,
        reminderChoice: 'on',
      ),
    );
    expect((await database.getEvent(id))?.name, 'Meena R.');

    await database.deleteEvent(id);
    expect(await database.getEvent(id), isNull);
    expect(await database.getEvents(), isEmpty);
  });
}
