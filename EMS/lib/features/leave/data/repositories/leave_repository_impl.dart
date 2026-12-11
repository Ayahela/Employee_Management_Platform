import 'package:ems/core/network/ems_db.dart';
import 'package:ems/core/session.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/features/leave/domain/entities/leave_entities.dart';
import 'package:ems/features/leave/domain/repositories/leave_repository.dart';

class LeaveRepositoryImpl implements LeaveRepository {
  LeaveRepositoryImpl(this._db);
  final EmsDb _db;

  static bool _schemaChecked = false;

  Future<void> _ensureLeaveSchema() async {
    if (_schemaChecked) return;
    final info = await _db.query('PRAGMA table_info(leave_requests)');
    final cols = {for (final r in info) '${r['name']}'};
    if (!cols.contains('from_date')) {
      await _db.query('ALTER TABLE leave_requests ADD COLUMN from_date TEXT');
    }
    if (!cols.contains('to_date')) {
      await _db.query('ALTER TABLE leave_requests ADD COLUMN to_date TEXT');
    }
    if (!cols.contains('days')) {
      await _db.query('ALTER TABLE leave_requests ADD COLUMN days INTEGER DEFAULT 1');
    }
    await _db.query('DROP TRIGGER IF EXISTS trg_ems_leave_request_updated');
    await _db.query('''CREATE TRIGGER trg_ems_leave_request_updated
      AFTER UPDATE OF status ON leave_requests
      WHEN OLD.status IS NOT NEW.status AND NEW.status IN ('Approved', 'Rejected')
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        VALUES (
          NEW.user_id,
          'leave',
          'Your ' || NEW.leave_type || ' leave request (' || COALESCE(NEW.from_date, NEW.requested_at) || ') was ' || NEW.status || '.',
          0
        );
      END''');
    // Fix broken foreign key / trigger referencing non-existent `employees` table on early_departure_requests.
    final edMeta = await _db.query(
      "SELECT type, name, sql FROM sqlite_master WHERE tbl_name = 'early_departure_requests'",
    );
    var rebuildEd = false;
    for (final row in edMeta) {
      final t = '${row['type'] ?? ''}';
      final name = '${row['name'] ?? ''}';
      final ddl = '${row['sql'] ?? ''}'.toLowerCase();
      if (t == 'trigger' && ddl.contains('employees')) {
        await _db.query('DROP TRIGGER IF EXISTS "$name"');
      } else if (t == 'table' && ddl.contains('employees')) {
        rebuildEd = true;
      }
    }
    if (rebuildEd) {
      await _db.query('''CREATE TABLE IF NOT EXISTS early_departure_requests_new (
        id INTEGER PRIMARY KEY,
        employee_id TEXT NOT NULL,
        request_date TEXT NOT NULL,
        departure_time TEXT NOT NULL,
        reason TEXT,
        status TEXT NOT NULL DEFAULT 'Pending',
        approved_by TEXT,
        decided_at TEXT,
        created_at TEXT DEFAULT (datetime('now'))
      )''');
      await _db.query('''INSERT INTO early_departure_requests_new
        (id, employee_id, request_date, departure_time, reason, status, approved_by, decided_at, created_at)
        SELECT id, employee_id, request_date, departure_time, reason, status, approved_by, decided_at, created_at
        FROM early_departure_requests''');
      await _db.query('DROP TABLE early_departure_requests');
      await _db.query('ALTER TABLE early_departure_requests_new RENAME TO early_departure_requests');
    }
    await _db.query('DROP TRIGGER IF EXISTS trg_ems_early_departure_added');
    await _db.query('''CREATE TRIGGER trg_ems_early_departure_added
      AFTER INSERT ON early_departure_requests
      WHEN trim(NEW.employee_id) <> ''
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        SELECT u.user_id, 'leave',
               'Your early-departure request for ' || NEW.request_date || ' was submitted.', 0
        FROM users u
        WHERE CAST(u.user_id AS TEXT) = trim(NEW.employee_id)
           OR COALESCE(u.employee_code, '') = trim(NEW.employee_id);
      END''');
    await _db.query('DROP TRIGGER IF EXISTS trg_ems_early_departure_updated');
    await _db.query('''CREATE TRIGGER trg_ems_early_departure_updated
      AFTER UPDATE ON early_departure_requests
      WHEN OLD.status IS NOT NEW.status AND trim(NEW.employee_id) <> ''
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        SELECT u.user_id, 'leave',
               'Your early-departure request status is now ' || NEW.status || '.', 0
        FROM users u
        WHERE CAST(u.user_id AS TEXT) = trim(NEW.employee_id)
           OR COALESCE(u.employee_code, '') = trim(NEW.employee_id);
      END''');
    _schemaChecked = true;
  }

  static const _types = ['Annual', 'Sick', 'Emergency', 'Unpaid'];

  @override
  List<String> get leaveTypes => _types;

