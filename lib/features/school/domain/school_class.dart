class SchoolClass {
  SchoolClass({required this.id, required this.year, required this.grade, required String section, this.archived = false, this.schoolId = 'demo-school', this.groupId})
      : section = section.trim().toUpperCase() {
    if (grade < 1 || grade > 5 || this.section.isEmpty || id.isEmpty) {
      throw ArgumentError('Classe non valida');
    }
  }
  final bool archived;
  final String schoolId;
  final String? groupId;
  final String id;
  final String year;
  final int grade;
  final String section;
  String get label => '$gradeª $section';
}
