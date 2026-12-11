class DocumentRecord {
  DocumentRecord(
    this.employee,
    this.type,
    this.uploaded,
    this.expires,
    this.status, {
    this.dbId,
    this.employeeId,
    this.path,
  });

  final String employee;
  final String type;
  final String status;
  final String? dbId;
  final String? employeeId;
  final String? path;
  final DateTime uploaded;
  final DateTime? expires;
}