  @override
  Future<List<LeaveBalance>> balances() async {
    final rows = await _db.query(
      '''SELECT leave_type, total_days, used_days FROM leave_balances
         WHERE user_id = ? AND year = ? ORDER BY leave_type''',
      [Session.userId, DateTime.now().year],
    );
    return [
      for (final row in rows)
        LeaveBalance(
          '${row['leave_type']}',
          (row['total_days'] as num?)?.toDouble() ?? 0,
          (row['used_days'] as num?)?.toDouble() ?? 0,
        ),
    ];
  }

  @override
  Future<List<LeaveRequestItem>> leaveRequests() async {
    await _ensureLeaveSchema();
    final rows = await _db.query(
      '''SELECT request_id, leave_type, from_date, to_date, days, requested_at, reason, status
         FROM leave_requests
         WHERE user_id = ?
         ORDER BY requested_at DESC, request_id DESC
         LIMIT 30''',
      [Session.userId],
    );
    return [
      for (final r in rows)
        LeaveRequestItem(
          id: (r['request_id'] as num?)?.toInt() ?? 0,
          type: '${r['leave_type'] ?? 'Annual'}',
          fromDate: '${r['from_date'] ?? r['requested_at'] ?? ''}',
          toDate: '${r['to_date'] ?? r['requested_at'] ?? ''}',
          days: (r['days'] as num?)?.toInt() ?? 1,
          requestedAt: '${r['requested_at'] ?? ''}',
          reason: '${r['reason'] ?? ''}',
          status: '${r['status'] ?? 'Pending'}',
        ),
    ];
  }

  @override
  Future<void> requestLeave({
    required String type,
    required String fromDate,
    required String toDate,
    required int days,
    required String reason,
  }) async {
    await _ensureLeaveSchema();
    await _db.query(
      '''INSERT INTO leave_requests
         (request_id, user_id, leave_type, from_date, to_date, days, requested_at, reason, status)
         SELECT COALESCE(MAX(request_id), 0) + 1, ?, ?, ?, ?, ?, ?, ?, 'Pending'
         FROM leave_requests''',
      [
        Session.userId,
        type,
        fromDate,
        toDate,
        days,
        isoDate(DateTime.now()),
        reason.trim(),
      ],
    );
  }

  @override
  Future<void> cancelLeaveRequest(int id) async {
    await _db.query(
      '''DELETE FROM leave_requests
         WHERE request_id = ? AND user_id = ? AND lower(status) = 'pending' ''',
      [id, Session.userId],
    );
  }

  @override
  Future<List<EarlyDepartureRequest>> earlyDepartures() async {
    await _ensureLeaveSchema();
    final rows = await _db.query(
      '''SELECT id, request_date, departure_time, reason, status, decided_at
         FROM early_departure_requests
         WHERE employee_id IN (
           CAST(? AS TEXT),
           COALESCE((SELECT employee_code FROM users WHERE user_id = ?), '')
         )
         ORDER BY request_date DESC, id DESC
         LIMIT 30''',
      [Session.userId, Session.userId],
    );
    return [
      for (final r in rows)
        EarlyDepartureRequest(
          id: (r['id'] as num?)?.toInt() ?? 0,
          requestDate: '${r['request_date'] ?? ''}',
          departureTime: '${r['departure_time'] ?? ''}',
          reason: '${r['reason'] ?? ''}',
          status: '${r['status'] ?? 'Pending'}',
          decidedAt: r['decided_at']?.toString(),
        ),
    ];
  }

  @override
  Future<void> requestEarlyDeparture({
    required String requestDate,
    required String departureTime,
    required String reason,
  }) async {
    await _ensureLeaveSchema();
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw ArgumentError('Please enter a reason for early departure.');
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final reqDay = DateTime.tryParse(requestDate);
    if (reqDay == null || reqDay.isBefore(today)) {
      throw ArgumentError('Early-departure date cannot be in the past.');
    }
    if (reqDay.year == today.year && reqDay.month == today.month && reqDay.day == today.day) {
      final parts = departureTime.split(':');
      final h = parts.length >= 2 ? int.tryParse(parts[0]) : null;
      final m = parts.length >= 2 ? int.tryParse(parts[1]) : null;
      if (h == null || m == null || (h * 60 + m) <= (now.hour * 60 + now.minute)) {
        throw ArgumentError('Departure time must be later than the current time.');
      }
    }
    await _db.query(
      '''INSERT INTO early_departure_requests
         (id, employee_id, request_date, departure_time, reason, status)
         SELECT COALESCE(MAX(id), 0) + 1, ?, ?, ?, ?, 'Pending'
         FROM early_departure_requests''',
      ['${Session.userId}', requestDate, departureTime, trimmedReason],
    );
  }

  @override
  Future<void> cancelEarlyDeparture(int id) async {
    await _db.query(
      '''DELETE FROM early_departure_requests
         WHERE id = ?
           AND lower(status) = 'pending'
           AND employee_id IN (
             CAST(? AS TEXT),
             COALESCE((SELECT employee_code FROM users WHERE user_id = ?), '')
           )''',
      [id, Session.userId, Session.userId],
    );
  }
}
