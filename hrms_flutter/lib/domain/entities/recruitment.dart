class Candidate {
  Candidate(this.name, this.position, this.applied, this.stage, {this.dbId});
  final String? dbId;

  final String name;
  final String position;
  final String applied;
  String stage;
}

class Vacancy {
  Vacancy(this.title, this.department, this.openings, [this.status = 'Active', this.dbId]);
  final String? dbId;

  String title;
  String department;
  String status;
  int openings;
}
