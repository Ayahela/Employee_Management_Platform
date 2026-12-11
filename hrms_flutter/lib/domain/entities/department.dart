class Department {
  Department(
    this.name,
    this.manager,
    this.count,
    this.description,
    this.team, {
    this.dbId,
    this.managerId,
  });

  String name;
  String manager;
  String description;
  String? dbId;
  String? managerId;
  int count;
  List<String> team;
}
