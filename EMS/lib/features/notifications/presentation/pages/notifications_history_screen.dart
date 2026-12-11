import 'package:ems/app/di/app_services.dart';
import 'package:ems/features/notifications/presentation/models/notification_type_presentation.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/features/notifications/domain/entities/notification_models.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';

class NotificationsHistoryScreen extends StatefulWidget {
  const NotificationsHistoryScreen({super.key});

  @override
  State<NotificationsHistoryScreen> createState() => _NotificationsHistoryScreenState();
}

class _NotificationsHistoryScreenState extends State<NotificationsHistoryScreen> {
  List<AppNotificationItem> _notifications = const [];
  bool _loading = true;
  String? _error;
  String _selectedFilter = 'All';

  final List<String> _filterCategories = [
    'All',
    'Unread',
    'Payroll',
    'Attendance',
    'Leave',
    'Announcements',
    'Performance',
    'Contract',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await AppServices.notifications.getNotifications();
      if (!mounted) return;
      setState(() {
        _notifications = list;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('NOTIFICATIONS LOAD ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load notifications from Turso. Check your connection.';
      });
    }
  }

  Future<void> _markRead(AppNotificationItem n) async {
    if (n.isRead) return;
    await AppServices.notifications.markAsRead(n.id);
    await _load();
  }

  Future<void> _markAllRead() async {
    await AppServices.notifications.markAllAsRead();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All notifications marked as read')),
    );
  }

  List<AppNotificationItem> get _filteredList {
    if (_selectedFilter == 'Unread') {
      return _notifications.where((n) => !n.isRead).toList();
    } else if (_selectedFilter == 'Payroll') {
      return _notifications
          .where((n) =>
              n.type == AppNotificationType.payrollNotification ||
              n.type == AppNotificationType.bonusDeduction)
          .toList();
    } else if (_selectedFilter == 'Attendance') {
      return _notifications
          .where((n) =>
              n.type == AppNotificationType.attendanceReminder ||
              n.type == AppNotificationType.lateArrivalAlert ||
              n.type == AppNotificationType.absenceNotification)
          .toList();
    } else if (_selectedFilter == 'Leave') {
      return _notifications
          .where((n) => n.type == AppNotificationType.leaveStatus)
          .toList();
    } else if (_selectedFilter == 'Announcements') {
      return _notifications
          .where((n) =>
              n.type == AppNotificationType.companyAnnouncement ||
              n.type == AppNotificationType.departmentNotification ||
              n.type == AppNotificationType.managerMessage)
          .toList();
    } else if (_selectedFilter == 'Performance') {
      return _notifications.where((n) =>
          n.type == AppNotificationType.performanceUpdate ||
          n.type == AppNotificationType.goalUpdate ||
          n.type == AppNotificationType.improvementPlan).toList();
    } else if (_selectedFilter == 'Contract') {
      return _notifications
          .where((n) => n.type == AppNotificationType.contractExpiration)
          .toList();
    }
    return _notifications;
  }

  void _showDetail(AppNotificationItem n) {
    _markRead(n);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            Icon(n.type.icon, color: n.type.color),
            const SizedBox(width: 8),
            Expanded(child: Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold))),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(n.body, style: const TextStyle(fontSize: 14, color: AppColors.ink)),
            const SizedBox(height: 14),
            Text('Category: ${n.type.displayName}',
                style: const TextStyle(fontSize: 12, color: AppColors.grey, fontWeight: FontWeight.w600)),
            Text('Received: ${fullDate(n.createdAt)} ${hhmm(n.createdAt)}',
                style: const TextStyle(fontSize: 12, color: AppColors.grey)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredList;
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return AppBackground(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.notifications_active_rounded, color: AppColors.primary, size: 24),
                  SizedBox(width: 8),
                  Text('Notifications',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.ink)),
                ],
              ),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Refresh notifications',
                    onPressed: _loading ? null : _load,
                    icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
                  ),
                  if (unreadCount > 0)
                    TextButton(
                      onPressed: _markAllRead,
                      child: const Text('Mark all read', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Filter chips
          SizedBox(
            height: 38,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filterCategories.length,
              itemBuilder: (_, i) {
                final cat = _filterCategories[i];
                final isSelected = _selectedFilter == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: AppColors.primary.withAlpha(60),
                    checkmarkColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: isSelected ? AppColors.primary : AppColors.ink,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _selectedFilter = cat),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          Expanded(
            child: GlassCard(
              bordered: true,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)))
                      : list.isEmpty
                          ? const Center(
                              child: Text('No notifications found.',
                                  style: TextStyle(color: AppColors.grey, fontWeight: FontWeight.w600)))
                          : ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (_, i) {
                            final n = list[i];
                            return GestureDetector(
                              onTap: () => _showDetail(n),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: n.isRead ? AppColors.bg : AppColors.primary.withAlpha(20),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: n.isRead ? Colors.transparent : AppColors.primary.withAlpha(60),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: n.type.color.withAlpha(30),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(n.type.icon, color: n.type.color, size: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  n.title,
                                                  style: TextStyle(
                                                    fontWeight: n.isRead ? FontWeight.w700 : FontWeight.w900,
                                                    color: AppColors.ink,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                              if (!n.isRead)
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: const BoxDecoration(
                                                    color: AppColors.primary,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            n.body,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12, color: AppColors.grey),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: n.type.color.withAlpha(25),
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  n.type.displayName,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                    color: n.type.color,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                '${slashDate(n.createdAt)} ${hhmm(n.createdAt)}',
                                                style: const TextStyle(fontSize: 10, color: AppColors.grey),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
