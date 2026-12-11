import 'dart:typed_data';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../core/db/ems_db.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/geo_utils.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/document_record.dart';
import '../../domain/entities/employee.dart';
import '../../domain/entities/leave_request.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../../domain/repositories/department_repository.dart';
import '../../domain/repositories/document_repository.dart';
import '../../domain/repositories/employee_repository.dart';
import '../../domain/repositories/leave_repository.dart';

/// Repositories for the existing Turso SQLite schema. No sample or Supabase fallback.
class TursoEmployeeRepository implements EmployeeRepository {
  TursoEmployeeRepository(this.db);
  final EmsDb db;

  @override
  Future<List<Employee>> getEmployees(List<Department> departments) async {
    final rows = await db.query('''SELECT user_id, employee_code, full_name, email, phone, role, job_title,
      base_salary, hire_date, is_active, photo_path, department_id FROM users ORDER BY full_name''');
    final byId = {for (final d in departments) d.dbId: d.name};
    return rows.map((r) {
      final id = '${r['user_id']}';
      final depId = r['department_id']?.toString();
      return Employee(id: '${r['employee_code'] ?? id}', dbId: id, name: '${r['full_name']}',
        department: byId[depId] ?? '', departmentId: depId,
        position: '${r['job_title'] ?? r['role'] ?? 'Employee'}',
        hired: DateTime.tryParse('${r['hire_date'] ?? ''}') ?? DateTime.now(),
        basic: (r['base_salary'] as num?)?.toDouble() ?? 0,
        status: (r['is_active'] as num?)?.toInt() == 1 ? 'Active' : 'Inactive',
        role: '${r['role'] ?? 'employee'}',
        phone: '${r['phone'] ?? ''}', email: '${r['email'] ?? ''}',
        photoPath: r['photo_path']?.toString(), photoUrl: r['photo_path']?.toString());
    }).toList();
  }

  @override
  Future<String> createEmployee(Employee e, String? departmentId, String password) async {
    final employeeCode = e.id.trim();
    if (employeeCode.isEmpty) {
      throw StateError('Employee ID is required.');
    }
    // Check the actual database as well as the form's in-memory list. This
    // avoids UNIQUE(employee_code) failures when records have sparse IDs.
    final duplicates = await db.query('''
      SELECT user_id FROM users
      WHERE lower(trim(COALESCE(employee_code, ''))) = lower(trim(?))
      LIMIT 1
    ''', [employeeCode]);
    if (duplicates.isNotEmpty) {
      throw StateError('Employee ID "$employeeCode" already exists. Choose another ID.');
    }

    final passwordHash = sha256.convert(utf8.encode(password)).toString();
    late final List<Map<String, dynamic>> rows;
    try {
      rows = await db.query('''INSERT INTO users
        (user_id,employee_code,full_name,email,password_hash,phone,role,job_title,base_salary,hire_date,is_active,department_id)
        SELECT COALESCE(MAX(user_id),0)+1,?,?,?,?,?,?,?,?,?,?,? FROM users RETURNING user_id''',
        [employeeCode, e.name, e.email, passwordHash, e.phone, 'employee', e.position,
         e.basic, isoDate(e.hired), e.status == 'Active' ? 1 : 0,
         departmentId == null ? null : int.tryParse(departmentId)]);
    } catch (error) {
      if (error.toString().toLowerCase().contains('unique constraint failed: users.employee_code')) {
        throw StateError('Employee ID "$employeeCode" was just used by another record. Reopen Add Employee to get a fresh ID.');
      }
      rethrow;
    }
    if (rows.isEmpty) throw StateError('Turso did not return the new user_id.');
    return '${rows.first['user_id']}';
  }

