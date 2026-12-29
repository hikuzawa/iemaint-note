import 'package:flutter/material.dart';

import '../services/schedule_calculator.dart';
import '../theme/app_theme.dart';

/// Status pill pairing icon + Japanese text label (never relies on color alone).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.urgency,
    required this.label,
    this.compact = false,
  });

  final MaintenanceUrgency urgency;
  final String label;
  final bool compact;

  static Color foregroundFor(MaintenanceUrgency urgency) {
    return switch (urgency) {
      MaintenanceUrgency.overdue => AppColors.overdue,
      MaintenanceUrgency.dueSoon => AppColors.dueSoon,
      MaintenanceUrgency.healthy => AppColors.healthy,
    };
  }

  static Color backgroundFor(MaintenanceUrgency urgency) {
    return switch (urgency) {
      MaintenanceUrgency.overdue => AppColors.overdueSoft,
      MaintenanceUrgency.dueSoon => AppColors.dueSoonSoft,
      MaintenanceUrgency.healthy => AppColors.healthySoft,
    };
  }

  static IconData iconFor(MaintenanceUrgency urgency) {
    return switch (urgency) {
      MaintenanceUrgency.overdue => Icons.error_outline_rounded,
      MaintenanceUrgency.dueSoon => Icons.schedule_rounded,
      MaintenanceUrgency.healthy => Icons.check_circle_outline_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final fg = foregroundFor(urgency);
    final bg = backgroundFor(urgency);
    final icon = iconFor(urgency);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 14, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12,
                fontWeight: FontWeight.w600,
                color: fg,
                fontFeatures: AppTextStyles.tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
