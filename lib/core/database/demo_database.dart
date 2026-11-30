import 'package:sqlite3/sqlite3.dart';

/// Demonstration storage only. Never store actual student data here.
class DemoDatabase {
  DemoDatabase(this.db) {
    try {
      db.execute('PRAGMA foreign_keys = ON');
      final version = db.select('PRAGMA user_version').single['user_version'] as int;
      if (version > 1) throw StateError('Schema non supportato');
      if (version == 0) {
        db.execute('BEGIN');
        try {
          db.execute("""
            CREATE TABLE school_classes (
              id TEXT PRIMARY KEY, school_year TEXT NOT NULL,
              grade INTEGER NOT NULL CHECK(grade BETWEEN 1 AND 5),
              section TEXT NOT NULL, UNIQUE(school_year, grade, section)
            );
            CREATE TABLE students (
              id TEXT PRIMARY KEY, class_id TEXT NOT NULL REFERENCES school_classes(id),
              alias TEXT NOT NULL
            );
            CREATE TABLE evaluations (
              student_id TEXT NOT NULL REFERENCES students(id),
              subject TEXT NOT NULL, period TEXT NOT NULL,
              judgment TEXT NOT NULL, rubric_id TEXT NOT NULL,
              rubric_version INTEGER NOT NULL CHECK(rubric_version > 0),
              descriptor TEXT NOT NULL,
              PRIMARY KEY(student_id, subject, period)
            );
            CREATE TABLE evidence (
              id INTEGER PRIMARY KEY, student_id TEXT NOT NULL REFERENCES students(id),
              subject TEXT NOT NULL, observation TEXT NOT NULL, recorded_at TEXT NOT NULL
            );
            CREATE INDEX evidence_student_subject ON evidence(student_id, subject);
          """);
          for (var grade = 1; grade <= 5; grade++) {
            final id = 'class-$grade';
            db.execute('INSERT INTO school_classes VALUES (?, ?, ?, ?)', [id, '2026/2027', grade, 'A']);
            for (var i = 1; i <= 3; i++) {
              db.execute('INSERT INTO students VALUES (?, ?, ?)', ['$id-$i', id, 'Alunno dimostrativo $i']);
            }
          }
          db.execute('PRAGMA user_version = 1');
          db.execute('COMMIT');
        } catch (_) {
          db.execute('ROLLBACK');
          rethrow;
        }
      }
    } catch (_) {
      db.dispose();
      rethrow;
    }
  }
  final Database db;
  void close() => db.dispose();
}
