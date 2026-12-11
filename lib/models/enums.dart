/// Единый источник правды для статусов, приоритетов и ролей.
/// В БД хранятся как TEXT (name), на уровне таблиц стоят CHECK-ограничения.
enum ProjectStatus { active, completed, archived }

enum MemberRole { owner, admin, member }

enum TaskStatus { todo, inProgress, done, cancelled }

enum TaskPriority { low, medium, high, critical }

List<String> namesOf<T extends Enum>(List<T> values) =>
    values.map((e) => e.name).toList();
