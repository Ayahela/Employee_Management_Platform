import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import '../../core/db/ems_db.dart';
import '../../core/config/turso_config.dart';
import '../../data/repositories/turso_repositories.dart';
import '../layout/app_page.dart';

import '../../core/constants/app_constants.dart';
import '../../core/error/error_mapper.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/geo_utils.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/document_record.dart';
import '../../domain/entities/employee.dart';
import '../../domain/entities/leave_request.dart';
import '../../domain/entities/notification.dart';
import '../../domain/entities/performance_review.dart';
import '../../domain/entities/performance_goal.dart';
import '../../domain/entities/recruitment.dart';
import '../../domain/entities/role.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../../domain/repositories/department_repository.dart';
import '../../domain/repositories/document_repository.dart';
import '../../domain/repositories/employee_repository.dart';
import '../../domain/repositories/leave_repository.dart';
import '../../domain/services/attendance_domain_service.dart';
import '../../domain/services/department_domain_service.dart';
import '../../domain/services/document_domain_service.dart';
import '../../domain/services/leave_domain_service.dart';
import '../../domain/services/role_permission_service.dart';

/// Application state coordinator (Presentation ViewModel).
/// Delegates persistence to Repositories and business rules to Domain Services.
class AppState extends ChangeNotifier {
  AppState({
    EmployeeRepository? employeeRepo,
    DepartmentRepository? departmentRepo,
    AttendanceRepository? attendanceRepo,
    LeaveRepository? leaveRepo,
    DocumentRepository? documentRepo,
    AttendanceDomainService attendanceService = const AttendanceDomainService(),
    LeaveDomainService leaveService = const LeaveDomainService(),
    DocumentDomainService documentService = const DocumentDomainService(),
    DepartmentDomainService departmentService = const DepartmentDomainService(),
    RolePermissionService roleService = const RolePermissionService(),
  })  : _employeeRepo = employeeRepo,
        _departmentRepo = departmentRepo,
        _attendanceRepo = attendanceRepo,
        _leaveRepo = leaveRepo,
        _documentRepo = documentRepo,
        _attendanceService = attendanceService,
        _leaveService = leaveService,
        _documentService = documentService,
        _departmentService = departmentService,
        _roleService = roleService {
    _syncHolidayKeys();
  }

  factory AppState.create() {
    final db = EmsDb.instance;
    return AppState(employeeRepo: TursoEmployeeRepository(db),
      departmentRepo: TursoDepartmentRepository(db),
      attendanceRepo: TursoAttendanceRepository(db),
      leaveRepo: TursoLeaveRepository(db), documentRepo: TursoDocumentRepository(db));
  }

  final EmployeeRepository? _employeeRepo;
  final DepartmentRepository? _departmentRepo;
  final AttendanceRepository? _attendanceRepo;
  final LeaveRepository? _leaveRepo;
  final DocumentRepository? _documentRepo;

  final AttendanceDomainService _attendanceService;
  final LeaveDomainService _leaveService;
  final DocumentDomainService _documentService;
  final DepartmentDomainService _departmentService;
  final RolePermissionService _roleService;

  bool get _hasBackend => _employeeRepo != null;

  DateTime get today => dateOnly(DateTime.now());

  DateTime _now() => DateTime.now();

  bool loading = false;
  String? loadError;

  // All collections start empty. UI data must be loaded from the configured backend.
  final List<Employee> employees = [];
  final List<Department> departments = [];
  final List<DocumentRecord> documents = [];
  final List<LeaveRequest> leaves = [];
  final List<Holiday> holidays = [];
  final List<AttendanceRecord> attendance = [];

  final List<Announcement> announcements = [];
  final List<AppNotification> notifications = [];
  final List<Vacancy> vacancies = [];
  final List<Candidate> candidates = [];
  final Map<String, double> scores = {};
  final List<PerformanceReview> performanceReviews = [];
  final List<PerformanceGoal> performanceGoals = [];
  final Map<String, dynamic> dashboardSummary = {};
  final EmsDb _turso = EmsDb.instance;
  final List<AppRole> roles = [];
  final List<Map<String, dynamic>> dailyPermissionRequests = [];

  final Map<int, Map<String, List<int>>> _balancesByYear = {};
  final Map<String, List<List<bool>>> _permissions = {};
  final Set<String> holidayKeys = {};
  final Set<String> _loadedMonths = {};

  AttendanceSettings attendanceSettings = const AttendanceSettings();
  String? attendanceError;
  String? leaveError;
  String? workflowSetupError;
  static bool _workflowTriggersReady = false;

  List<String> get departmentNames => [for (final d in departments) d.name];
  int get unread => notifications.where((n) => !n.read).length;
  int get pendingLeaves => leaves.where((l) => l.status == 'Pending').length;
  int get pendingDailyPermissions => dailyPermissionRequests.where((r) => '${r['status'] ?? ''}'.toLowerCase() == 'pending').length;

  List<int> balanceOf(Employee e, {int? year}) =>
      _balancesByYear[year ?? today.year]?[e.id] ??
      const [0, 0, 0];

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  Future<void> _loadPerformance() async {
    if (!TursoConfig.configured) return;
    final rows = await _turso.query('''
      SELECT pe.evaluation_id, pe.user_id, pe.period_type, pe.period_label,
             pe.overall_score, pe.summary, pe.evaluated_at, pe.created_at,
             (SELECT pr.score FROM performance_ratings pr
                WHERE pr.evaluation_id = pe.evaluation_id
                  AND lower(pr.criterion) = 'performance percentage'
                ORDER BY pr.rating_id DESC LIMIT 1) AS performance_percentage,
             u.full_name,
             (SELECT group_concat(title, ', ') FROM performance_goals g WHERE g.user_id = pe.user_id) AS goals,
             (SELECT group_concat(feedback, ' | ') FROM manager_feedback f WHERE f.evaluation_id = pe.evaluation_id) AS manager_feedback,
             (SELECT group_concat(title || ': ' || COALESCE(action_steps, ''), ' | ')
                FROM improvement_plans ip WHERE ip.evaluation_id = pe.evaluation_id) AS improvement_plan
      FROM performance_evaluations pe
      JOIN users u ON u.user_id = pe.user_id
      ORDER BY COALESCE(pe.evaluated_at, pe.created_at) DESC
    ''');
    performanceReviews
      ..clear()
      ..addAll(rows.map((r) {
        final overall = (r['overall_score'] as num?)?.toDouble() ?? 0;
        final storedPercentage = (r['performance_percentage'] as num?)?.toDouble();
        // New records store the 1-5 rating in overall_score and the original
        // percentage in performance_ratings. Older records may still hold 0-100.
        final score = storedPercentage ?? (overall <= 5 ? overall * 20 : overall);
        final rating = overall <= 5
            ? overall
            : (overall < 50 ? 1.0 : overall < 65 ? 2.0 : overall < 80 ? 3.0 : overall < 90 ? 4.0 : 5.0);
        return PerformanceReview(
          id: '${r['evaluation_id']}', employeeId: '${r['user_id']}',
          employeeName: '${r['full_name'] ?? 'Unknown'}',
          cycle: '${r['period_type'] ?? 'Monthly'}',
          performance: '${r['summary'] ?? ''}', performanceScore: score,
          rating: rating, goals: '${r['goals'] ?? ''}',
          managerFeedback: '${r['manager_feedback'] ?? ''}',
          improvementPlan: '${r['improvement_plan'] ?? ''}',
          reviewedAt: DateTime.tryParse('${r['evaluated_at'] ?? r['created_at']}') ?? DateTime.now(),
        );
      }));
    scores.clear();
    for (final review in performanceReviews) { scores[review.employeeId] = review.rating; }
  }


  Future<void> _loadPerformanceGoals() async {
    if (!TursoConfig.configured) return;
    final rows = await _turso.query('''
      SELECT g.goal_id, g.user_id, g.title, g.description, g.target_date,
             g.progress, g.status, g.created_at, u.full_name AS employee_name
      FROM performance_goals g
      LEFT JOIN users u ON u.user_id = g.user_id
      ORDER BY COALESCE(g.target_date, '9999-12-31'), g.created_at DESC, g.goal_id DESC
    ''');
    performanceGoals
      ..clear()
      ..addAll(rows.map((r) => PerformanceGoal(
        id: '${r['goal_id']}',
        employeeId: '${r['user_id']}',
        employeeName: '${r['employee_name'] ?? 'Unknown employee'}',
        title: '${r['title'] ?? ''}',
        description: '${r['description'] ?? ''}',
        targetDate: DateTime.tryParse('${r['target_date'] ?? ''}'),
        progress: ((r['progress'] as num?)?.toInt() ?? 0).clamp(0, 100),
        status: '${r['status'] ?? 'not_started'}',
        createdAt: DateTime.tryParse('${r['created_at'] ?? ''}'),
      )));
  }

