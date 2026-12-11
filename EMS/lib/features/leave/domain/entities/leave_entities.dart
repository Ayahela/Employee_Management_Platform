class LeaveBalance {
  const LeaveBalance(this.type, this.total, this.used);
  final String type;
  final double total;
  final double used;
  double get left => (total - used).clamp(0, double.infinity).toDouble();
}

class LeaveRequestItem {
  const LeaveRequestItem({
    required this.id,
    required this.type,
    required this.fromDate,
    required this.toDate,
    required this.days,
    required this.requestedAt,
    required this.reason,
    required this.status,
  });

  final int id;
  final String type;
  final String fromDate;
  final String toDate;
  final int days;
  final String requestedAt;
  final String reason;
  final String status;

  bool get isPending => status.toLowerCase() == 'pending';
}

class EarlyDepartureRequest {
  const EarlyDepartureRequest({
    required this.id,
    required this.requestDate,
    required this.departureTime,
    required this.reason,
    required this.status,
    this.decidedAt,
  });

  final int id;
  final String requestDate;
  final String departureTime;
  final String reason;
  final String status;
  final String? decidedAt;

  bool get isPending => status.toLowerCase() == 'pending';
}
