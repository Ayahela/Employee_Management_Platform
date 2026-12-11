import 'package:ems/features/performance/domain/entities/performance_overview.dart';
import 'package:ems/features/performance/domain/repositories/performance_repository.dart';

class LoadPerformanceOverview {
  const LoadPerformanceOverview(this._repository);
  final PerformanceRepository _repository;
  Future<PerformanceOverview> call() => _repository.load();
}
