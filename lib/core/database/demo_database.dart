import 'package:sqlite3/sqlite3.dart';

/// Demonstration storage only. Never store actual student data here.
class DemoDatabase {
  DemoDatabase(this.db,{bool seedExamples=true}) {
    try {
      db.execute('PRAGMA foreign_keys = ON');
      final version = db.select('PRAGMA user_version').single['user_version'] as int;
      if (version > 9) throw StateError('Schema non supportato');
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
          if(seedExamples)for (var grade = 1; grade <= 5; grade++) {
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
      if (version < 2) {
        db.execute('BEGIN');
        try {
          db.execute("""
            CREATE TABLE schools (id TEXT PRIMARY KEY, label TEXT NOT NULL);
            INSERT INTO schools SELECT 'demo-school', 'Istituto dimostrativo' WHERE EXISTS (SELECT 1 FROM school_classes);
            CREATE TABLE school_years (label TEXT PRIMARY KEY);
            INSERT INTO school_years SELECT DISTINCT school_year FROM school_classes;
            CREATE TABLE identities (id TEXT PRIMARY KEY, alias TEXT NOT NULL);
            INSERT INTO identities SELECT id, alias FROM students;
            ALTER TABLE school_classes ADD COLUMN school_id TEXT REFERENCES schools(id);
            UPDATE school_classes SET school_id='demo-school';
            ALTER TABLE school_classes ADD COLUMN group_id TEXT;
            ALTER TABLE school_classes ADD COLUMN archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1));
            UPDATE school_classes SET group_id=id;
            ALTER TABLE students ADD COLUMN identity_id TEXT REFERENCES identities(id);
            UPDATE students SET identity_id=id;
            CREATE UNIQUE INDEX enrollment_identity_class ON students(identity_id,class_id);
            CREATE TABLE transitions (source_id TEXT PRIMARY KEY REFERENCES school_classes(id), target_id TEXT REFERENCES school_classes(id), closed_at TEXT NOT NULL);
          """);
          db.execute('PRAGMA user_version = 2');
          db.execute('COMMIT');
        } catch (_) {
          db.execute('ROLLBACK');
          rethrow;
        }
      }
      if (version < 3) {
        db.execute('BEGIN');
        try {
          db.execute("""
            CREATE TABLE rubric_versions (
              id TEXT NOT NULL, version INTEGER NOT NULL, source TEXT NOT NULL,
              levels_json TEXT NOT NULL, PRIMARY KEY(id,version)
            );
          """);
          db.execute('PRAGMA user_version = 3');
          db.execute('COMMIT');
        } catch (_) {
          db.execute('ROLLBACK');
          rethrow;
        }
      }
      if(version<4){
        db.execute('BEGIN');
        try{db.execute('CREATE TABLE didactic_documents (id TEXT PRIMARY KEY, payload TEXT NOT NULL, updated_at TEXT NOT NULL)');db.execute('PRAGMA user_version=4');db.execute('COMMIT');}
        catch(_){db.execute('ROLLBACK');rethrow;}
      }
      if(version<5){
        db.execute('BEGIN');
        try{
          db.execute('CREATE TABLE school_period_labels (school_id TEXT NOT NULL REFERENCES schools(id), school_year TEXT NOT NULL REFERENCES school_years(label), first_label TEXT NOT NULL, final_label TEXT NOT NULL, PRIMARY KEY(school_id,school_year))');
          db.execute('CREATE TABLE enrollment_exits (student_id TEXT PRIMARY KEY REFERENCES students(id), exited_at TEXT NOT NULL)');
          db.execute('PRAGMA user_version=5');
          db.execute('COMMIT');
        }catch(_){db.execute('ROLLBACK');rethrow;}
      }
      if(version<6){
        // Rebuild the parent table without rewriting child foreign keys.
        db.execute('PRAGMA foreign_keys=OFF');
        db.execute('BEGIN IMMEDIATE');
        try{
          db.execute("""
            CREATE TABLE school_classes_v6 (
              id TEXT PRIMARY KEY, school_year TEXT NOT NULL REFERENCES school_years(label),
              grade INTEGER NOT NULL CHECK(grade BETWEEN 1 AND 5), section TEXT NOT NULL,
              school_id TEXT NOT NULL REFERENCES schools(id), group_id TEXT,
              archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)),
              UNIQUE(school_id,school_year,grade,section)
            );
            INSERT INTO school_classes_v6 SELECT id,school_year,grade,section,school_id,group_id,archived FROM school_classes;
            DROP TABLE school_classes;
            ALTER TABLE school_classes_v6 RENAME TO school_classes;
            CREATE TABLE extra_periods (
              id TEXT PRIMARY KEY, school_id TEXT NOT NULL REFERENCES schools(id),
              school_year TEXT NOT NULL REFERENCES school_years(label),
              label TEXT NOT NULL, position INTEGER NOT NULL,
              UNIQUE(school_id,school_year,label)
            );
            CREATE TABLE enrollment_transfers (
              source_id TEXT PRIMARY KEY REFERENCES students(id),
              target_id TEXT UNIQUE NOT NULL REFERENCES students(id), transferred_at TEXT NOT NULL
            );
          """);
          if(db.select('PRAGMA foreign_key_check').isNotEmpty)throw StateError('Migrazione incoerente');
          db.execute('PRAGMA user_version=6');
          db.execute('COMMIT');
        }catch(_){db.execute('ROLLBACK');rethrow;}
        finally{db.execute('PRAGMA foreign_keys=ON');}
      }
      if(version<7){
        db.execute('BEGIN IMMEDIATE');
        try{
          db.execute("""
            CREATE TABLE lessons (
              id TEXT PRIMARY KEY, class_id TEXT NOT NULL REFERENCES school_classes(id),
              day TEXT NOT NULL, start_min INTEGER NOT NULL CHECK(start_min BETWEEN 0 AND 1439),
              end_min INTEGER NOT NULL CHECK(end_min BETWEEN 1 AND 1440 AND end_min>start_min),
              subject TEXT NOT NULL, title TEXT NOT NULL, objectives TEXT NOT NULL,
              activities TEXT NOT NULL, status TEXT NOT NULL CHECK(status IN ('planned','done','cancelled')),
              notes TEXT NOT NULL, completed_at TEXT
            );
            CREATE INDEX lessons_week ON lessons(day,start_min);
            CREATE TABLE lesson_documents (
              lesson_id TEXT NOT NULL REFERENCES lessons(id) ON DELETE CASCADE,
              document_id TEXT NOT NULL REFERENCES didactic_documents(id) ON DELETE CASCADE,
              PRIMARY KEY(lesson_id,document_id)
            );
          """);
          db.execute('PRAGMA user_version=7');
          db.execute('COMMIT');
        }catch(_){db.execute('ROLLBACK');rethrow;}
      }
      if(version<8){
        db.execute('BEGIN IMMEDIATE');
        try{
          db.execute('CREATE TABLE document_templates (id TEXT PRIMARY KEY,payload TEXT NOT NULL,updated_at TEXT NOT NULL)');
          db.execute('PRAGMA user_version=8');db.execute('COMMIT');
        }catch(_){db.execute('ROLLBACK');rethrow;}
      }
      if(version<9){
        db.execute('BEGIN IMMEDIATE');
        try{
          db.execute("""
            CREATE TABLE teacher_subjects(id TEXT PRIMARY KEY,name TEXT NOT NULL COLLATE NOCASE UNIQUE,color INTEGER NOT NULL CHECK(color BETWEEN 0 AND 5),objectives TEXT NOT NULL);
            CREATE TABLE teaching_assignments(id TEXT PRIMARY KEY,class_id TEXT NOT NULL REFERENCES school_classes(id),subject_id TEXT NOT NULL REFERENCES teacher_subjects(id),UNIQUE(class_id,subject_id));
            CREATE TABLE timetable_slots(id TEXT PRIMARY KEY,assignment_id TEXT NOT NULL REFERENCES teaching_assignments(id),weekday INTEGER NOT NULL CHECK(weekday BETWEEN 1 AND 7),start_min INTEGER NOT NULL CHECK(start_min BETWEEN 0 AND 1439),end_min INTEGER NOT NULL CHECK(end_min BETWEEN 1 AND 1440 AND end_min>start_min),valid_from TEXT NOT NULL,valid_until TEXT NOT NULL CHECK(valid_until>=valid_from));
            CREATE TABLE timetable_exceptions(id TEXT PRIMARY KEY,day TEXT NOT NULL,reason TEXT NOT NULL,slot_id TEXT REFERENCES timetable_slots(id));
            CREATE TABLE timetable_occurrences(slot_id TEXT NOT NULL REFERENCES timetable_slots(id),day TEXT NOT NULL,lesson_id TEXT UNIQUE REFERENCES lessons(id) ON DELETE SET NULL,PRIMARY KEY(slot_id,day));
          """);
          db.execute('PRAGMA user_version=9');db.execute('COMMIT');
        }catch(_){db.execute('ROLLBACK');rethrow;}
      }
    } catch (_) {
      db.close();
      rethrow;
    }
  }
  final Database db;
  void close() => db.close();
}
