import 'package:drift/drift.dart';

import '../models/enums.dart';

// ───────────────────────── users ─────────────────────────
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// UNIQUE + простая проверка формата. Нормализация (lowercase) — в Repository.
  TextColumn get email => text()
      .withLength(min: 3, max: 200)
      .unique()
      .check(email.like('%_@_%'))();

  DateTimeColumn get registeredAt =>
      dateTime().withDefault(currentDateAndTime)();
}

// ───────────────────────── projects ─────────────────────────
class Projects extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 150)();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get finishedAt => dateTime().nullable()();

  TextColumn get status => text()
      .withDefault(Constant(ProjectStatus.active.name))
      .check(status.isIn(namesOf(ProjectStatus.values)))();
}

// ───────────────────────── project_members (M:N) ─────────────────────────
@TableIndex(name: 'idx_members_user', columns: {#userId})
class ProjectMembers extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get projectId =>
      integer().references(Projects, #id, onDelete: KeyAction.cascade)();
  IntColumn get userId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();

  TextColumn get role => text()
      .withDefault(Constant(MemberRole.member.name))
      .check(role.isIn(namesOf(MemberRole.values)))();

  /// Один пользователь — один раз в проекте.
  @override
  List<Set<Column>> get uniqueKeys => [
        {projectId, userId},
      ];
}

// ───────────────────────── tasks ─────────────────────────
@TableIndex(name: 'idx_tasks_project', columns: {#projectId})
@TableIndex(name: 'idx_tasks_assignee', columns: {#assigneeId})
@TableIndex(name: 'idx_tasks_status', columns: {#status})
@TableIndex(name: 'idx_tasks_priority', columns: {#priority})
@TableIndex(name: 'idx_tasks_deadline', columns: {#deadline})
@TableIndex(name: 'idx_tasks_created', columns: {#createdAt})
@TableIndex(name: 'idx_tasks_deleted', columns: {#deletedAt})
@TableIndex(name: 'idx_tasks_title', columns: {#title})
// Для проверки лимита «не более 3 незавершённых задач на дедлайн».
@TableIndex(
  name: 'idx_tasks_assignee_deadline',
  columns: {#assigneeId, #deadline, #status},
)
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text().withLength(min: 1, max: 200)();
  TextColumn get description => text().withDefault(const Constant(''))();

  /// Задача без проекта невозможна: NOT NULL + FK.
  IntColumn get projectId =>
      integer().references(Projects, #id, onDelete: KeyAction.cascade)();

  /// Исполнитель необязателен; при удалении пользователя (разрешено только
  /// без незавершённых задач) у завершённых задач поле обнуляется.
  IntColumn get assigneeId => integer()
      .nullable()
      .references(Users, #id, onDelete: KeyAction.setNull)();

  /// Поле добавлено в версии 2 схемы (миграция v1 → v2, default 'medium').
  TextColumn get priority => text()
      .withDefault(Constant(TaskPriority.medium.name))
      .check(priority.isIn(namesOf(TaskPriority.values)))();

  TextColumn get status => text()
      .withDefault(Constant(TaskStatus.todo.name))
      .check(status.isIn(namesOf(TaskStatus.values)))();

  DateTimeColumn get deadline => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// Soft delete: NULL — задача активна, иначе — в корзине.
  DateTimeColumn get deletedAt => dateTime().nullable()();
}

// ───────────────────────── comments ─────────────────────────
@TableIndex(name: 'idx_comments_task', columns: {#taskId})
class Comments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get body => text().withLength(min: 1, max: 2000)();

  IntColumn get taskId =>
      integer().references(Tasks, #id, onDelete: KeyAction.cascade)();
  IntColumn get authorId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ───────────────────────── attachments ─────────────────────────
@TableIndex(name: 'idx_attachments_task', columns: {#taskId})
class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fileName => text().withLength(min: 1, max: 255)();

  /// Хранится только путь, а не содержимое файла.
  TextColumn get filePath => text()();

  IntColumn get taskId =>
      integer().references(Tasks, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
}

// ───────────────────────── task_history ─────────────────────────
@DataClassName('TaskHistoryEntry')
@TableIndex(name: 'idx_history_task', columns: {#taskId, #changedAt})
class TaskHistory extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get taskId =>
      integer().references(Tasks, #id, onDelete: KeyAction.cascade)();

  /// NULL у самой первой записи (задача только создана).
  TextColumn get oldStatus => text()
      .nullable()
      .check(oldStatus.isNull() | oldStatus.isIn(namesOf(TaskStatus.values)))();

  TextColumn get newStatus =>
      text().check(newStatus.isIn(namesOf(TaskStatus.values)))();

  /// Кто изменил. SET NULL, чтобы история пережила удаление пользователя.
  IntColumn get changedBy => integer()
      .nullable()
      .references(Users, #id, onDelete: KeyAction.setNull)();

  DateTimeColumn get changedAt => dateTime().withDefault(currentDateAndTime)();
}
