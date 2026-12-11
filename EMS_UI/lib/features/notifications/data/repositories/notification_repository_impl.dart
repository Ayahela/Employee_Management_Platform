import 'package:ems/core/network/ems_db.dart';
import 'package:flutter/foundation.dart';
import 'package:ems/core/session.dart';
import 'package:ems/features/notifications/domain/entities/notification_models.dart';
import 'package:ems/features/notifications/data/mappers/notification_mapper.dart';
import 'package:ems/features/notifications/domain/repositories/notification_repository.dart';
import 'package:ems/features/notifications/domain/services/local_notification_gateway.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._db, this._localNotifications);

  final EmsDb _db;
  final LocalNotificationGateway _localNotifications;
  final Set<int> _knownNotificationIds = <int>{};
  bool _initialNotificationLoadDone = false;
  int? _lastUserId;
  bool _dismissalSchemaReady = false;
  bool _readSchemaReady = false;

  Future<void> _ensureDismissalSchema() async {
    if (_dismissalSchemaReady) return;
    await _db.query('''CREATE TABLE IF NOT EXISTS notification_dismissals (
      user_id INTEGER NOT NULL,
      notification_id INTEGER NOT NULL,
      dismissed_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      PRIMARY KEY (user_id, notification_id)
    )''');
    _dismissalSchemaReady = true;
  }

  Future<void> _ensureReadSchema() async {
    if (_readSchemaReady) return;
    await _db.query('''CREATE TABLE IF NOT EXISTS notification_reads (
      user_id INTEGER NOT NULL,
      notification_id INTEGER NOT NULL,
      read_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
      PRIMARY KEY (user_id, notification_id)
    )''');
    _readSchemaReady = true;
  }

  /// Personal attendance alerts are never broadcast to another employee.
  /// Shared announcements and department messages remain visible as before.
  String get _visibleWhere => '''(
    n.user_id = ?
    OR (
      lower(trim(COALESCE(n.category, ''))) NOT IN
        ('late_arrival','late','absence','absent','attendance')
      AND (
        n.department_id = (SELECT department_id FROM users WHERE user_id = ?)
        OR (n.user_id IS NULL AND n.department_id IS NULL)
      )
    )
  )''';

  @override
  Future<List<AppNotificationItem>> getNotifications({int? limit}) async {
    await _ensureDismissalSchema();
    await _ensureReadSchema();
    final limitSql = limit == null ? '' : ' LIMIT ?';
    final args = <Object?>[
      Session.userId, Session.userId,
      Session.userId, Session.userId,
      Session.userId,
    ];
    if (limit != null) args.add(limit);
    final rows = await _db.query(
      '''SELECT n.notification_id, n.user_id, n.category, n.message,
                CASE WHEN n.user_id = ? THEN n.is_read
                     WHEN EXISTS (SELECT 1 FROM notification_reads r
                                  WHERE r.notification_id = n.notification_id AND r.user_id = ?) THEN 1
                     ELSE 0 END AS is_read,
                n.created_at
         FROM notifications n
         WHERE $_visibleWhere
           AND NOT EXISTS (
             SELECT 1 FROM notification_dismissals d
             WHERE d.notification_id = n.notification_id AND d.user_id = ?
           )
         ORDER BY n.created_at DESC, n.notification_id DESC$limitSql''',
      args,
    );
    return [for (final row in rows) NotificationMapper.fromRow(row)];
  }

  @override
  Future<List<AppNotificationItem>> getRecentNotifications(int limit) =>
      getNotifications(limit: limit);

  @override
  Future<int> getUnreadCount() async {
    await _ensureDismissalSchema();
    await _ensureReadSchema();
    final rows = await _db.query(
      '''SELECT COUNT(*) AS total FROM notifications n
         WHERE (CASE WHEN n.user_id = ? THEN n.is_read
                     WHEN EXISTS (SELECT 1 FROM notification_reads r
                                  WHERE r.notification_id = n.notification_id AND r.user_id = ?) THEN 1
                     ELSE 0 END) = 0
           AND $_visibleWhere
           AND NOT EXISTS (
             SELECT 1 FROM notification_dismissals d
             WHERE d.notification_id = n.notification_id AND d.user_id = ?
           )''',
      [Session.userId, Session.userId, Session.userId, Session.userId, Session.userId],
    );
    return rows.isEmpty ? 0 : ((rows.first['total'] as num?)?.toInt() ?? 0);
  }

  @override
  Future<void> syncNewNotifications() async {
    if (_lastUserId != Session.userId) {
      _knownNotificationIds.clear();
      _initialNotificationLoadDone = false;
      _lastUserId = Session.userId;
    }
    final items = await getNotifications(limit: 50);
    if (!_initialNotificationLoadDone) {
      _knownNotificationIds.addAll(items.map((e) => e.id));
      _initialNotificationLoadDone = true;
      return;
    }
    for (final item in items.reversed) {
      if (_knownNotificationIds.add(item.id) && !item.isRead) {
        await _localNotifications.showNotification(
          id: item.id,
          title: item.title,
          body: item.body,
          type: item.type,
        );
      }
    }
  }

  @override
  Future<void> markAsRead(int notificationId) async {
    await _ensureReadSchema();
    await _db.query(
      '''INSERT OR IGNORE INTO notification_reads (user_id, notification_id)
         SELECT ?, n.notification_id FROM notifications n
         WHERE n.notification_id = ? AND $_visibleWhere''',
      [Session.userId, notificationId, Session.userId, Session.userId],
    );
    // Preserve the legacy flag for individually-owned notifications.
    await _db.query(
      'UPDATE notifications SET is_read = 1 WHERE notification_id = ? AND user_id = ?',
      [notificationId, Session.userId],
    );
  }

  @override
  Future<void> markAllAsRead() async {
    await _ensureReadSchema();
    await _ensureDismissalSchema();
    await _db.query(
      '''INSERT OR IGNORE INTO notification_reads (user_id, notification_id)
         SELECT ?, n.notification_id FROM notifications n
         WHERE $_visibleWhere
           AND NOT EXISTS (SELECT 1 FROM notification_dismissals d
                           WHERE d.user_id = ? AND d.notification_id = n.notification_id)''',
      [Session.userId, Session.userId, Session.userId, Session.userId],
    );
    await _db.query(
      'UPDATE notifications SET is_read = 1 WHERE user_id = ?',
      [Session.userId],
    );
  }

  @override
  Future<void> deleteForCurrentUser(int notificationId) async {
    await _ensureDismissalSchema();
    await _db.query(
      '''INSERT OR IGNORE INTO notification_dismissals (user_id, notification_id)
         SELECT ?, n.notification_id FROM notifications n
         WHERE n.notification_id = ? AND $_visibleWhere''',
      [Session.userId, notificationId, Session.userId, Session.userId],
    );
  }

  @override
  Future<void> addForEmployee({
    required int userId,
    required String category,
    required String message,
  }) async {
    await _db.query(
      '''INSERT INTO notifications (user_id, category, message, is_read)
         VALUES (?, ?, ?, 0)''',
      [userId, category, message],
    );
  }
}
