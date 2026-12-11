import 'package:ems/core/network/ems_db.dart';
import 'package:ems/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ems/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:ems/features/auth/domain/usecases/get_employee_user.dart';
import 'package:ems/features/auth/domain/usecases/login_employee.dart';
import 'package:ems/features/dashboard/data/repositories/employee_dashboard_repository_impl.dart';
import 'package:ems/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:ems/features/attendance/domain/usecases/attendance_use_cases.dart';
import 'package:ems/features/leave/data/repositories/leave_repository_impl.dart';
import 'package:ems/features/leave/domain/usecases/leave_use_cases.dart';
import 'package:ems/features/dashboard/domain/usecases/load_employee_dashboard.dart';
import 'package:ems/features/documents/data/repositories/documents_repository_impl.dart';
import 'package:ems/features/documents/domain/usecases/get_employee_documents.dart';
import 'package:ems/features/employee/data/repositories/employee_repository_impl.dart';
import 'package:ems/features/employee/domain/usecases/employee_use_cases.dart';
import 'package:ems/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:ems/features/notifications/domain/usecases/notification_use_cases.dart';
import 'package:ems/features/notifications/presentation/services/notification_service.dart';
import 'package:ems/features/payroll/data/repositories/payroll_repository_impl.dart';
import 'package:ems/features/payroll/domain/usecases/payroll_use_cases.dart';
import 'package:ems/features/performance/data/repositories/performance_repository_impl.dart';
import 'package:ems/features/performance/domain/usecases/load_performance_overview.dart';
import 'package:ems/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:ems/features/profile/domain/usecases/get_employee_profile.dart';

/// Application composition root. Concrete implementations are created here.
/// Screens call application use-cases rather than running SQL or creating repos.
class AppServices {
  AppServices._();

  static final EmsDb _db = EmsDb.instance;

  static final _authRepository = AuthRepositoryImpl(AuthRemoteDataSource(_db));
  static final loginEmployee = LoginEmployee(_authRepository);
  static final getEmployeeUser = GetEmployeeUser(_authRepository);

  static final _employeeRepository = EmployeeRepositoryImpl(_db);
  static final employee = EmployeeUseCases(_employeeRepository);

  static final _attendanceRepository = AttendanceRepositoryImpl(_db);
  static final attendance = AttendanceUseCases(_attendanceRepository);

  static final _leaveRepository = LeaveRepositoryImpl(_db);
  static final leave = LeaveUseCases(_leaveRepository);

  static final _notificationsRepository = NotificationRepositoryImpl(
    _db,
    NotificationService.instance,
  );
  static final notifications = NotificationUseCases(_notificationsRepository);

  static final _dashboardRepository = EmployeeDashboardRepositoryImpl(
    _db,
    _notificationsRepository,
  );
  static final loadEmployeeDashboard = LoadEmployeeDashboard(_dashboardRepository);

  static final _performanceRepository = PerformanceRepositoryImpl(_db);
  static final loadPerformanceOverview = LoadPerformanceOverview(_performanceRepository);

  static final _payrollRepository = PayrollRepositoryImpl(_db);
  static final payroll = PayrollUseCases(_payrollRepository);

  static final _documentsRepository = DocumentsRepositoryImpl(_db);
  static final getEmployeeDocuments = GetEmployeeDocuments(_documentsRepository);

  static final _profileRepository = ProfileRepositoryImpl(_db);
  static final getEmployeeProfile = GetEmployeeProfile(_profileRepository);
}
