import 'dart:typed_data';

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
  final Map<String, dynamic> dashboardSummary = {};
  final EmsDb _turso = EmsDb.instance;
  final List<AppRole> roles = [];
  final List<Map<String, dynamic>> earlyDepartureRequests = [];

  final Map<int, Map<String, List<int>>> _balancesByYear = {};
  final Map<String, List<List<bool>>> _permissions = {};
  final Set<String> holidayKeys = {};
  final Set<String> _loadedMonths = {};

  AttendanceSettings attendanceSettings = const AttendanceSettings();
  String? attendanceError;
  String? leaveError;

  List<String> get departmentNames => [for (final d in departments) d.name];
  int get unread => notifications.where((n) => !n.read).length;
  int get pendingLeaves => leaves.where((l) => l.status == 'Pending').length;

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
        final score = (r['overall_score'] as num?)?.toDouble() ?? 0;
        final rating = score < 50 ? 1.0 : score < 65 ? 2.0 : score < 80 ? 3.0 : score < 90 ? 4.0 : 5.0;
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
    if (!TursoConfig.configured) return 'Configure Turso using TURSO_DATABASE_URL and TURSO_AUTH_TOKEN.';
    if (performance.trim().isEmpty) return 'Enter the performance description.';
    if (performanceScore < 0 || performanceScore > 100) return 'Performance must be between 0 and 100.';
    try {
      if (employee.dbId == null) return 'Employee does not have a Turso user_id.';
      final userId = int.parse(employee.dbId!);
      final inserted = await _turso.query('''
        INSERT INTO performance_evaluations
          (evaluation_id,user_id, period_type, period_label, overall_score, status, summary, evaluated_at)
        SELECT COALESCE(MAX(evaluation_id),0)+1, ?, ?, ?, ?, 'completed', ?, CURRENT_TIMESTAMP FROM performance_evaluations
        RETURNING evaluation_id
      ''', [userId, cycle.toLowerCase(), DateTime.now().toIso8601String().substring(0, 7), performanceScore, performance.trim()]);
      if (inserted.isEmpty) throw Exception('The evaluation was not created.');
      final evaluationId = (inserted.first['evaluation_id'] as num).toInt();
      final rating = performanceScore < 50 ? 1 : performanceScore < 65 ? 2 : performanceScore < 80 ? 3 : performanceScore < 90 ? 4 : 5;
      await _turso.query('INSERT INTO performance_ratings (rating_id,evaluation_id, criterion, score) SELECT COALESCE(MAX(rating_id),0)+1,?,?,? FROM performance_ratings', [evaluationId, 'Overall rating ($rating/5)', rating]);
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
      notifyListeners();
      return null;
    } catch (e) {
      return ErrorMapper.toUserMessage(e);
    }
  }

  // ------------------------------------------------------------------ Loading

  Future<void> load() async {
    if (!TursoConfig.configured) {
      loadError = 'Turso is not configured. Set TURSO_AUTH_TOKEN before running the app.';
      loading = false; notifyListeners(); return;
    }
    loading = true; loadError = null; notifyListeners();
    try {
      final loadedDepts = await _departmentRepo!.getDepartments(const {});
      final loadedEmps = await _employeeRepo!.getEmployees(loadedDepts);
      final byId = <String, Employee>{for (final e in loadedEmps) e.dbId!: e};
      final resolvedDepts = await _departmentRepo.getDepartments(byId);
      final loadedDocs = await _documentRepo!.getDocuments(byId, DateTime.now());
      employees..clear()..addAll(loadedEmps);
      departments..clear()..addAll(resolvedDepts);
      documents..clear()..addAll(loadedDocs); recount();
      await _loadLeave(byId); // Holidays only; annual leave is intentionally disabled.
      await _loadAttendance();
      await _loadPerformance();
      await _loadDashboardSummary();
      await _loadOtherTursoModules();
    } catch (e) { loadError = ErrorMapper.toUserMessage(e); }
    finally { loading = false; notifyListeners(); }
  }

  Future<void> _loadOtherTursoModules() async {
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
    final nRows = await _turso.query('SELECT notification_id,category,message,is_read,created_at FROM notifications ORDER BY created_at DESC');
    notifications..clear()..addAll(nRows.map((r)=>AppNotification('${r['category']}','${r['message']}','${r['created_at']}',AppPage.notifications.route,(r['is_read'] as num?)?.toInt()==1,'${r['notification_id']}')));
    final aRows = await _turso.query('SELECT announcement_id,title,body,audience,publish_date,status FROM announcements ORDER BY COALESCE(publish_date,created_at) DESC');
    announcements..clear()..addAll(aRows.map((r)=>Announcement('${r['title']}','${r['body']??''}','${r['audience']}',DateTime.tryParse('${r['publish_date']??''}')??DateTime.now(),'${r['status']}',dbId:'${r['announcement_id']}')));
    final vRows = await _turso.query('SELECT vacancy_id,title,department,openings,status FROM vacancies ORDER BY vacancy_id DESC');
    vacancies..clear()..addAll(vRows.map((r)=>Vacancy('${r['title']}','${r['department']??''}',(r['openings'] as num?)?.toInt()??1,'${r['status']}','${r['vacancy_id']}')));
    final cRows = await _turso.query('SELECT candidate_id,name,position,applied,stage FROM candidates ORDER BY candidate_id DESC');
    candidates..clear()..addAll(cRows.map((r)=>Candidate('${r['name']}','${r['position']??''}','${r['applied']??''}','${r['stage']}',dbId:'${r['candidate_id']}')));
    final roleRows = await _turso.query("SELECT r.name,r.description,(SELECT COUNT(*) FROM users u WHERE lower(u.role)=lower(r.name)) AS user_count FROM roles r ORDER BY r.name");
    roles..clear()..addAll(roleRows.map((r)=>AppRole('${r['name']}','${r['description']??''}',(r['user_count'] as num?)?.toInt()??0)));
    // Early-departure requests are deliberately queried separately from annual leave.
    final earlyRows = await _turso.query('SELECT id,employee_id,request_date,departure_time,reason,status,approved_by,decided_at,created_at FROM early_departure_requests ORDER BY created_at DESC');
    earlyDepartureRequests..clear()..addAll(earlyRows);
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
      if (settings != null) attendanceSettings = settings;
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
    if (_hasBackend) {
      try {
        await _attendanceRepo!.saveSettings(s);
      } catch (err) {
        return ErrorMapper.toUserMessage(err);
      }
    }
    attendanceSettings = s;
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
    } catch (err) {
      notifyListeners();
      return 'Holiday added, but leave balances could not be updated: ${ErrorMapper.toUserMessage(err)}';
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
  }) async {
    if (existing == null) {
      draft.photoBytes = photoBytes ?? draft.photoBytes;
      update(() {
        employees.insert(0, draft);
        recount();
      });
      if (!_hasBackend) return null;
      try {
        draft.dbId = await _employeeRepo!.createEmployee(
          draft,
          _departmentIdFor(draft.department),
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

  // -------------------------------------------------- Turso-backed modules

  Future<String?> submitEarlyDeparture(Employee employee, String time, String reason) async {
    if (!TursoConfig.configured || employee.dbId == null) return 'Turso connection or employee ID is missing.';
    try {
      final rows = await _turso.query('''INSERT INTO early_departure_requests
        (employee_id,request_date,departure_time,reason,status)
        VALUES(?,date('now','+2 hours'),?,?,'Pending') RETURNING id,employee_id,request_date,departure_time,reason,status,created_at''',
        [employee.dbId, time, reason]);
      if (rows.isNotEmpty) earlyDepartureRequests.insert(0, rows.first);
      notifyListeners(); return null;
    } catch (e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> reviewEarlyDeparture(String id, String status) async {
    try {
      await _turso.query("UPDATE early_departure_requests SET status=?,decided_at=datetime('now') WHERE id=?", [status,id]);
      final row=earlyDepartureRequests.where((r)=>'${r['id']}'==id).firstOrNull;
      if(row!=null) { row['status']=status; row['decided_at']=DateTime.now().toIso8601String(); }
      notifyListeners(); return null;
    } catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> savePayroll(Employee e, {double? basic, double? bonus, double? deductions}) async {
    if (!TursoConfig.configured || e.dbId == null) return 'Turso connection or employee ID is missing.';
    final period=DateTime.now().toIso8601String().substring(0,7);
    try {
      final rows=await _turso.query('SELECT salary_id FROM monthly_salaries WHERE user_id=? AND period=? LIMIT 1',[int.parse(e.dbId!),period]);
      final values=[basic??e.basic,bonus??e.bonus,deductions??e.deductions,e.overtime,e.payStatus];
      if(rows.isEmpty) { await _turso.query('INSERT INTO monthly_salaries(salary_id,user_id,period,basic,bonus,deductions,overtime,pay_status) SELECT COALESCE(MAX(salary_id),0)+1,?,?,?,?,?,?,? FROM monthly_salaries',[int.parse(e.dbId!),period,...values]); }
      else { await _turso.query('UPDATE monthly_salaries SET basic=?,bonus=?,deductions=?,overtime=?,pay_status=? WHERE salary_id=?',[...values,rows.first['salary_id']]); }
      if(basic!=null) e.basic=basic; if(bonus!=null) e.bonus=bonus; if(deductions!=null) e.deductions=deductions;
      notifyListeners(); return null;
    } catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> addPayrollAdjustment(Employee e, {required bool isBonus, required double amount, required String reason}) async {
    if (!TursoConfig.configured || e.dbId == null) return 'Turso connection or employee ID is missing.';
    final period=DateTime.now().toIso8601String().substring(0,7);
    try {
      final salaries=await _turso.query('SELECT salary_id,basic,bonus,deductions,overtime,pay_status FROM monthly_salaries WHERE user_id=? AND period=? LIMIT 1',[int.parse(e.dbId!),period]);
      int salaryId;
      if(salaries.isEmpty) {
        final created=await _turso.query("INSERT INTO monthly_salaries(salary_id,user_id,period,basic,bonus,deductions,overtime,pay_status) SELECT COALESCE(MAX(salary_id),0)+1,?,?,?,?,?,?,'Pending' FROM monthly_salaries RETURNING salary_id",[int.parse(e.dbId!),period,e.basic,e.bonus,e.deductions,e.overtime]);
        salaryId=(created.first['salary_id'] as num).toInt();
      } else { salaryId=(salaries.first['salary_id'] as num).toInt(); }
      if(isBonus) {
        await _turso.query('INSERT INTO bonuses(bonus_id,user_id,salary_id,bonus_type,amount,reason) SELECT COALESCE(MAX(bonus_id),0)+1,?,?,?,?,? FROM bonuses',[int.parse(e.dbId!),salaryId,'Manual',amount,reason]);
        e.bonus+=amount;
        await _turso.query('UPDATE monthly_salaries SET bonus=? WHERE salary_id=?',[e.bonus,salaryId]);
      } else {
        await _turso.query("INSERT INTO deductions(deduction_id,user_id,salary_id,deduction_type,amount,reason,status) SELECT COALESCE(MAX(deduction_id),0)+1,?,?,'Manual',?,?,'approved' FROM deductions",[int.parse(e.dbId!),salaryId,amount,reason]);
        e.deductions+=amount;
        await _turso.query('UPDATE monthly_salaries SET deductions=? WHERE salary_id=?',[e.deductions,salaryId]);
      }
      notifyListeners(); return null;
    } catch(e) { return ErrorMapper.toUserMessage(e); }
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
    try { await _turso.query('UPDATE notifications SET is_read=1'); for(final n in notifications) { n.read=true; } notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> deleteAnnouncement(Announcement a) async {
    try { await _turso.query('DELETE FROM announcements WHERE announcement_id=?',[int.parse(a.dbId!)]); announcements.remove(a); notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> createAnnouncement(Announcement a) async {
    try { final rows=await _turso.query('INSERT INTO announcements(announcement_id,title,body,audience,publish_date,status) SELECT COALESCE(MAX(announcement_id),0)+1,?,?,?,?,? FROM announcements RETURNING announcement_id',[a.title,a.body,a.audience,isoDate(a.date),a.status]); final saved=Announcement(a.title,a.body,a.audience,a.date,a.status,dbId:'${rows.first['announcement_id']}'); announcements.insert(0,saved); notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> updateAnnouncementStatus(Announcement a,String status) async {
    try { await _turso.query('UPDATE announcements SET status=? WHERE announcement_id=?',[status,int.parse(a.dbId!)]); a.status=status; notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> addCandidate(Candidate c) async {
    try { final rows=await _turso.query('INSERT INTO candidates(candidate_id,name,position,applied,stage) SELECT COALESCE(MAX(candidate_id),0)+1,?,?,?,? FROM candidates RETURNING candidate_id',[c.name,c.position,c.applied,c.stage]); candidates.insert(0,Candidate(c.name,c.position,c.applied,c.stage,dbId:'${rows.first['candidate_id']}')); notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
  }

  Future<String?> updateCandidateStage(Candidate c,String stage) async {
    try { await _turso.query('UPDATE candidates SET stage=? WHERE candidate_id=?',[stage,int.parse(c.dbId!)]); c.stage=stage; notifyListeners(); return null; }
    catch(e) { return ErrorMapper.toUserMessage(e); }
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
