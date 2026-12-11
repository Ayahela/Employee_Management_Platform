import 'package:ems/features/leave/domain/entities/leave_entities.dart';

abstract class LeaveRepository {
  List<String> get leaveTypes;
  Future<List<LeaveBalance>> balances();
  Future<List<LeaveRequestItem>> leaveRequests();
  Future<void> requestLeave({
    required String type,
    required String fromDate,
    required String toDate,
    required int days,
    required String reason,
  });
  Future<void> cancelLeaveRequest(int id);

  Future<List<EarlyDepartureRequest>> earlyDepartures();
  Future<void> requestEarlyDeparture({
    required String requestDate,
    required String departureTime,
    required String reason,
  });
  Future<void> cancelEarlyDeparture(int id);
}
