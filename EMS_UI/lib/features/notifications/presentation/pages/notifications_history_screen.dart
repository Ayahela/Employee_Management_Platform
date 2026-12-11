import 'package:ems/app/di/app_services.dart';
import 'package:ems/features/notifications/presentation/models/notification_type_presentation.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/features/notifications/domain/entities/notification_models.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/empty_state.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/labels.dart';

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

  Future<void> _deleteForMe(AppNotificationItem notification) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete notification?'),
        content: const Text('This notification will be removed from your account only. Other employees will still see it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete for me'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await AppServices.notifications.deleteForCurrentUser(notification.id);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification deleted from your account.')),
      );
    } catch (e) {
      debugPrint('DELETE NOTIFICATION ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete this notification.')),
      );
    }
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
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 6),
        contentPadding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
        actionsPadding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: n.type.color.withAlpha(20),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(n.type.icon, color: n.type.color, size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                n.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(n.body, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.inkSoft)),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            MonoLabel(n.type.displayName),
            const SizedBox(height: 6),
            Text(
              '${fullDate(n.createdAt)}  ·  ${hhmm(n.createdAt)}',
              style: const TextStyle(fontFamily: AppFonts.mono, fontSize: 10.5, color: AppColors.grey),
            ),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            'Notifications',
            subtitle: unreadCount > 0 ? '$unreadCount unread' : 'Everything is read',
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              _SquareButton(icon: Icons.refresh_rounded, onTap: _loading ? null : _load),
            ]),
          ),
          const SizedBox(height: 14),
          if (unreadCount > 0)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _markAllRead,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Mark all as read'),
              ),
            ),
          SizedBox(
            height: 34,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filterCategories.length,
              itemBuilder: (_, i) {
                final cat = _filterCategories[i];
                final isSelected = _selectedFilter == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedFilter = cat),
                    labelStyle: TextStyle(
                      fontFamily: AppFonts.sans,
                      fontSize: 11.5,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? Colors.white : AppColors.inkSoft,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GlassCard(
              padding: EdgeInsets.zero,
              clip: true,
              child: _loading
                  ? const Center(
                      child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(_error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.danger, fontSize: 12.5, fontWeight: FontWeight.w500)),
                          ),
                        )
                      : list.isEmpty
                          ? const EmptyState('No notifications in this filter.', icon: Icons.notifications_none_rounded)
                          : ListView.separated(
                              padding: EdgeInsets.zero,
                              itemCount: list.length,
                              separatorBuilder: (_, _) => const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final n = list[i];
                                return Material(
                                  color: n.isRead ? AppColors.card : AppColors.primaryTint06,
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        Container(
                                          width: 3,
                                          color: n.isRead ? const Color(0x00000000) : AppColors.accent,
                                        ),
                                        Expanded(
                                          child: InkWell(
                                            onTap: () => _showDetail(n),
                                            child: Padding(
                                              padding: const EdgeInsets.fromLTRB(13, 13, 4, 13),
                                              child: Row(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Container(
                                                    width: 30,
                                                    height: 30,
                                                    decoration: BoxDecoration(
                                                      color: n.type.color.withAlpha(18),
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Icon(n.type.icon, color: n.type.color, size: 15),
                                                  ),
                                                  const SizedBox(width: 11),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Row(children: [
                                                          Expanded(
                                                            child: Text(
                                                              n.title,
                                                              style: TextStyle(
                                                                fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w600,
                                                                color: AppColors.ink,
                                                                fontSize: 13,
                                                                height: 1.3,
                                                              ),
                                                            ),
                                                          ),
                                                          if (!n.isRead) ...[
                                                            const SizedBox(width: 6),
                                                            Container(
                                                              width: 5,
                                                              height: 5,
                                                              decoration: const BoxDecoration(
                                                                color: AppColors.accent,
                                                                shape: BoxShape.circle,
                                                              ),
                                                            ),
                                                          ],
                                                        ]),
                                                        const SizedBox(height: 4),
                                                        Text(
                                                          n.body,
                                                          maxLines: 2,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: const TextStyle(fontSize: 11.5, height: 1.4, color: AppColors.grey),
                                                        ),
                                                        const SizedBox(height: 7),
                                                        Row(children: [
                                                          Text(
                                                            n.type.displayName.toUpperCase(),
                                                            style: TextStyle(
                                                              fontFamily: AppFonts.mono,
                                                              fontSize: 8,
                                                              fontWeight: FontWeight.w600,
                                                              letterSpacing: 0.8,
                                                              color: n.type.color,
                                                            ),
                                                          ),
                                                          const Spacer(),
                                                          Text(
                                                            '${slashDate(n.createdAt)}  ${hhmm(n.createdAt)}',
                                                            style: const TextStyle(
                                                              fontFamily: AppFonts.mono,
                                                              fontSize: 9,
                                                              color: AppColors.grey,
                                                            ),
                                                          ),
                                                        ]),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete for me',
                                          onPressed: () => _deleteForMe(n),
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(horizontal: 5),
                                          constraints: const BoxConstraints.tightFor(width: 38, height: 38),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                            color: AppColors.grey,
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

class _SquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _SquareButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.line),
            ),
            child: Icon(icon, size: 18, color: AppColors.inkSoft),
          ),
        ),
      );
}
