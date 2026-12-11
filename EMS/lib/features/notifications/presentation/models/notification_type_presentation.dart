import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/features/notifications/domain/entities/notification_models.dart';

/// UI-only visual properties stay in presentation, never in the domain entity.
extension AppNotificationTypePresentation on AppNotificationType {
  IconData get icon {
    switch (this) {
      case AppNotificationType.leaveStatus:
        return Icons.event_available_rounded;
      case AppNotificationType.attendanceReminder:
        return Icons.access_time_filled_rounded;
      case AppNotificationType.lateArrivalAlert:
        return Icons.warning_amber_rounded;
      case AppNotificationType.absenceNotification:
        return Icons.event_busy_rounded;
      case AppNotificationType.payrollNotification:
        return Icons.payments_rounded;
      case AppNotificationType.bonusDeduction:
        return Icons.account_balance_wallet_rounded;
      case AppNotificationType.companyAnnouncement:
        return Icons.campaign_rounded;
      case AppNotificationType.departmentNotification:
        return Icons.business_rounded;
      case AppNotificationType.managerMessage:
        return Icons.mark_chat_unread_rounded;
      case AppNotificationType.contractExpiration:
        return Icons.assignment_late_rounded;
      case AppNotificationType.performanceUpdate:
        return Icons.insights_rounded;
      case AppNotificationType.goalUpdate:
        return Icons.flag_rounded;
      case AppNotificationType.improvementPlan:
        return Icons.trending_up_rounded;
      case AppNotificationType.general:
        return Icons.notifications_active_rounded;
    }
  }

  Color get color {
    switch (this) {
      case AppNotificationType.leaveStatus:
      case AppNotificationType.attendanceReminder:
      case AppNotificationType.companyAnnouncement:
      case AppNotificationType.departmentNotification:
      case AppNotificationType.managerMessage:
        return AppColors.primary;
      case AppNotificationType.lateArrivalAlert:
      case AppNotificationType.improvementPlan:
        return AppColors.warning;
      case AppNotificationType.absenceNotification:
      case AppNotificationType.contractExpiration:
        return AppColors.danger;
      case AppNotificationType.payrollNotification:
      case AppNotificationType.bonusDeduction:
        return AppColors.success;
      case AppNotificationType.performanceUpdate:
        return AppColors.info;
      case AppNotificationType.goalUpdate:
        return AppColors.secondary;
      case AppNotificationType.general:
        return AppColors.grey;
    }
  }
}
