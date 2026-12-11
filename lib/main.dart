import 'package:flutter/material.dart';

import 'database/app_database.dart';

void main() {
  runApp(const TaskFlowApp());
}

/// Временный экран этапа 1: проверяем, что БД открывается и схема создана.
class TaskFlowApp extends StatefulWidget {
  const TaskFlowApp({super.key});

  @override
  State<TaskFlowApp> createState() => _TaskFlowAppState();
}

class _TaskFlowAppState extends State<TaskFlowApp> {
  late final AppDatabase db = AppDatabase();
  late final Future<List<String>> tables = _tableNames();

  Future<List<String>> _tableNames() async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' "
          "AND name NOT LIKE 'sqlite_%' ORDER BY name",
        )
        .get();
    return rows.map((r) => r.read<String>('name')).toList();
  }

  @override
  void dispose() {
    db.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskFlow',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: Scaffold(
        appBar: AppBar(title: const Text('TaskFlow — этап 1')),
        body: FutureBuilder<List<String>>(
          future: tables,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              children: [
                for (final t in snap.data!) ListTile(title: Text(t)),
              ],
            );
          },
        ),
      ),
    );
  }
}