  Future<void> _ensureWorkflowTriggers() async {
    if (_workflowTriggersReady) return;

    await _turso.query('''
      CREATE INDEX IF NOT EXISTS idx_early_departure_employee_date_status
      ON early_departure_requests(employee_id, request_date, status)
    ''');

    // Older migrations used invalid categories such as "Performance" and
    // "Early Departure". The notifications table only accepts the following
    // lowercase categories: leave, attendance, contract, announcement, system.
    // Drop any notification-producing trigger attached to these workflow tables,
    // even if an older local migration gave it a different name.
    final existing = await _turso.query("""
      SELECT name
      FROM sqlite_master
      WHERE type = 'trigger'
        AND tbl_name IN ('performance_goals', 'performance_evaluations', 'early_departure_requests', 'holidays')
        AND lower(COALESCE(sql, '')) LIKE '%insert into notifications%'
    """);
    for (final row in existing) {
      final name = '${row['name'] ?? ''}';
      if (RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) {
        await _turso.query('DROP TRIGGER IF EXISTS "$name"');
      }
    }

    // Explicitly remove historic trigger names from earlier migrations too.
    const legacyNames = [
      'trg_hrms_goal_progress_employee_v1',
      'trg_hrms_performance_created_employee_v1',
      'trg_hrms_performance_updated_employee_v1',
      'trg_hrms_early_departure_to_hr_v1',
      'trg_hrms_early_departure_to_hr_v2',
      'trg_hrms_goal_created_employee_v2',
      'trg_hrms_goal_progress_employee_v2',
      'trg_hrms_goal_details_employee_v2',
      'trg_hrms_goal_deleted_employee_v2',
      'trg_hrms_performance_created_employee_v2',
      'trg_hrms_performance_updated_employee_v2',
      'trg_hrms_early_departure_to_hr_v3',
      'trg_hrms_goal_created_employee_v3',
      'trg_hrms_goal_progress_employee_v3',
      'trg_hrms_goal_details_employee_v3',
      'trg_hrms_goal_deleted_employee_v3',
      'trg_hrms_performance_created_employee_v3',
      'trg_hrms_performance_updated_employee_v3',
      'trg_hrms_early_departure_to_hr_v4',
      'trg_hrms_holiday_created_employee_v1',
      'trg_hrms_holiday_created_employee_v2',
    ];
    for (final name in legacyNames) {
      await _turso.query('DROP TRIGGER IF EXISTS $name');
    }

    await _turso.query('''
      CREATE TRIGGER trg_hrms_goal_created_employee_v3
      AFTER INSERT ON performance_goals
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        VALUES (NEW.user_id, 'system', 'A new performance goal was assigned: ' || COALESCE(NEW.title, 'Performance goal') || '.', 0);
      END
    ''');
    await _turso.query('''
      CREATE TRIGGER trg_hrms_goal_progress_employee_v3
      AFTER UPDATE OF progress ON performance_goals
      WHEN OLD.progress IS NOT NEW.progress
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        VALUES (NEW.user_id, 'system', 'Progress on your goal "' || COALESCE(NEW.title, 'Performance goal') || '" is now ' || COALESCE(NEW.progress, 0) || '%.', 0);
      END
    ''');
    await _turso.query('''
      CREATE TRIGGER trg_hrms_goal_details_employee_v3
      AFTER UPDATE OF title, description, target_date ON performance_goals
      WHEN OLD.title IS NOT NEW.title OR OLD.description IS NOT NEW.description OR OLD.target_date IS NOT NEW.target_date
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        VALUES (NEW.user_id, 'system', 'Your performance goal "' || COALESCE(NEW.title, 'Performance goal') || '" was updated.', 0);
      END
    ''');
    await _turso.query('''
      CREATE TRIGGER trg_hrms_goal_deleted_employee_v3
      BEFORE DELETE ON performance_goals
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        VALUES (OLD.user_id, 'system', 'The performance goal "' || COALESCE(OLD.title, 'Performance goal') || '" was removed.', 0);
      END
    ''');
    await _turso.query('''
      CREATE TRIGGER trg_hrms_performance_created_employee_v3
      AFTER INSERT ON performance_evaluations
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        VALUES (NEW.user_id, 'system', 'A performance evaluation was added for ' || COALESCE(NEW.period_label, 'your review period') || '.', 0);
      END
    ''');
    await _turso.query('''
      CREATE TRIGGER trg_hrms_performance_updated_employee_v3
      AFTER UPDATE OF overall_score, summary, status, evaluated_at ON performance_evaluations
      WHEN OLD.overall_score IS NOT NEW.overall_score OR OLD.summary IS NOT NEW.summary OR OLD.status IS NOT NEW.status OR OLD.evaluated_at IS NOT NEW.evaluated_at
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        VALUES (NEW.user_id, 'system', 'Your performance evaluation for ' || COALESCE(NEW.period_label, 'the current period') || ' was updated.', 0);
      END
    ''');
    await _turso.query('''
      CREATE TRIGGER trg_hrms_daily_permission_to_hr_v1
      AFTER INSERT ON early_departure_requests
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        SELECT hr.user_id,
               'leave',
               COALESCE((SELECT e.full_name FROM users e WHERE CAST(e.user_id AS TEXT) = CAST(NEW.employee_id AS TEXT) LIMIT 1), 'An employee') ||
               ' requested a daily permission to leave early today at ' || COALESCE(NEW.departure_time, '') ||
               CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE '. Reason: ' || NEW.reason END,
               0
        FROM users hr
        WHERE COALESCE(hr.is_active, 1) = 1
          AND lower(trim(COALESCE(hr.role, 'employee'))) <> 'employee';

        INSERT INTO notifications (user_id, category, message, is_read)
        SELECT NULL, 'leave',
               COALESCE((SELECT e.full_name FROM users e WHERE CAST(e.user_id AS TEXT) = CAST(NEW.employee_id AS TEXT) LIMIT 1), 'An employee') ||
               ' requested a daily permission to leave early today at ' || COALESCE(NEW.departure_time, '') ||
               CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE '. Reason: ' || NEW.reason END,
               0
        WHERE NOT EXISTS (
          SELECT 1 FROM users hr
          WHERE COALESCE(hr.is_active, 1) = 1
            AND lower(trim(COALESCE(hr.role, 'employee'))) <> 'employee'
        );
      END
    ''');
    await _turso.query('''
      CREATE TRIGGER trg_hrms_daily_permission_decision_employee_v1
      AFTER UPDATE OF status ON early_departure_requests
      WHEN OLD.status IS NOT NEW.status
        AND NEW.status IN ('Approved', 'Rejected')
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        VALUES (
          CAST(NEW.employee_id AS INTEGER),
          'leave',
          'Your daily permission to leave early today at ' || COALESCE(NEW.departure_time, '') || ' was ' || NEW.status || '.',
          0
        );
      END
    ''');
    await _turso.query('''
      CREATE TRIGGER trg_hrms_holiday_created_employee_v2
      AFTER INSERT ON holidays
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        SELECT user_id, 'announcement',
               'Company holiday added: ' || COALESCE(NEW.name, 'Public holiday') || ' on ' || COALESCE(NEW.holiday_date, '') || '.',
               0
        FROM users
        WHERE COALESCE(is_active, 1) = 1 AND lower(trim(COALESCE(role, 'employee'))) = 'employee';
      END
    ''');
    _workflowTriggersReady = true;
  }
  Future<void> _purgePreviousMonthDepartureRequests() async {
    // Requests remain visible during the first day of a new month. On day 2
    // (or the next time the app opens after it), clear all requests from prior months.
    if (today.day < 2) return;
    final firstDayOfMonth = isoDate(DateTime(today.year, today.month, 1));
    await _turso.query(
      'DELETE FROM early_departure_requests WHERE date(request_date) < ?',
      [firstDayOfMonth],
    );
  }

