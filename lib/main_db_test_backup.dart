import 'package:flutter/material.dart';
import 'models/habit.dart';
import 'services/database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = DatabaseHelper.instance;

  final id1 = await db.insertHabit(
    Habit(name: 'Drink Water', reminderTime: '08:00', userId: 'user1'),
  );
  final id2 = await db.insertHabit(
    Habit(name: 'Read Book', reminderTime: '20:00', userId: 'user1'),
  );

  debugPrint('--- After INSERT ---');
  for (var h in await db.getHabits('user1')) {
    debugPrint('${h.id} | ${h.name} | ${h.reminderTime}');
  }

  await db.updateHabit(
    Habit(
      id: id1,
      name: 'Drink 8 Glasses Water',
      reminderTime: '08:30',
      userId: 'user1',
    ),
  );
  debugPrint('--- After UPDATE ---');
  for (var h in await db.getHabits('user1')) {
    debugPrint('${h.id} | ${h.name} | ${h.reminderTime}');
  }

  await db.deleteHabit(id2);
  debugPrint('--- After DELETE ---');
  for (var h in await db.getHabits('user1')) {
    debugPrint('${h.id} | ${h.name} | ${h.reminderTime}');
  }

  runApp(
    const MaterialApp(
      home: Scaffold(
        body: Center(child: Text('Database test: see Debug Console')),
      ),
    ),
  );
}
