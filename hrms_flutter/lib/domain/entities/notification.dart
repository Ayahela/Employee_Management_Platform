class Announcement {
  Announcement(this.title, this.body, this.audience, this.date, this.status, {this.dbId});
  final String? dbId;

  final String title;
  final String body;
  final String audience;
  final DateTime date;
  String status;
}

class AppNotification {
  AppNotification(
    this.category,
    this.message,
    this.when,
    this.route, [
    this.read = false,
    this.dbId,
  ]);
  final String? dbId;

  final String category;
  final String message;
  final String when;
  final String route;
  bool read;
}