  Future<void> _refreshNotifications() async {
    final rows = await _turso.query('''
      SELECT n.notification_id, n.category, n.message, n.is_read, n.created_at
      FROM notifications n
      LEFT JOIN users recipient ON recipient.user_id = n.user_id
      WHERE (lower(n.message) LIKE '%requested a daily permission to leave early today%' OR lower(n.message) LIKE '%submitted a%leave request%')
        AND (n.user_id IS NULL OR lower(trim(COALESCE(recipient.role, ''))) <> 'employee')
      ORDER BY n.created_at DESC, n.notification_id DESC
    ''');
    notifications
      ..clear()
      ..addAll(rows.map((r) => AppNotification(
        '${r['category']}', '${r['message']}', '${r['created_at']}',
        AppPage.notifications.route,
        (r['is_read'] as num?)?.toInt() == 1,
        '${r['notification_id']}',
      )));
  }

  String _goalStatus(int progress) => progress >= 100
      ? 'completed'
      : progress <= 0
          ? 'not_started'
          : 'in_progress';

  Future<String?> savePerformanceGoal({
    String? goalId,
    required Employee employee,
    required String title,
    required String description,
    DateTime? targetDate,
  }) async {
    if (!TursoConfig.configured) return 'Turso is not configured.';
    if (employee.dbId == null) return 'Employee does not have a Turso user_id.';
    if (title.trim().isEmpty) return 'Enter a goal title.';
    try {
      final userId = int.parse(employee.dbId!);
      if (goalId == null) {
        await _turso.query('''
          INSERT INTO performance_goals
            (goal_id, user_id, set_by, title, description, target_date, progress, status)
          SELECT COALESCE(MAX(goal_id), 0) + 1, ?, NULL, ?, ?, ?, 0, 'not_started'
          FROM performance_goals
        ''', [userId, title.trim(), description.trim(), targetDate == null ? null : isoDate(targetDate)]);
      } else {
        await _turso.query('''
          UPDATE performance_goals
          SET user_id = ?, title = ?, description = ?, target_date = ?
          WHERE goal_id = ?
        ''', [userId, title.trim(), description.trim(), targetDate == null ? null : isoDate(targetDate), int.parse(goalId)]);
      }
      await _loadPerformanceGoals();
      await _refreshNotifications();
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  Future<String?> updatePerformanceGoalProgress(String goalId, int progress) async {
    if (!TursoConfig.configured) return 'Turso is not configured.';
    final value = progress.clamp(0, 100);
    try {
      await _turso.query(
        'UPDATE performance_goals SET progress = ?, status = ? WHERE goal_id = ?',
        [value, _goalStatus(value), int.parse(goalId)],
      );
      await _loadPerformanceGoals();
      await _refreshNotifications();
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  Future<String?> deletePerformanceGoal(String goalId) async {
    if (!TursoConfig.configured) return 'Turso is not configured.';
    try {
      await _turso.query('DELETE FROM performance_goals WHERE goal_id = ?', [int.parse(goalId)]);
      await _loadPerformanceGoals();
      await _refreshNotifications();
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }


  Future<void> _loadDashboardSummary() async {
    if (!TursoConfig.configured) return;
    try {
      final rows = await _turso.query('SELECT * FROM hr_dashboard_summary');
      if (rows.isNotEmpty) { dashboardSummary..clear()..addAll(rows.first); return; }
    } catch (_) { /* Calculate directly from the real tables below. */ }
    final rows = await _turso.query('''SELECT
      (SELECT COUNT(*) FROM users WHERE role='employee' AND is_active=1) AS active_employees,
      (SELECT COUNT(*) FROM attendance WHERE work_date=date('now','+2 hours')) AS attendance_records_today,
      (SELECT COUNT(*) FROM early_departure_requests WHERE status='Pending') AS pending_early_departure_requests,
      (SELECT COUNT(*) FROM performance_evaluations WHERE date(COALESCE(evaluated_at,created_at))>=date('now','start of month')) AS performance_reviews_this_month,
      (SELECT COALESCE(SUM(basic+bonus+overtime-deductions),0) FROM monthly_salaries WHERE period=strftime('%Y-%m','now')) AS monthly_net_payroll''');
    if(rows.isNotEmpty) dashboardSummary..clear()..addAll(rows.first);
  }

  Future<String?> savePerformanceReview({
    required Employee employee, required String cycle, required String performance,
    required double performanceScore, required String goals,
    required String managerFeedback, required String improvementPlan,
  }) async {
    if (!TursoConfig.configured) return 'Configure Turso by setting dbToken in lib/core/config/db_config.dart.';
    if (performance.trim().isEmpty) return 'Enter the performance description.';
    if (performanceScore < 0 || performanceScore > 100) return 'Performance must be between 0 and 100.';
    try {
      if (employee.dbId == null) return 'Employee does not have a Turso user_id.';
      final userId = int.parse(employee.dbId!);
      final rating = performanceScore < 50 ? 1 : performanceScore < 65 ? 2 : performanceScore < 80 ? 3 : performanceScore < 90 ? 4 : 5;
      final inserted = await _turso.query('''
        INSERT INTO performance_evaluations
          (evaluation_id, user_id, period_type, period_label, overall_score, status, summary, evaluated_at)
        VALUES (
          (SELECT COALESCE(MAX(evaluation_id), 0) + 1 FROM performance_evaluations),
          ?, ?, ?, ?, 'completed', ?, strftime('%Y-%m-%d %H:%M:%f', 'now')
        )
        ON CONFLICT(user_id, period_type, period_label)
        DO UPDATE SET
          overall_score = excluded.overall_score,
          status = excluded.status,
          summary = excluded.summary,
          evaluated_at = strftime('%Y-%m-%d %H:%M:%f', 'now')
        RETURNING evaluation_id
      ''', [userId, cycle.toLowerCase(), DateTime.now().toIso8601String().substring(0, 7), rating, performance.trim()]);
      if (inserted.isEmpty) throw Exception('The evaluation was not created.');
      final evaluationId = (inserted.first['evaluation_id'] as num).toInt();
      await _turso.query("DELETE FROM performance_ratings WHERE evaluation_id = ? AND criterion IN ('Overall rating', 'Performance percentage')", [evaluationId]);
      await _turso.query('INSERT INTO performance_ratings (rating_id,evaluation_id, criterion, score) SELECT COALESCE(MAX(rating_id),0)+1,?,?,? FROM performance_ratings', [evaluationId, 'Overall rating', rating]);
      await _turso.query('INSERT INTO performance_ratings (rating_id,evaluation_id, criterion, score) SELECT COALESCE(MAX(rating_id),0)+1,?,?,? FROM performance_ratings', [evaluationId, 'Performance percentage', performanceScore]);
      if (goals.trim().isNotEmpty) {
        for (final goal in goals.split('\n').map((v) => v.trim()).where((v) => v.isNotEmpty)) {
          await _turso.query("INSERT INTO performance_goals (goal_id,user_id, set_by, title, description, progress, status) SELECT COALESCE(MAX(goal_id),0)+1,?,NULL,?,'',0,'not_started' FROM performance_goals", [userId, goal]);
        }
      }
      if (managerFeedback.trim().isNotEmpty) {
        await _turso.query('INSERT INTO manager_feedback (feedback_id,user_id, manager_id, evaluation_id, feedback) SELECT COALESCE(MAX(feedback_id),0)+1,?,NULL,?,? FROM manager_feedback', [userId, evaluationId, managerFeedback.trim()]);
      }
      if (improvementPlan.trim().isNotEmpty) {
        await _turso.query("INSERT INTO improvement_plans (plan_id,user_id, created_by, evaluation_id, title, action_steps, status) SELECT COALESCE(MAX(plan_id),0)+1,?,NULL,?,'Performance improvement plan',?,'active' FROM improvement_plans", [userId, evaluationId, improvementPlan.trim()]);
      }
      await _loadPerformance();
      await _loadPerformanceGoals();
      await _refreshNotifications();
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  // ------------------------------------------------------------------ Loading

  Future<void> load() async {
    if (!TursoConfig.configured) {
      loadError = 'Turso is not configured. Set dbToken in lib/core/config/db_config.dart before running the app.';
      loading = false; notifyListeners(); return;
    }
    loading = true; loadError = null; notifyListeners();
    try {
      await _ensureWorkflowTriggers();
      await _purgePreviousMonthDepartureRequests();
      final loadedDepts = await _departmentRepo!.getDepartments(const {});
      final loadedEmps = await _employeeRepo!.getEmployees(loadedDepts);
      final byId = <String, Employee>{for (final e in loadedEmps) e.dbId!: e};
      final resolvedDepts = await _departmentRepo.getDepartments(byId);
      final loadedDocs = await _documentRepo!.getDocuments(byId, DateTime.now());
      employees..clear()..addAll(loadedEmps);
      departments..clear()..addAll(resolvedDepts);
      documents..clear()..addAll(loadedDocs); recount();
      await _loadLeave(byId);
      await _loadAttendance();
      await _loadPerformance();
      await _loadPerformanceGoals();
      await _loadDashboardSummary();
      await _loadOtherTursoModules();
    } catch (e) { loadError = ErrorMapper.toUserMessage(e); }
    finally { loading = false; notifyListeners(); }
  }

  Future<void> _prepareRecruitmentPipeline() async {
    // Add the rejection timestamp without disturbing existing vacancy/employee data.
    try {
      await _turso.query('ALTER TABLE candidates ADD COLUMN rejected_at TEXT');
    } catch (_) {
      // The column already exists on databases that have run this update before.
    }

    await _turso.query('CREATE TABLE IF NOT EXISTS app_migrations (migration_key TEXT PRIMARY KEY, applied_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP)');
    final migration = await _turso.query("SELECT migration_key FROM app_migrations WHERE migration_key='clear_initial_recruitment_pipeline_v1' LIMIT 1");
    if (migration.isEmpty) {
      // One-time cleanup requested by the user. This does not run on later launches.
      await _turso.query('DELETE FROM candidates');
      await _turso.query("INSERT OR IGNORE INTO app_migrations(migration_key) VALUES ('clear_initial_recruitment_pipeline_v1')");
    }

    // Legacy rejected records start their seven-day retention window on this update.
    await _turso.query("UPDATE candidates SET rejected_at=CURRENT_TIMESTAMP WHERE stage='Rejected' AND rejected_at IS NULL");
    await _turso.query("DELETE FROM candidates WHERE stage='Rejected' AND rejected_at IS NOT NULL AND datetime(rejected_at) <= datetime('now','-7 days')");
  }

  Future<void> _loadOtherTursoModules() async {
    await _prepareRecruitmentPipeline();
    final month = DateTime.now().toIso8601String().substring(0, 7);
    final salaryRows = await _turso.query("SELECT user_id,basic,bonus,deductions,overtime,pay_status FROM monthly_salaries WHERE period=?", [month]);
    final salaries = {for (final r in salaryRows) '${r['user_id']}': r};
    for (final e in employees) {
      final r = salaries[e.dbId];
      if (r == null) { e.bonus=0; e.deductions=0; e.overtime=0; e.payStatus='Pending'; continue; }
      e.basic=(r['basic'] as num?)?.toDouble() ?? e.basic;
      e.bonus=(r['bonus'] as num?)?.toDouble() ?? 0;
      e.deductions=(r['deductions'] as num?)?.toDouble() ?? 0;
      e.overtime=(r['overtime'] as num?)?.toDouble() ?? 0;
      e.payStatus='${r['pay_status'] ?? 'Pending'}';
    }
    await _refreshNotifications();
    final aRows = await _turso.query('SELECT announcement_id,title,body,audience,publish_date,status FROM announcements ORDER BY COALESCE(publish_date,created_at) DESC');
    String displayAnnouncementStatus(Object? raw) {
      final value = '${raw ?? 'draft'}'.trim().toLowerCase();
      if (value.isEmpty) return 'Draft';
      return value[0].toUpperCase() + value.substring(1);
    }
    announcements..clear()..addAll(aRows.map((r)=>Announcement('${r['title']}','${r['body']??''}','${r['audience']}',DateTime.tryParse('${r['publish_date']??''}')??DateTime.now(),displayAnnouncementStatus(r['status']),dbId:'${r['announcement_id']}')));
    final vRows = await _turso.query('SELECT vacancy_id,title,department,openings,status FROM vacancies ORDER BY vacancy_id DESC');
    vacancies..clear()..addAll(vRows.map((r)=>Vacancy('${r['title']}','${r['department']??''}',(r['openings'] as num?)?.toInt()??1,'${r['status']}','${r['vacancy_id']}')));
    final cRows = await _turso.query("SELECT candidate_id,name,position,applied,stage FROM candidates WHERE lower(stage) <> 'accepted' ORDER BY candidate_id DESC");
    candidates..clear()..addAll(cRows.map((r)=>Candidate('${r['name']}','${r['position']??''}','${r['applied']??''}','${r['stage']}',dbId:'${r['candidate_id']}')));
    final roleRows = await _turso.query("SELECT r.name,r.description,(SELECT COUNT(*) FROM users u WHERE lower(u.role)=lower(r.name)) AS user_count FROM roles r ORDER BY r.name");
    roles..clear()..addAll(roleRows.map((r)=>AppRole('${r['name']}','${r['description']??''}',(r['user_count'] as num?)?.toInt()??0)));
    // Early-departure requests are deliberately queried separately from annual leave.
    final earlyRows = await _turso.query('''
      SELECT r.id, r.employee_id, r.request_date, r.departure_time, r.reason,
             r.status, r.approved_by, r.decided_at, r.created_at,
             u.full_name AS employee_name, d.name AS department_name
      FROM early_departure_requests r
      LEFT JOIN users u ON CAST(u.user_id AS TEXT) = CAST(r.employee_id AS TEXT)
      LEFT JOIN departments d ON d.department_id = u.department_id
      ORDER BY date(r.request_date) DESC, r.created_at DESC
    ''');
    dailyPermissionRequests..clear()..addAll(earlyRows);
  }

  Future<void> _loadLeave(Map<String, Employee> byId) async {
    leaveError = null;
    try {
      final loadedHolidays = await _leaveRepo!.getHolidays();
      holidays
        ..clear()
        ..addAll(loadedHolidays);
      _syncHolidayKeys();

      final loadedLeaves = await _leaveRepo!.getLeaveRequests(byId);
      leaves
        ..clear()
        ..addAll(loadedLeaves);
      await _refreshBalances(byId);
    } catch (e) {
      leaveError = ErrorMapper.toUserMessage(e);
    }
  }

  Future<void> _refreshBalances([Map<String, Employee>? byId, int? year]) async {
    final map = byId ??
        <String, Employee>{
          for (final e in employees)
            if (e.dbId != null) e.dbId!: e,
        };
    final years = year != null ? [year] : [today.year, today.year + 1];
    for (final y in years) {
      final loaded = await _leaveRepo!.getLeaveBalances(y, map);
      _balancesByYear[y] = loaded;
    }
  }

  Future<void> _loadAttendance() async {
    attendanceError = null;
    try {
      final settings = await _attendanceRepo!.getSettings();
      if (settings != null) {
        attendanceSettings = settings.copyWith(
          weekendDays: settings.weekendDays,
        );
      }
      attendance.clear();
      _loadedMonths.clear();
      await _fetchMonth(today);
      await _fetchMonth(DateTime(today.year, today.month - 1));
    } catch (e) {
      attendanceError = ErrorMapper.toUserMessage(e);
    }
  }

  static String _monthKey(DateTime d) => '${d.year}-${d.month}';

  String _nameOf(String? dbId) =>
      employees.where((e) => e.dbId == dbId).firstOrNull?.name ?? 'Unknown';

  Future<void> _fetchMonth(DateTime m) async {
    final first = DateTime(m.year, m.month, 1);
    final last = DateTime(m.year, m.month + 1, 0);
    final rows = await _attendanceRepo!.getRecords(
      isoDate(first),
      isoDate(last),
      resolveEmployeeName: _nameOf,
    );
    attendance.removeWhere(
      (r) => r.date != null && r.date!.year == first.year && r.date!.month == first.month,
    );
    attendance.addAll(rows);
    _loadedMonths.add(_monthKey(first));
  }

  Future<void> ensureAttendanceMonth(DateTime m) async {
    if (!_hasBackend || _loadedMonths.contains(_monthKey(m))) return;
    try {
      await _fetchMonth(m);
      attendanceError = null;
    } catch (e) {
      attendanceError = ErrorMapper.toUserMessage(e);
    }
    notifyListeners();
  }

  // --------------------------------------------------------------- Attendance

  Set<int> get weekendDays => attendanceSettings.weekendDays;

  bool isWorkingDay(DateTime d) => _attendanceService.isWorkingDay(d, holidayKeys, weekendDays: weekendDays);

  String? holidayName(DateTime d) =>
      holidays.where((h) => sameDay(h.date, d)).firstOrNull?.name;

  bool approvedLeaveOn(Employee e, DateTime day) =>
      _leaveService.approvedLeaveOn(e, day, leaves);

  List<AttendanceRecord> attendanceOn(DateTime day) =>
      _attendanceService.attendanceOn(
        day: day,
        today: today,
        now: _now(),
        backendEnabled: TursoConfig.configured,
        records: attendance,
        employees: employees,
        leaves: leaves,
        holidayKeys: holidayKeys,
        settings: attendanceSettings,
        leaveService: _leaveService,
      );

  AttendanceRecord? todayRecordOf(Employee e) {
    final day = dateOnly(_now());
    for (final r in attendance) {
      if (r.employeeId == e.storageKey && r.date != null && sameDay(r.date!, day)) {
        return r;
      }
    }
    return null;
  }

  Future<String?> checkIn(
    Employee e, {
    GeoFix? fix,
    int? distance,
    bool verified = false,
  }) async {
    final now = _now();
    final day = dateOnly(now);
    if (_hasBackend && e.dbId == null) {
      return 'Still saving this employee. Try again in a second.';
    }
    if (todayRecordOf(e) != null) return '${e.name} already checked in today.';
    if (!isWorkingDay(day)) return 'Check-in is unavailable on weekends and company holidays.';
    if (approvedLeaveOn(e, day)) return '${e.name} is on approved leave today.';

    final lateMin = attendanceSettings.lateMinutesFor(now);
    final status = lateMin > 0 ? 'Late' : 'Present';
    String? id;
    if (_hasBackend) {
      try {
        id = await _attendanceRepo!.insertRecord({
          'employee_id': e.dbId,
          'work_date': isoDate(day),
          'check_in': now.toUtc().toIso8601String(),
          'status': status,
          'late_minutes': lateMin,
          'in_lat': fix?.lat,
          'in_lng': fix?.lng,
          'in_distance_m': distance,
          'in_verified': verified,
        });
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
    }
    final record = AttendanceRecord(
      e.name, '-', '-', '-', '-', status,
      dbId: id,
      employeeId: e.storageKey,
      date: day,
      checkInAt: now,
      lateMinutes: lateMin,
      inDistanceM: distance,
      inVerified: verified,
    )..recalc();
    attendance.insert(0, record);
    notifyListeners();
    return null;
  }

  Future<String?> checkOut(
    Employee e, {
    GeoFix? fix,
    int? distance,
    bool verified = false,
  }) async {
    final r = todayRecordOf(e);
    if (r == null || r.checkInAt == null) return '${e.name} has not checked in today.';
    if (r.checkOutAt != null) return '${e.name} already checked out today.';
    final now = _now();
    if (now.isBefore(r.checkInAt!)) return 'Check-out cannot be before check-in.';

    if (_hasBackend && r.dbId != null) {
      try {
        await _attendanceRepo!.updateRecord(r.dbId!, {
          'check_out': now.toUtc().toIso8601String(),
          'out_lat': fix?.lat,
          'out_lng': fix?.lng,
          'out_distance_m': distance,
          'out_verified': verified,
        });
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
    }
    r.checkOutAt = now;
    r.recalc();
    notifyListeners();
    return null;
  }

  Future<String?> adjustAttendance(
    AttendanceRecord r,
    DateTime day, {
    required String checkInTime,
    required String checkOutTime,
    required String reason,
    required String approver,
  }) async {
    DateTime? at(String hhmm) {
      if (hhmm.isEmpty) return null;
      final p = hhmm.split(':');
      if (p.length != 2) return null;
      final h = int.tryParse(p[0]);
      final m = int.tryParse(p[1]);
      if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
      return DateTime(day.year, day.month, day.day, h, m);
    }

    if (!isWorkingDay(day)) return 'Attendance cannot be entered on weekends or company holidays.';
    final inAt = at(checkInTime);
    final outAt = at(checkOutTime);
    if (inAt == null) return 'Check-in time is required.';
    if (outAt != null && outAt.isBefore(inAt)) return 'Check-out must be after check-in.';

    final lateMin = attendanceSettings.lateMinutesFor(inAt);
    final status = lateMin > 0 ? 'Late' : 'Present';
    final row = <String, dynamic>{
      'check_in': inAt.toUtc().toIso8601String(),
      'check_out': outAt?.toUtc().toIso8601String(),
      'status': status,
      'late_minutes': lateMin,
      'adjusted': true,
      'adjust_reason': reason,
      'adjusted_by': approver,
    };
    final stored = attendance.contains(r);
    String? id = r.dbId;
    if (_hasBackend) {
      try {
        if (stored && id != null) {
          await _attendanceRepo!.updateRecord(id, row);
        } else {
          if (r.employeeId == null) return 'This row has no employee.';
          id = await _attendanceRepo!.insertRecord({
            ...row,
            'employee_id': r.employeeId,
            'work_date': isoDate(day),
            'source': 'Manual entry',
          });
        }
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
    }
    if (stored) {
      r
        ..checkInAt = inAt
        ..checkOutAt = outAt
        ..lateMinutes = lateMin
        ..status = status
        ..adjusted = true
        ..recalc();
    } else {
      final created = AttendanceRecord(
        r.name, '-', '-', '-', '-', status,
        dbId: id,
        employeeId: r.employeeId,
        date: dateOnly(day),
        checkInAt: inAt,
        checkOutAt: outAt,
        lateMinutes: lateMin,
        adjusted: true,
        source: 'Manual entry',
      )..recalc();
      attendance.insert(0, created);
    }
    notifyListeners();
    return null;
  }

  Future<String?> saveAttendanceSettings(AttendanceSettings s) async {
    // Persist exactly the weekend days selected by HR; Friday is not forced.
    final normalized = s.copyWith(weekendDays: s.weekendDays);
    if (_hasBackend) {
      try {
        await _attendanceRepo!.saveSettings(normalized);
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
    }
    attendanceSettings = normalized;
    notifyListeners();
    return null;
  }

  List<AttendanceSummary> monthlySummary(DateTime month) =>
      _attendanceService.monthlySummary(
        month: month,
        today: today,
        now: _now(),
        employees: employees,
        records: attendance,
        leaves: leaves,
        holidayKeys: holidayKeys,
        settings: attendanceSettings,
        leaveService: _leaveService,
      );

  // -------------------------------------------------------------------- Leave

  void _syncHolidayKeys() {
    holidayKeys
      ..clear()
      ..addAll([for (final h in holidays) isoDate(h.date)]);
  }

  String? validateLeave(Employee e, String type, DateTime from, DateTime to) =>
      _leaveService.validateLeave(
        employee: e,
        type: type,
        from: from,
        to: to,
        now: _now(),
        existingLeaves: leaves,
        holidayKeys: holidayKeys,
        weekendDays: weekendDays,
        employeeBalance: balanceOf(e, year: from.year),
      );

  Employee? _employeeOfLeave(LeaveRequest l) => employees
      .where((x) => l.employeeId != null ? x.storageKey == l.employeeId : x.name == l.name)
      .firstOrNull;

  String leaveImpact(LeaveRequest l) {
    final e = _employeeOfLeave(l);
    return _leaveService.leaveImpact(
      leave: l,
      employee: e,
      employeeBalance: e == null ? null : balanceOf(e, year: l.from.year),
      holidayKeys: holidayKeys,
      weekendDays: weekendDays,
    );
  }

  Future<String?> submitLeave(
    Employee e,
    String type,
    DateTime from,
    DateTime to,
    String reason,
  ) async {
    final problem = validateLeave(e, type, from, to);
    if (problem != null) return problem;
    final days = workingDaysBetween(from, to, holidayKeys: holidayKeys, weekendDays: weekendDays);
    final reqDate = _now();
    try {
      String? dbId;
      if (_hasBackend && e.dbId != null) {
        dbId = await _leaveRepo!.insertLeaveRequest(
          employeeDbId: e.dbId!,
          type: type,
          from: from,
          to: to,
          days: days,
          reason: reason,
          requestedOn: reqDate,
        );
      }
      leaves.insert(
        0,
        LeaveRequest(
          e.name,
          e.department,
          type,
          from,
          to,
          reqDate,
          reason,
          'Pending',
          dbId,
          e.storageKey,
          days,
        ),
      );
      notifyListeners();
      return null;
    } catch (err) {
      return ErrorMapper.toUserMessage(err);
    }
  }

  Future<String?> reviewLeave(LeaveRequest l, String status) async {
    if (l.status != 'Pending') return 'This request was already ${l.status.toLowerCase()}.';
    final e = _employeeOfLeave(l);
    final idx = LeaveDomainService.leaveBalanceIndex(l.type);
    final days = l.daysWithHolidays(holidayKeys, weekendDays: weekendDays);
    final leaveYear = l.from.year;
    if (status == 'Approved' && e != null && idx != null && days > balanceOf(e, year: leaveYear)[idx]) {
      return 'Not enough ${l.type} balance (${balanceOf(e, year: leaveYear)[idx]} day(s) left, $days requested). Adjust the balance first.';
    }
    if (_hasBackend && l.dbId != null) {
      try {
        await _leaveRepo!.updateLeaveStatus(l.dbId!, status);
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
      l.status = status;
      try {
        await _refreshBalances(null, leaveYear);
      } catch (err) {
        notifyListeners();
        return 'The request was approved, but the balance could not be refreshed: ${ErrorMapper.toUserMessage(err)}';
      }
    } else {
      if (status == 'Approved' && e != null && idx != null) {
        final b = List<int>.of(balanceOf(e, year: leaveYear));
        b[idx] -= days;
        (_balancesByYear[leaveYear] ??= {})[e.id] = b;
      }
      l.status = status;
    }
    notifyListeners();
    return null;
  }

  Future<String?> deleteLeaveRequest(LeaveRequest leave) async {
    if (leave.dbId == null) return 'This request has no database reference. Refresh and try again.';
    try {
      await _leaveRepo!.deleteLeaveRequest(leave.dbId!);
      leaves.removeWhere((item) => item.dbId == leave.dbId);
      notifyListeners();
      return null;
    } catch (err) {
      return ErrorMapper.toUserMessage(err);
    }
  }

  Future<String?> saveBalance(Employee e, List<int> days, String reason) async {
    if (_hasBackend) {
      if (e.dbId == null) return 'Still saving this employee. Try again in a second.';
      try {
        await _leaveRepo!.saveLeaveBalance(
          employeeDbId: e.dbId!,
          year: today.year,
          days: days,
          reason: reason,
        );
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
    }
    (_balancesByYear[today.year] ??= {})[e.id] = days;
    notifyListeners();
    return null;
  }

  Future<void> _recalculateLeavesForHolidayChange(Set<String> previousHolidays) async {
    for (final l in leaves) {
      if (l.status == 'Rejected') continue;
      final oldDays = l.daysWithHolidays(previousHolidays, weekendDays: weekendDays);
      final newDays = workingDaysBetween(
        l.from,
        l.to,
        holidayKeys: holidayKeys,
        weekendDays: weekendDays,
      );
      if (newDays == oldDays) continue;

      l.storedDays = newDays;
      if (_hasBackend && l.dbId != null) {
        await _leaveRepo!.updateLeaveDays(l.dbId!, newDays);
      }

      if (l.status == 'Approved') {
        final idx = LeaveDomainService.leaveBalanceIndex(l.type);
        final emp = _employeeOfLeave(l);
        if (idx != null && emp != null) {
          final year = l.from.year;
          final b = List<int>.of(balanceOf(emp, year: year));
          b[idx] = (b[idx] + (oldDays - newDays)).clamp(0, 999);
          (_balancesByYear[year] ??= {})[emp.id] = b;
          if (_hasBackend && emp.dbId != null) {
            await _leaveRepo!.saveLeaveBalance(
              employeeDbId: emp.dbId!,
              year: year,
              days: b,
              reason: 'Company holiday adjustment',
            );
          }
        }
      }
    }
  }

  Future<String?> addHoliday(DateTime date, String name) async {
    if (holidays.any((h) => sameDay(h.date, date))) {
      return 'There is already a holiday on ${formatDate(date)}.';
    }
    String? id;
    if (_hasBackend) {
      try {
        id = await _leaveRepo!.insertHoliday(date, name);
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
    }
    final previous = Set<String>.of(holidayKeys);
    holidays
      ..add(Holiday(date, name, dbId: id))
      ..sort((a, b) => a.date.compareTo(b.date));
    _syncHolidayKeys();
    try {
      await _recalculateLeavesForHolidayChange(previous);
      if (_hasBackend) await _refreshNotifications();
    } catch (err) {
      notifyListeners();
      return 'Holiday added, but related data could not be refreshed: ${ErrorMapper.toUserMessage(err)}';
    }
    notifyListeners();
    return null;
  }

  Future<String?> removeHoliday(Holiday h) async {
    if (_hasBackend && h.dbId != null) {
      try {
        await _leaveRepo!.deleteHoliday(h.dbId!);
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
    }
    final previous = Set<String>.of(holidayKeys);
    holidays.remove(h);
    _syncHolidayKeys();
    try {
      await _recalculateLeavesForHolidayChange(previous);
    } catch (err) {
      notifyListeners();
      return 'Holiday removed, but leave balances could not be updated: ${ErrorMapper.toUserMessage(err)}';
    }
    notifyListeners();
    return null;
  }

  // -------------------------------------------------- Employees & Departments

  void recount() {
    if (!TursoConfig.configured) return;
    _departmentService.recount(departments, employees);
  }

  String? _departmentIdFor(String departmentName) =>
      departments.where((d) => d.name == departmentName).firstOrNull?.dbId;

  Future<String?> saveEmployee(
    Employee? existing,
    Employee draft, {
    Uint8List? photoBytes,
    String? photoName,
    String? password,
  }) async {
    if (existing == null) {
      draft.photoBytes = photoBytes ?? draft.photoBytes;
      update(() {
        employees.insert(0, draft);
        recount();
      });
      if (!_hasBackend) return null;
      if (password == null || password.length < 6) {
        employees.remove(draft);
        recount();
        return 'A password of at least 6 characters is required.';
      }
      try {
        draft.dbId = await _employeeRepo!.createEmployee(
          draft,
          _departmentIdFor(draft.department),
          password,
        );
      } catch (e) {
        update(() {
          employees.remove(draft);
          recount();
        });
        return ErrorMapper.toUserMessage(e);
      }
      if (photoBytes != null && photoName != null) {
        try {
          draft.photoPath =
              await _employeeRepo.uploadPhoto(draft.dbId!, photoName, photoBytes);
          await _employeeRepo.updatePhotoPath(draft.dbId!, draft.photoPath!);
          draft.photoUrl = await _employeeRepo.getSignedUrl(draft.photoPath!);
        } catch (e) {
          notifyListeners();
          return 'Saved, but the photo did not upload: ${ErrorMapper.toUserMessage(e)}';
        }
      }
      notifyListeners();
      return null;
    }

    if (_hasBackend) {
      if (existing.dbId == null) {
        return 'Still saving this employee. Try again in a second.';
      }
      try {
        if (photoBytes != null && photoName != null) {
          draft.photoPath = await _employeeRepo!.uploadPhoto(
            existing.dbId!,
            photoName,
            photoBytes,
          );
          draft.photoUrl = await _employeeRepo.getSignedUrl(draft.photoPath!);
        } else {
          draft.photoPath = existing.photoPath;
          draft.photoUrl = existing.photoUrl;
        }
        draft.dbId = existing.dbId;
        await _employeeRepo!.updateEmployee(
          draft,
          _departmentIdFor(draft.department),
        );
      } catch (e) {
        return ErrorMapper.toUserMessage(e);
      }
    }
    draft.photoBytes = photoBytes ?? existing.photoBytes;
    update(() {
      if (!identical(existing, draft)) {
        existing
          ..id = draft.id
          ..name = draft.name
          ..email = draft.email
          ..phone = draft.phone
          ..department = draft.department
          ..position = draft.position
          ..hired = draft.hired
          ..basic = draft.basic
          ..status = draft.status
          ..role = draft.role
          ..photoPath = draft.photoPath
          ..photoUrl = draft.photoUrl
          ..photoBytes = draft.photoBytes;
      }
      recount();
    });
    return null;
  }

  Future<String?> deleteEmployee(Employee e) async {
    if (_hasBackend) {
      if (e.dbId == null) return 'Still saving this employee. Try again in a second.';
      try {
        final paths = [
          for (final d in documents)
            if (d.employeeId == e.dbId && d.path != null) d.path!,
          if (e.photoPath != null) e.photoPath!,
        ];
        await _employeeRepo!.deleteEmployee(e.dbId!);
        try {
          await _documentRepo?.removeFiles(paths);
        } catch (_) {}
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
    }
    update(() {
      employees.remove(e);
      documents.removeWhere((d) => TursoConfig.configured && d.employeeId == e.dbId);
      for (final d in departments) {
        if (TursoConfig.configured && d.managerId == e.dbId) {
          d.manager = '';
          d.managerId = null;
        }
      }
      recount();
    });
    return null;
  }

  Future<String?> saveDepartment(
    Department? existing, {
    required String name,
    Employee? manager,
    required String description,
    String managerName = '',
  }) async {
    if (_hasBackend && manager == null && managerName.isNotEmpty) {
      return 'No employee with that name. Add the employee first.';
    }
    managerName = manager?.name ?? managerName;
    final managerId = manager?.dbId;
    var id = existing?.dbId;
    if (_hasBackend) {
      try {
        if (existing == null) {
          id = await _departmentRepo!.createDepartment(
            name: name,
            description: description,
            managerId: managerId,
          );
        } else {
          await _departmentRepo!.updateDepartment(
            id!,
            name: name,
            description: description,
            managerId: managerId,
          );
        }
      } catch (e) {
        return ErrorMapper.toUserMessage(e);
      }
    }
    update(() {
      final oldName = existing?.name;
      final target = existing ?? Department('', '', 0, '', []);
      target
        ..name = name
        ..manager = managerName
        ..description = description
        ..dbId = id
        ..managerId = managerId;
      if (existing == null) {
        departments.add(target);
      } else if (oldName != name) {
        for (final e in employees.where((e) => e.department == oldName)) {
          e.department = name;
        }
      }
      recount();
    });
    return null;
  }

  String? departmentDeleteBlocker(Department d) =>
      _departmentService.deleteBlocker(
        d,
        employees,
        backendEnabled: TursoConfig.configured,
      );

  Future<String?> deleteDepartment(Department d) async {
    final blocked = departmentDeleteBlocker(d);
    if (blocked != null) return blocked;
    if (_hasBackend) {
      try {
        await _departmentRepo!.deleteDepartment(d.dbId!);
      } catch (e) {
        return ErrorMapper.toUserMessage(e);
      }
    }
    update(() => departments.remove(d));
    return null;
  }

  // ---------------------------------------------------------------- Documents

  Future<String?> uploadDocument(
    Employee e,
    String type,
    DateTime? expires, {
    Uint8List? bytes,
    String? fileName,
  }) async {
    if (_hasBackend && e.dbId == null) {
      return 'Still saving this employee. Try again in a second.';
    }
    final now = _hasBackend ? DateTime.now() : today;
    String? path;
    String? id;
    if (_hasBackend) {
      if (bytes == null || fileName == null) return 'Choose a file to upload.';
      try {
        path = await _documentRepo!.uploadFile(e.dbId!, fileName, bytes);
        id = await _documentRepo.insertDocument(
          employeeDbId: e.dbId!,
          type: type,
          filePath: path,
          fileName: fileName,
          expires: expires,
        );
      } catch (err) {
        if (path != null) {
          try {
            await _documentRepo!.removeFiles([path]);
          } catch (_) {}
        }
        return ErrorMapper.toUserMessage(err);
      }
    }
    update(
      () => documents.insert(
        0,
        DocumentRecord(
          e.name,
          type,
          now,
          expires,
          _documentService.computeStatus(expires, now),
          dbId: id,
          employeeId: e.dbId,
          path: path,
        ),
      ),
    );
    return null;
  }

  Future<String?> documentUrl(String path) async =>
      _documentRepo?.getSignedUrl(path);

  Future<String?> renewDocument(DocumentRecord document, DateTime expires, {required Uint8List bytes, required String fileName}) async {
    if (!TursoConfig.configured || document.dbId == null) return 'Turso connection or document ID is missing.';
    if (bytes.isEmpty) return 'The replacement document is empty.';
    if (bytes.length > 10 * 1024 * 1024) return 'The file must be 10 MB or smaller.';
    try {
      final path = 'data:${_documentMime(fileName)};base64,${base64Encode(bytes)}';
      await _turso.query('UPDATE employee_documents SET file_name=?, file_path=?, expires_at=? WHERE document_id=?', [fileName, path, isoDate(expires), int.parse(document.dbId!)]);
      final index = documents.indexOf(document);
      if (index >= 0) {
        documents[index] = DocumentRecord(document.employee, document.type, DateTime.now(), expires,
          _documentService.computeStatus(expires, DateTime.now()), dbId: document.dbId, employeeId: document.employeeId, path: path);
      }
      notifyListeners();
      return null;
    } catch (e) { return ErrorMapper.toUserMessage(e); }
  }

  // -------------------------------------------------- Turso-backed modules

  Future<String?> submitDailyPermission(
    Employee employee,
    String time,
    String reason,
  ) async {
    if (!TursoConfig.configured || employee.dbId == null) {
      return 'Turso connection or employee ID is missing.';
    }
    // Daily permissions are always for today. The date is set internally and
    // is never selected by the requester.
    final requestedDate = today;
    final timeMatch = RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(time.trim());
    if (!timeMatch) return 'Choose a valid departure time.';
    if (reason.trim().isEmpty) return 'Enter a reason for leaving early.';
    final parts = time.split(':').map(int.parse).toList();
    final requestedMinutes = parts[0] * 60 + parts[1];
    final nowMinutes = DateTime.now().hour * 60 + DateTime.now().minute;
    if (requestedMinutes <= nowMinutes) return 'Choose a departure time later than the current time.';
    try {
      await _purgePreviousMonthDepartureRequests();
      final duplicate = await _turso.query('''
        SELECT id FROM early_departure_requests
        WHERE employee_id = ? AND request_date = ? AND status = 'Pending'
        LIMIT 1
      ''', [employee.dbId, isoDate(requestedDate)]);
      if (duplicate.isNotEmpty) {
        return 'This employee already has a pending daily permission request for today.';
      }
      final rows = await _turso.query('''
        INSERT INTO early_departure_requests
          (employee_id, request_date, departure_time, reason, status)
        VALUES (?, ?, ?, ?, 'Pending')
        RETURNING id, employee_id, request_date, departure_time, reason, status, approved_by, decided_at, created_at
      ''', [employee.dbId, isoDate(requestedDate), time.trim(), reason.trim()]);
      if (rows.isNotEmpty) {
        dailyPermissionRequests.insert(0, {
          ...rows.first,
          'employee_name': employee.name,
          'department_name': employee.department,
        });
      }
      await _refreshNotifications();
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  Future<String?> reviewDailyPermission(String id, String status) async {
    if (!const ['Approved', 'Rejected'].contains(status)) {
      return 'Invalid decision status.';
    }
    try {
      final existing = await _turso.query(
        "SELECT id FROM early_departure_requests WHERE id = ? AND status = 'Pending' LIMIT 1",
        [id],
      );
      if (existing.isEmpty) return 'This request has already been reviewed or no longer exists.';
      await _turso.query('''
        UPDATE early_departure_requests
        SET status = ?, approved_by = 'HR', decided_at = datetime('now')
        WHERE id = ? AND status = 'Pending'
      ''', [status, id]);
      final row = dailyPermissionRequests.where((r) => '${r['id']}' == id).firstOrNull;
      if (row != null) {
        row['status'] = status;
        row['approved_by'] = 'HR';
        row['decided_at'] = DateTime.now().toIso8601String();
      }
      await _refreshNotifications();
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  Future<String?> deleteDailyPermission(String id) async {
    try {
      await _turso.query('DELETE FROM early_departure_requests WHERE id = ?', [id]);
      dailyPermissionRequests.removeWhere((r) => '${r['id']}' == id);
      await _refreshNotifications();
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  Future<String?> savePayroll(Employee e, {double? basic, double? bonus, double? deductions}) async {
    if (!TursoConfig.configured || e.dbId == null) return 'Turso connection or employee ID is missing.';
    final period=DateTime.now().toIso8601String().substring(0,7);
    try {
      final rows=await _turso.query('SELECT salary_id FROM monthly_salaries WHERE user_id=? AND period=? LIMIT 1',[int.parse(e.dbId!),period]);
      final values=[basic??e.basic,bonus??e.bonus,deductions??e.deductions,e.overtime,e.payStatus];
      if(rows.isEmpty) { await _turso.query('INSERT INTO monthly_salaries(salary_id,user_id,period,basic,bonus,deductions,overtime,pay_status) VALUES ((SELECT COALESCE(MAX(salary_id),0)+1 FROM monthly_salaries),?,?,?,?,?,?,?)',[int.parse(e.dbId!),period,...values]); }
      else { await _turso.query('UPDATE monthly_salaries SET basic=?,bonus=?,deductions=?,overtime=?,pay_status=? WHERE salary_id=?',[...values,rows.first['salary_id']]); }
      if(basic!=null) e.basic=basic; if(bonus!=null) e.bonus=bonus; if(deductions!=null) e.deductions=deductions;
      notifyListeners(); return null;
    } catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> addPayrollAdjustment(
    Employee e, {
    required bool isBonus,
    required double amount,
    required String reason,
  }) async {
    if (!TursoConfig.configured) {
      return 'Turso connection is not configured.';
    }

    final userId = int.tryParse(e.dbId ?? '');
    if (userId == null) {
      return 'The employee ID is missing or invalid.';
    }
    if (!amount.isFinite || amount <= 0) {
      return 'Enter an amount greater than zero.';
    }
    if (reason.trim().isEmpty) {
      return 'Enter a reason for this adjustment.';
    }

    final period = DateTime.now().toIso8601String().substring(0, 7);

    try {
      final salaries = await _turso.query(
        '''
        SELECT salary_id, basic, bonus, deductions, overtime, pay_status
        FROM monthly_salaries
        WHERE user_id = ? AND period = ?
        ORDER BY salary_id DESC
        LIMIT 1
        ''',
        [userId, period],
      );

      final currentBonus = salaries.isEmpty
          ? e.bonus
          : (salaries.first['bonus'] as num?)?.toDouble() ?? 0.0;
      final currentDeductions = salaries.isEmpty
          ? e.deductions
          : (salaries.first['deductions'] as num?)?.toDouble() ?? 0.0;

      final newBonus = isBonus ? currentBonus + amount : currentBonus;
      final newDeductions = isBonus
          ? currentDeductions
          : currentDeductions + amount;

      if (salaries.isEmpty) {
        await _turso.query(
          '''
          INSERT INTO monthly_salaries
            (salary_id, user_id, period, basic, bonus, deductions, overtime, pay_status)
          VALUES
            ((SELECT COALESCE(MAX(salary_id), 0) + 1 FROM monthly_salaries),
             ?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            userId,
            period,
            e.basic,
            newBonus,
            newDeductions,
            e.overtime,
            e.payStatus,
          ],
        );
      } else {
        final salaryId = salaries.first['salary_id'];
        await _turso.query(
          '''
          UPDATE monthly_salaries
          SET bonus = ?, deductions = ?
          WHERE salary_id = ?
          ''',
          [newBonus, newDeductions, salaryId],
        );
      }

      // Update the in-memory employee only after the database write succeeds.
      e.bonus = newBonus;
      e.deductions = newDeductions;
      notifyListeners();
      return null;
    } catch (error) {
      return ErrorMapper.toUserMessage(error);
    }
  }

  Future<String?> setPayrollPaid() async {
    try { final period=DateTime.now().toIso8601String().substring(0,7); await _turso.query("UPDATE monthly_salaries SET pay_status='Paid' WHERE period=?",[period]); for(final e in employees) {e.payStatus='Paid';} notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> markNotificationRead(AppNotification n) async {
    try { await _turso.query('UPDATE notifications SET is_read=1 WHERE notification_id=?',[int.parse(n.dbId!)]); n.read=true; notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> markNotificationsRead() async {
    try {
      // HR inbox contains employee leave and daily-permission requests only.
      await _turso.query('''
        UPDATE notifications SET is_read = 1
        WHERE (lower(message) LIKE '%requested a daily permission to leave early today%' OR lower(message) LIKE '%submitted a%leave request%')
          AND (user_id IS NULL OR user_id IN (
            SELECT user_id FROM users
            WHERE lower(trim(COALESCE(role, ''))) <> 'employee'
          ))
      ''');
      for (final n in notifications.where((n) => n.message.toLowerCase().contains('daily permission') || n.message.toLowerCase().contains('leave request'))) { n.read = true; }
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  Future<String?> deleteAnnouncement(Announcement a) async {
    try { await _turso.query('DELETE FROM announcements WHERE announcement_id=?',[int.parse(a.dbId!)]); announcements.remove(a); notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  String _announcementStatusForDb(String status) {
    final value = status.trim().toLowerCase();
    const allowed = {'draft', 'scheduled', 'published'};
    if (!allowed.contains(value)) {
      throw ArgumentError('Announcement status must be Draft, Scheduled, or Published.');
    }
    return value;
  }

  String _announcementStatusForUi(String status) {
    final value = status.trim().toLowerCase();
    if (value.isEmpty) return 'Draft';
    return value[0].toUpperCase() + value.substring(1);
  }

  Future<String?> createAnnouncement(Announcement a) async {
    try {
      final dbStatus = _announcementStatusForDb(a.status);
      final rows = await _turso.query('''
        INSERT INTO announcements(announcement_id,title,body,audience,publish_date,status)
        SELECT COALESCE(MAX(announcement_id),0)+1,?,?,?,?,?
        FROM announcements
        RETURNING announcement_id
      ''', [a.title, a.body, a.audience, isoDate(a.date), dbStatus]);
      final saved = Announcement(a.title, a.body, a.audience, a.date,
        _announcementStatusForUi(dbStatus), dbId: '${rows.first['announcement_id']}');
      announcements.insert(0, saved);
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  Future<String?> broadcastAnnouncement(String title, String body) async {
    if (!TursoConfig.configured) return 'Turso is not configured.';
    final cleanTitle = title.trim();
    final cleanBody = body.trim();
    if (cleanTitle.isEmpty || cleanBody.isEmpty) return 'Enter an announcement title and message.';
    try {
      final created = await _turso.query('''
        INSERT INTO announcements (announcement_id, title, body, audience, publish_date, status)
        SELECT COALESCE(MAX(announcement_id), 0) + 1, ?, ?, 'all', date('now', '+2 hours'), 'published'
        FROM announcements
        RETURNING announcement_id
      ''', [cleanTitle, cleanBody]);
      final announcementId = created.isEmpty ? null : created.first['announcement_id'];
      await _turso.query('''
        INSERT INTO notifications (user_id, category, message, is_read)
        SELECT user_id, 'announcement', ?, 0
        FROM users
        WHERE COALESCE(is_active, 1) = 1
          AND lower(trim(COALESCE(role, 'employee'))) = 'employee'
      ''', ['Company announcement: $cleanTitle — $cleanBody']);
      announcements.insert(0, Announcement(cleanTitle, cleanBody, 'all', today, 'Published', dbId: announcementId?.toString()));
      await _refreshNotifications();
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  Future<String?> updateAnnouncementStatus(Announcement a, String status) async {
    try {
      final dbStatus = _announcementStatusForDb(status);
      await _turso.query(
        'UPDATE announcements SET status=? WHERE announcement_id=?',
        [dbStatus, int.parse(a.dbId!)],
      );
      a.status = _announcementStatusForUi(dbStatus);
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  Future<String?> addCandidate(Candidate c) async {
    try { final rows=await _turso.query('INSERT INTO candidates(candidate_id,name,position,applied,stage) SELECT COALESCE(MAX(candidate_id),0)+1,?,?,?,? FROM candidates RETURNING candidate_id',[c.name,c.position,c.applied,c.stage]); candidates.insert(0,Candidate(c.name,c.position,c.applied,c.stage,dbId:'${rows.first['candidate_id']}')); notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> updateCandidateStage(Candidate c,String stage) async {
    try {
      await _turso.query(
        'UPDATE candidates SET stage=?, rejected_at=CASE WHEN ?=\'Rejected\' THEN CURRENT_TIMESTAMP ELSE NULL END WHERE candidate_id=?',
        [stage, stage, int.parse(c.dbId!)],
      );
      if (stage == 'Accepted') {
        candidates.removeWhere((candidate) => candidate.dbId == c.dbId);
      } else {
        c.stage = stage;
      }
      notifyListeners();
      return null;
    } catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> updateVacancy(Vacancy old,Vacancy v) async {
    try { await _turso.query('UPDATE vacancies SET title=?,department=?,openings=?,status=? WHERE vacancy_id=?',[v.title,v.department,v.openings,v.status,int.parse(old.dbId!)]); old..title=v.title..department=v.department..openings=v.openings..status=v.status; notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> addVacancy(Vacancy v) async {
    try { final rows=await _turso.query('INSERT INTO vacancies(vacancy_id,title,department,openings,status) SELECT COALESCE(MAX(vacancy_id),0)+1,?,?,?,? FROM vacancies RETURNING vacancy_id',[v.title,v.department,v.openings,v.status]); vacancies.insert(0,Vacancy(v.title,v.department,v.openings,v.status,'${rows.first['vacancy_id']}')); notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  // -------------------------------------------------------- Roles & Permissions

  List<List<bool>> permissionsFor(String role) => _permissions.putIfAbsent(
        role,
        () => _roleService.defaultPermissionsForRole(role),
      );

  void resetPermissions(String role) => update(() => _permissions.remove(role));
}

String _documentMime(String name) {
  final ext = name.toLowerCase().split('.').last;
  return switch (ext) { 'pdf' => 'application/pdf', 'png' => 'image/png', 'jpg' || 'jpeg' => 'image/jpeg', 'gif' => 'image/gif', 'txt' => 'text/plain', _ => 'application/octet-stream' };
}