  @override
  Future<void> updateEmployee(Employee e, String? departmentId) async {
    final employeeCode = e.id.trim();
    final duplicates = await db.query('''
      SELECT user_id FROM users
      WHERE lower(trim(COALESCE(employee_code, ''))) = lower(trim(?))
        AND user_id <> ?
      LIMIT 1
    ''', [employeeCode, int.parse(e.dbId!)]);
    if (duplicates.isNotEmpty) {
      throw StateError('Employee ID "$employeeCode" already exists. Choose another ID.');
    }
    await db.query('''UPDATE users SET employee_code=?,full_name=?,email=?,phone=?,job_title=?,base_salary=?,
      hire_date=?,is_active=?,department_id=? WHERE user_id=?''',
      [employeeCode,e.name,e.email,e.phone,e.position,e.basic,isoDate(e.hired),e.status == 'Active' ? 1 : 0,
       departmentId == null ? null : int.tryParse(departmentId),int.parse(e.dbId!)]);
  }
  @override
  Future<void> updatePhotoPath(String id, String path) async => db.query('UPDATE users SET photo_path=? WHERE user_id=?',[path,int.parse(id)]).then((_) {});
  @override
  Future<void> deleteEmployee(String id) async => db.query('UPDATE users SET is_active=0 WHERE user_id=?',[int.parse(id)]).then((_) {});
  @override
  Future<String> uploadPhoto(String id, String name, Uint8List bytes) async { final mime=_mime(name); return 'data:$mime;base64,${base64Encode(bytes)}'; }
  @override
  Future<String?> getSignedUrl(String path) async => path.startsWith('data:') ? path : null;
}

class TursoDepartmentRepository implements DepartmentRepository {
  TursoDepartmentRepository(this.db); final EmsDb db;
  @override Future<List<Department>> getDepartments(Map<String, Employee> employees) async {
    final rows=await db.query('SELECT department_id,name,description,manager_id FROM departments ORDER BY name');
    return rows.map((r) { final mid=r['manager_id']?.toString(); final manager=employees[mid]?.name ?? '';
      return Department('${r['name']}',manager,0,'${r['description'] ?? ''}',[],dbId:'${r['department_id']}',managerId:mid); }).toList();
  }
  @override Future<String> createDepartment({required String name,required String description,String? managerId}) async {
    final r=await db.query('INSERT INTO departments(department_id,name,description,manager_id) SELECT COALESCE(MAX(department_id),0)+1,?,?,? FROM departments RETURNING department_id',[name,description,managerId==null?null:int.tryParse(managerId)]);
    return '${r.first['department_id']}';
  }
  @override Future<void> updateDepartment(String id,{required String name,required String description,String? managerId}) async { await db.query('UPDATE departments SET name=?,description=?,manager_id=? WHERE department_id=?',[name,description,managerId==null?null:int.tryParse(managerId),int.parse(id)]); }
  @override Future<void> clearManager(String id) async { await db.query('UPDATE departments SET manager_id=NULL WHERE department_id=?',[int.parse(id)]); }
  @override Future<void> setManager(String id,String managerId) async { await db.query('UPDATE departments SET manager_id=? WHERE department_id=?',[int.parse(managerId),int.parse(id)]); }
  @override Future<void> deleteDepartment(String id) async { await db.query('DELETE FROM departments WHERE department_id=?',[int.parse(id)]); }
}

class TursoAttendanceRepository implements AttendanceRepository {
  TursoAttendanceRepository(this.db); final EmsDb db;
  @override Future<AttendanceSettings?> getSettings() async {
    final r=await db.query("SELECT key,value FROM settings WHERE key LIKE 'attendance.%'");
    if(r.isEmpty) return null; final m={for(final x in r) '${x['key']}':'${x['value']}'};
    int n(String k,int d)=>int.tryParse(m['attendance.$k']??'')??d;
    return AttendanceSettings(startMinutes:n('start_minutes',540),graceMinutes:n('grace_minutes',15),
      workHours:double.tryParse(m['attendance.work_hours']??'')??8,
      officeName:m['attendance.office_name']??'Head office',officeLat:double.tryParse(m['attendance.office_lat']??''),
      officeLng:double.tryParse(m['attendance.office_lng']??''),radiusM:n('radius_m',200),gpsRequired:m['attendance.gps_required']!='0',
      trackingStart:DateTime.tryParse(m['attendance.tracking_start']??''),
      weekendDays:(m['attendance.weekend_days']??'5,6').split(',').map(int.tryParse).whereType<int>().toSet());
  }
  @override Future<void> saveSettings(AttendanceSettings s) async {
    final values={'start_minutes':'${s.startMinutes}','grace_minutes':'${s.graceMinutes}','work_hours':'${s.workHours}',
      'office_name':s.officeName,'office_lat':'${s.officeLat ?? ''}','office_lng':'${s.officeLng ?? ''}',
      'radius_m':'${s.radiusM}','gps_required':s.gpsRequired?'1':'0','weekend_days':s.weekendDays.join(','),
      'tracking_start':s.trackingStart == null ? '' : isoDate(s.trackingStart!)};
    for(final e in values.entries) {
      final key='attendance.${e.key}';
      final found=await db.query('SELECT key FROM settings WHERE key=? LIMIT 1',[key]);
      if(found.isEmpty) { await db.query('INSERT INTO settings(key,value) VALUES(?,?)',[key,e.value]); }
      else { await db.query('UPDATE settings SET value=? WHERE key=?',[e.value,key]); }
    }
  }
  static DateTime? _parseStamp(Object? raw, Object? workDate) {
    final s = '${raw ?? ''}'.trim();
    if (s.isEmpty || s == 'null') return null;
    final direct = DateTime.tryParse(s);
    if (direct != null) return direct.toLocal();
    final d = '${workDate ?? ''}'.trim();
    if (d.isNotEmpty) {
      return DateTime.tryParse('$d $s');
    }
    return null;
  }

