import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/event.dart';

class EventStorageException implements Exception {
  const EventStorageException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() =>
      'EventStorageException: $message'
      '${cause == null ? '' : ' ($cause)'}';
}

class EventDatabase {
  EventDatabase._();

  static final EventDatabase instance = EventDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    try {
      final databasesPath = await getDatabasesPath();
      _database = await openDatabase(
        path.join(databasesPath, 'notifydesk.db'),
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE events (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              relationship TEXT NOT NULL,
              type TEXT NOT NULL,
              date TEXT NOT NULL,
              phone_number TEXT NOT NULL,
              photo_path TEXT,
              notes TEXT NOT NULL DEFAULT '',
              reminder_hour INTEGER NOT NULL,
              reminder_minute INTEGER NOT NULL,
              reminder_choice TEXT NOT NULL
            )
          ''');
        },
      );
      return _database!;
    } on Exception catch (error) {
      throw EventStorageException('Could not open the event database.', error);
    }
  }

  Future<List<FamilyEvent>> getEvents() async {
    try {
      if (kIsWeb) {
        final preferences = await SharedPreferences.getInstance();
        final rows =
            (preferences.getStringList('notifydesk_events') ?? [])
                .map(
                  (row) => FamilyEvent.fromMap(
                    jsonDecode(row) as Map<String, Object?>,
                  ),
                )
                .toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );
        return rows;
      }
      final rows = await (await database).query(
        'events',
        orderBy: 'name COLLATE NOCASE',
      );
      return rows.map(FamilyEvent.fromMap).toList();
    } on Exception catch (error) {
      throw EventStorageException('Could not load saved events.', error);
    }
  }

  Future<FamilyEvent?> getEvent(int id) async {
    try {
      if (kIsWeb) {
        for (final event in await getEvents()) {
          if (event.id == id) return event;
        }
        return null;
      }
      final rows = await (await database).query(
        'events',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      return rows.isEmpty ? null : FamilyEvent.fromMap(rows.first);
    } on Exception catch (error) {
      throw EventStorageException('Could not load this event.', error);
    }
  }

  Future<int> addEvent(FamilyEvent event) async {
    try {
      if (kIsWeb) {
        final events = await getEvents();
        final id =
            events.fold<int>(0, (maxId, event) {
              final currentId = event.id ?? 0;
              return currentId > maxId ? currentId : maxId;
            }) +
            1;
        events.add(_withId(event, id));
        await _saveWebEvents(events);
        return id;
      }
      return await (await database).insert(
        'events',
        event.toMap()..remove('id'),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } on Exception catch (error) {
      throw EventStorageException('Could not save this event.', error);
    }
  }

  Future<void> updateEvent(FamilyEvent event) async {
    if (event.id == null) {
      throw const EventStorageException(
        'Cannot update an event without an ID.',
      );
    }
    try {
      if (kIsWeb) {
        final events = await getEvents();
        final index = events.indexWhere((saved) => saved.id == event.id);
        if (index < 0) {
          throw const EventStorageException('This event no longer exists.');
        }
        events[index] = event;
        await _saveWebEvents(events);
        return;
      }
      final changed = await (await database).update(
        'events',
        event.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [event.id],
      );
      if (changed == 0) {
        throw const EventStorageException('This event no longer exists.');
      }
    } on EventStorageException {
      rethrow;
    } on Exception catch (error) {
      throw EventStorageException('Could not update this event.', error);
    }
  }

  Future<void> deleteEvent(int id) async {
    try {
      if (kIsWeb) {
        final events = await getEvents()
          ..removeWhere((event) => event.id == id);
        await _saveWebEvents(events);
        return;
      }
      await (await database).delete('events', where: 'id = ?', whereArgs: [id]);
    } on Exception catch (error) {
      throw EventStorageException('Could not delete this event.', error);
    }
  }

  Future<void> _saveWebEvents(List<FamilyEvent> events) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      'notifydesk_events',
      events.map((event) => jsonEncode(event.toMap())).toList(),
    );
  }

  FamilyEvent _withId(FamilyEvent event, int id) => FamilyEvent(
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
}
