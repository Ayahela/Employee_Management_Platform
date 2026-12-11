import 'package:ems/features/performance/domain/entities/performance_overview.dart';

abstract class PerformanceRepository {
  Future<PerformanceOverview> load();
}