  @override
  Future<List<AttendanceRecord>> getRecords(String from, String to, {required String Function(String?) resolveEmployeeName}) async {
    final cfg = await getSettings();
    final rows = await db.query('''SELECT a.attendance_id,a.user_id,a.work_date,a.check_in,a.check_out,a.status,a.late_minutes,a.latitude,a.longitude,u.full_name
      FROM attendance a JOIN users u ON u.user_id=a.user_id WHERE a.work_date BETWEEN ? AND ? ORDER BY a.work_date DESC,a.check_in DESC''', [from, to]);
    return rows.map((r) {
      final ci = _parseStamp(r['check_in'], r['work_date']);
      final co = _parseStamp(r['check_out'], r['work_date']);
      final lat = (r['latitude'] as num?)?.toDouble();
      final lng = (r['longitude'] as num?)?.toDouble();
      int? dist;
      var verified = false;
      if (lat != null && lng != null && cfg != null && cfg.hasOffice) {
        dist = distanceMeters(lat, lng, cfg.officeLat!, cfg.officeLng!).round();
        verified = dist <= cfg.radiusM;
      }
      final rec = AttendanceRecord(
        '${r['full_name'] ?? resolveEmployeeName('${r['user_id']}')}',
        '-', '-', '-', '-',
        '${r['status']}',
        dbId: '${r['attendance_id']}',
        employeeId: '${r['user_id']}',
        date: DateTime.tryParse('${r['work_date']}'),
        checkInAt: ci,
        checkOutAt: co,
        lateMinutes: (r['late_minutes'] as num?)?.toInt() ?? 0,
        inDistanceM: dist,
        inVerified: verified,
        source: lat != null ? 'Mobile GPS check-in' : 'Web check-in',
      )..recalc();
      return rec;
    }).toList();
  }
  @override Future<String> insertRecord(Map<String,dynamic> p) async {
    final r=await db.query('''INSERT INTO attendance(attendance_id,user_id,work_date,check_in,check_out,status,late_minutes,latitude,longitude)
      SELECT COALESCE(MAX(attendance_id),0)+1,?,?,?,?,?,?,?,? FROM attendance RETURNING attendance_id''',[int.parse('${p['employee_id']}'),p['work_date'],p['check_in'],p['check_out'],p['status']??'Present',p['late_minutes']??0,p['in_lat'],p['in_lng']]);
    return '${r.first['attendance_id']}';
  }
  @override Future<void> updateRecord(String id,Map<String,dynamic> p) async {
    await db.query('UPDATE attendance SET check_in=COALESCE(?,check_in),check_out=COALESCE(?,check_out),status=COALESCE(?,status),late_minutes=COALESCE(?,late_minutes) WHERE attendance_id=?',
      [p['check_in'],p['check_out'],p['status'],p['late_minutes'],int.parse(id)]);
  }
}

class TursoLeaveRepository implements LeaveRepository {
  TursoLeaveRepository(this.db); final EmsDb db;
  static bool _schemaChecked = false;

