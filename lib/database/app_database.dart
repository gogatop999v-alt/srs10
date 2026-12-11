import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../models/enums.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Users,
  Projects,
  ProjectMembers,
  Tasks,
  Comments,
  Attachments,
  TaskHistory,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'taskflow'));

  /// Для тестов: AppDatabase.forTesting(NativeDatabase.memory()).
  AppDatabase.forTesting(super.e);

  /// v1 — задачи без priority; v2 — добавлено поле priority.
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // NOT NULL DEFAULT 'medium' → SQLite заполнит все старые строки.
            await m.addColumn(tasks, tasks.priority);
            // Явная страховка: ни одна старая задача не останется без значения.
            await customStatement(
              "UPDATE tasks SET priority = '${TaskPriority.medium.name}' "
              "WHERE priority IS NULL OR priority = ''",
            );
            // В v1 индекса по priority не было.
            await m.createIndex(idxTasksPriority);
          }
        },
        beforeOpen: (details) async {
          // В SQLite внешние ключи по умолчанию выключены.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
