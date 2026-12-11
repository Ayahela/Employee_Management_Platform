import 'package:ems/features/leave/domain/entities/leave_entities.dart';
import 'package:ems/features/leave/domain/repositories/leave_repository.dart';

class LeaveUseCases {
  const LeaveUseCases(this._repository);
  final LeaveRepository _repository;

  List<String> get leaveTypes => _repository.leaveTypes;
  Future<List<LeaveBalance>> balances() => _repository.balances();
  Future<List<LeaveRequestItem>> leaveRequests() => _repository.leaveRequests();
  Future<void> requestLeave({
    required String type,
    required String fromDate,
    required String toDate,
    required int days,
    required String reason,
  }) =>
      _repository.requestLeave(
        type: type,
        fromDate: fromDate,
        toDate: toDate,
        days: days,
        reason: reason,
      );
  Future<void> cancelLeaveRequest(int id) => _repository.cancelLeaveRequest(id);

  Future<List<EarlyDepartureRequest>> earlyDepartures() =>
      _repository.earlyDepartures();
  Future<void> requestEarlyDeparture({
    required String requestDate,
    required String departureTime,
    required String reason,
  }) =>
      _repository.requestEarlyDeparture(
        requestDate: requestDate,
        departureTime: departureTime,
        reason: reason,
      );
  Future<void> cancelEarlyDeparture(int id) =>
      _repository.cancelEarlyDeparture(id);
}