  Future<void> _ensureLeaveSchema() async {
    if (_schemaChecked) return;
    final info = await db.query('PRAGMA table_info(leave_requests)');
    final cols = {for (final r in info) '${r['name']}'};
    if (!cols.contains('from_date')) {
      await db.query('ALTER TABLE leave_requests ADD COLUMN from_date TEXT');
    }
    if (!cols.contains('to_date')) {
      await db.query('ALTER TABLE leave_requests ADD COLUMN to_date TEXT');
    }
    if (!cols.contains('days')) {
      await db.query('ALTER TABLE leave_requests ADD COLUMN days INTEGER DEFAULT 1');
    }
    await db.query('DROP TRIGGER IF EXISTS trg_hrms_leave_request_to_hr_v1');
    await db.query('''CREATE TRIGGER trg_hrms_leave_request_to_hr_v1
      AFTER INSERT ON leave_requests
      BEGIN
        INSERT INTO notifications (user_id, category, message, is_read)
        SELECT hr.user_id, 'leave',
          COALESCE((SELECT full_name FROM users WHERE user_id = NEW.user_id LIMIT 1), 'An employee') ||
          ' submitted a ' || COALESCE(NEW.leave_type, 'leave') || ' leave request from ' ||
          COALESCE(NEW.from_date, '') || ' to ' || COALESCE(NEW.to_date, '') ||
          CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE '. Reason: ' || NEW.reason END,
          0
        FROM users hr
        WHERE COALESCE(hr.is_active, 1) = 1
          AND lower(trim(COALESCE(hr.role, 'employee'))) <> 'employee';
        INSERT INTO notifications (user_id, category, message, is_read)
        SELECT NULL, 'leave',
          COALESCE((SELECT full_name FROM users WHERE user_id = NEW.user_id LIMIT 1), 'An employee') ||
          ' submitted a leave request from ' || COALESCE(NEW.from_date, '') || ' to ' || COALESCE(NEW.to_date, ''), 0
        WHERE NOT EXISTS (SELECT 1 FROM users hr WHERE COALESCE(hr.is_active, 1) = 1
          AND lower(trim(COALESCE(hr.role, 'employee'))) <> 'employee');
      END''');
    await db.query('DROP TRIGGER IF EXISTS trg_ems_leave_request_updated');
    await db.query('''CREATE TRIGGER trg_ems_leave_request_updated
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
    _schemaChecked = true;
  }
  @override Future<List<Holiday>> getHolidays() async { final r=await db.query('SELECT holiday_id,holiday_date,name FROM holidays ORDER BY holiday_date'); return r.map((x)=>Holiday(DateTime.parse('${x['holiday_date']}'),'${x['name']}',dbId:'${x['holiday_id']}')).toList(); }
  @override Future<String> insertHoliday(DateTime d,String name) async { final r=await db.query('INSERT INTO holidays(holiday_id,holiday_date,name) SELECT COALESCE(MAX(holiday_id),0)+1,?,? FROM holidays RETURNING holiday_id',[isoDate(d),name]); return '${r.first['holiday_id']}'; }
  @override Future<void> deleteHoliday(String id) async { await db.query('DELETE FROM holidays WHERE holiday_id=?',[int.parse(id)]); }

  @override
  Future<List<LeaveRequest>> getLeaveRequests(Map<String, Employee> employees) async {
    await _ensureLeaveSchema();
    // Older databases declared request_id as SERIAL without making it a real
    // SQLite INTEGER PRIMARY KEY. SQLite can therefore return NULL there.
    // Use rowid as the stable internal identifier for every request.
    final rows = await db.query('''SELECT r.rowid AS storage_row_id, r.user_id, r.leave_type,
             r.from_date, r.to_date, r.days, r.requested_at, r.reason,
             r.status, u.full_name
      FROM leave_requests r
      LEFT JOIN users u ON u.user_id = r.user_id
      ORDER BY r.requested_at DESC, r.rowid DESC''');
    return rows.map((r) {
      final empId = '${r['user_id']}';
      final emp = employees[empId];
      final reqDate = DateTime.tryParse('${r['requested_at'] ?? ''}') ?? DateTime.now();
      final from = DateTime.tryParse('${r['from_date'] ?? ''}') ?? reqDate;
      final to = DateTime.tryParse('${r['to_date'] ?? ''}') ?? from;
      final storageId = r['storage_row_id'];
      if (storageId == null) {
        throw StateError('A leave request has no SQLite row identifier.');
      }
      return LeaveRequest(
        emp?.name ?? '${r['full_name'] ?? 'Employee $empId'}',
        emp?.department ?? '',
        '${r['leave_type'] ?? 'Annual'}',
        from,
        to,
        reqDate,
        '${r['reason'] ?? ''}',
        '${r['status'] ?? 'Pending'}',
        storageId.toString(),
        empId,
        (r['days'] as num?)?.toInt(),
      );
    }).toList();
  }

  @override
  Future<String> insertLeaveRequest({
    required String employeeDbId,
    required String type,
    required DateTime from,
    required DateTime to,
    required int days,
    required String reason,
    required DateTime requestedOn,
  }) async {
    await _ensureLeaveSchema();
    final employeeId = int.tryParse(employeeDbId);
    if (employeeId == null) {
      throw StateError('The employee has no valid Turso user_id.');
    }
    // Do not rely on the nullable SERIAL request_id column. SQLite assigns
    // rowid automatically, and it is the identifier used by the UI/repository.
    final rows = await db.query('''INSERT INTO leave_requests
      (user_id, leave_type, from_date, to_date, days, requested_at, reason, status)
      VALUES (?, ?, ?, ?, ?, ?, ?, 'Pending')
      RETURNING rowid AS storage_row_id''',
      [employeeId, type, isoDate(from), isoDate(to), days, isoDate(requestedOn), reason]);
    if (rows.isEmpty || rows.first['storage_row_id'] == null) {
      throw StateError('Turso did not return the new leave request identifier.');
    }
    return '${rows.first['storage_row_id']}';
  }

  @override
  Future<void> updateLeaveStatus(String id, String status) async {
    // The id passed from the UI is SQLite rowid, not request_id (which can be NULL).
    final rowId = int.tryParse(id);
    if (rowId == null) {
      throw StateError('Invalid leave request reference. Refresh the page and try again.');
    }
    final currentRows = await db.query(
      'SELECT status FROM leave_requests WHERE rowid = ? LIMIT 1',
      [rowId],
    );
    if (currentRows.isEmpty) {
      throw StateError('Leave request not found. Refresh the page and try again.');
    }
    if ('${currentRows.first['status']}' != 'Pending') {
      throw StateError('This leave request is no longer pending. Refresh the page.');
    }

    if (status == 'Approved') {
      final rows = await db.query(
        'SELECT user_id, leave_type, from_date, to_date, days, status FROM leave_requests WHERE rowid = ? LIMIT 1',
        [rowId],
      );
      if (rows.isNotEmpty && '${rows.first['status']}' != 'Approved') {
        final uidValue = rows.first['user_id'];
        final uid = uidValue is num ? uidValue.toInt() : int.tryParse('$uidValue');
        if (uid == null) throw StateError('The leave request has no valid employee user_id.');
        final type = '${rows.first['leave_type'] ?? 'Annual'}';
        final days = (rows.first['days'] as num?)?.toDouble() ?? 1;
        final fromDt = DateTime.tryParse('${rows.first['from_date'] ?? ''}');
        final toDt = DateTime.tryParse('${rows.first['to_date'] ?? ''}') ?? fromDt;
        final year = fromDt?.year ?? DateTime.now().year;
        await db.query(
          'UPDATE leave_balances SET used_days = used_days + ? WHERE user_id = ? AND year = ? AND lower(leave_type) = lower(?)',
          [days, uid, year, type],
        );
        if (fromDt != null && toDt != null) {
          final hRows = await db.query('SELECT holiday_date FROM holidays');
          final holidaySet = {for (final h in hRows) '${h['holiday_date']}'};
          final wRows = await db.query("SELECT value FROM settings WHERE key = 'attendance.weekend_days' LIMIT 1");
          final configuredWeekendDays = wRows.isEmpty
              ? const <int>{DateTime.friday, DateTime.saturday}
              : '${wRows.first['value']}'.split(',').map((s) => int.tryParse(s.trim())).whereType<int>().toSet();
          final weekendDays = configuredWeekendDays;
          for (var d = DateTime(fromDt.year, fromDt.month, fromDt.day);
              !d.isAfter(DateTime(toDt.year, toDt.month, toDt.day));
              d = DateTime(d.year, d.month, d.day + 1)) {
            final key = isoDate(d);
            if (weekendDays.contains(d.weekday) || holidaySet.contains(key)) continue;
            final existing = await db.query(
              'SELECT attendance_id FROM attendance WHERE user_id = ? AND work_date = ? LIMIT 1',
              [uid, key],
            );
            if (existing.isEmpty) {
              await db.query(
                "INSERT INTO attendance (attendance_id, user_id, work_date, status, late_minutes) SELECT COALESCE(MAX(attendance_id), 0) + 1, ?, ?, 'On leave', 0 FROM attendance",
                [uid, key],
              );
            }
          }
        }
      }
    }
    await db.query('UPDATE leave_requests SET status = ? WHERE rowid = ?', [status, rowId]);
  }

  @override
  Future<void> deleteLeaveRequest(String id) async {
    final rowId = int.tryParse(id);
    if (rowId == null) throw StateError('Invalid leave request reference.');
    await db.query('DELETE FROM leave_requests WHERE rowid = ?', [rowId]);
  }

  @override
  Future<void> updateLeaveDays(String id, int days) async {
    final rowId = int.tryParse(id);
    if (rowId == null) throw StateError('Invalid leave request reference.');
    await db.query('UPDATE leave_requests SET days = ? WHERE rowid = ?', [days, rowId]);
  }

  @override
  Future<Map<String, List<int>>> getLeaveBalances(int year, Map<String, Employee> employees) async {
    final rows = await db.query('SELECT user_id, leave_type, total_days, used_days FROM leave_balances WHERE year = ?', [year]);
    final out = <String, List<int>>{};
    for (final r in rows) {
      final uid = '${r['user_id']}';
      final emp = employees[uid];
      final key = emp?.id ?? uid;
      final list = out.putIfAbsent(key, () => [0, 0, 0]);
      final left = (((r['total_days'] as num?)?.toDouble() ?? 0) - ((r['used_days'] as num?)?.toDouble() ?? 0)).round().clamp(0, 365);
      switch ('${r['leave_type']}'.toLowerCase()) {
        case 'annual': list[0] = left; break;
        case 'sick': list[1] = left; break;
        case 'emergency': list[2] = left; break;
      }
    }
    return out;
  }

  @override
  Future<void> saveLeaveBalance({
    required String employeeDbId,
    required int year,
    required List<int> days,
    required String reason,
  }) async {
    final uid = int.parse(employeeDbId);
    const types = ['Annual', 'Sick', 'Emergency'];
    for (var i = 0; i < types.length && i < days.length; i++) {
      final found = await db.query('SELECT used_days FROM leave_balances WHERE user_id = ? AND year = ? AND leave_type = ? LIMIT 1', [uid, year, types[i]]);
      if (found.isEmpty) {
        await db.query('INSERT INTO leave_balances (user_id, year, leave_type, total_days, used_days) VALUES (?, ?, ?, ?, 0)', [uid, year, types[i], days[i]]);
      } else {
        final used = (found.first['used_days'] as num?)?.toDouble() ?? 0;
        await db.query('UPDATE leave_balances SET total_days = ? WHERE user_id = ? AND year = ? AND leave_type = ?', [used + days[i], uid, year, types[i]]);
      }
    }
  }
}

class TursoDocumentRepository implements DocumentRepository {
  TursoDocumentRepository(this.db); final EmsDb db;
  @override Future<List<DocumentRecord>> getDocuments(Map<String,Employee> employees,DateTime now) async {
    final rows=await db.query('''SELECT d.document_id,d.user_id,d.doc_type,d.file_name,d.file_path,d.uploaded_at,d.expires_at,u.full_name
      FROM employee_documents d JOIN users u ON u.user_id=d.user_id ORDER BY d.uploaded_at DESC''');
    return rows.map((r){final exp=DateTime.tryParse('${r['expires_at']??''}'); final status=exp==null?'Valid':(exp.isBefore(now)?'Expired':(exp.difference(now).inDays<=30?'Expiring':'Valid'));
      return DocumentRecord('${r['full_name']}', '${r['doc_type']}',DateTime.tryParse('${r['uploaded_at']}')??now,exp,status,
        dbId:'${r['document_id']}',employeeId:'${r['user_id']}',path:r['file_path']?.toString());}).toList();
  }
  @override Future<String> uploadFile(String employeeDbId,String fileName,Uint8List bytes) async => 'data:${_mime(fileName)};base64,${base64Encode(bytes)}';
  @override Future<String> insertDocument({required String employeeDbId,required String type,required String filePath,required String fileName,DateTime? expires}) async {
    final r=await db.query('INSERT INTO employee_documents(document_id,user_id,doc_type,file_name,file_path,expires_at) SELECT COALESCE(MAX(document_id),0)+1,?,?,?,?,? FROM employee_documents RETURNING document_id',[int.parse(employeeDbId),type,fileName,filePath,expires==null?null:isoDate(expires)]); return '${r.first['document_id']}';
  }
  @override Future<void> removeFiles(List<String> paths) async {}
  @override Future<String?> getSignedUrl(String path) async => path.startsWith('data:') ? path : null;
}

String _mime(String name) { final ext=name.toLowerCase().split('.').last; return switch(ext) {'pdf'=>'application/pdf','png'=>'image/png','jpg' || 'jpeg'=>'image/jpeg','gif'=>'image/gif','txt'=>'text/plain',_=>'application/octet-stream'}; }
