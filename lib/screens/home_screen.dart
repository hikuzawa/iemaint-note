import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/maintenance_item.dart';
import '../services/maintenance_store.dart';
import '../services/schedule_calculator.dart';
import '../theme/app_theme.dart';
import '../widgets/complete_maintenance_sheet.dart';
import '../widgets/room_icon.dart';
import '../widgets/status_badge.dart';
import 'item_detail_screen.dart';

/// Screen 1 — Home Screen
/// Condition summary card + urgency-sorted maintenance cards with 1-tap complete
/// button + monthly cost mini card.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenRoomsTab,
    required this.onOpenCostTab,
    required this.onOpenSettingsTab,
    required this.onOpenAddPresets,
  });

  final VoidCallback onOpenRoomsTab;
  final VoidCallback onOpenCostTab;
  final VoidCallback onOpenSettingsTab;
  final VoidCallback onOpenAddPresets;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final store = context.watch<MaintenanceStore>();
    final summary = store.homeSummary(isEnglish: l10n.isEn);
    final sorted = store.itemsSortedByUrgency();
    final topItems = sorted.take(5).toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.home_outlined,
                    size: 22,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.appName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        l10n.appSubtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Stack(
                  children: [
                    IconButton(
                      tooltip: l10n.notificationSettingsTooltip,
                      onPressed: onOpenSettingsTab,
                      icon: const Icon(Icons.notifications_none_rounded),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                      ),
                    ),
                    if (summary.overdueCount > 0)
                      Positioned(
                        right: 9,
                        top: 9,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.dueSoon,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Home Condition Summary Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.homeConditionTitle,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        StatusBadge(
                          urgency: summary.overdueCount >= 3
                              ? MaintenanceUrgency.dueSoon
                              : MaintenanceUrgency.healthy,
                          label: summary.conditionBadge,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.thisWeekLabel,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                _CountMetric(
                                  count: summary.thisWeekCount,
                                  unit: l10n.countUnit(summary.thisWeekCount),
                                  color: summary.thisWeekCount > 0
                                      ? AppColors.dueSoon
                                      : AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                          const VerticalDivider(
                            width: 24,
                            thickness: 1,
                            color: AppColors.divider,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.thisMonthLabel,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                _CountMetric(
                                  count: summary.thisMonthCount,
                                  unit: l10n.countUnit(summary.thisMonthCount),
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.eco_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            summary.conditionMessage,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),

            // Section Header
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.upNextSectionTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (sorted.isNotEmpty)
                  TextButton(
                    onPressed: onOpenRoomsTab,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.viewAll,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.chevron_right_rounded, size: 17),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            if (topItems.isEmpty)
              _EmptyHomeCard(onStartPresets: onOpenAddPresets)
            else
              for (final item in topItems) ...[
                _HomeTaskCard(
                  item: item,
                  room: store.roomById(item.roomId),
                  onTap: () => ItemDetailScreen.push(context, item.id),
                  onComplete: () =>
                      CompleteMaintenanceSheet.showForItem(context, item),
                ),
                const SizedBox(height: 12),
              ],

            const SizedBox(height: 4),

            // Monthly Maintenance Cost Mini Card
            _MonthlyCostMiniCard(
              summary: summary,
              onTap: onOpenCostTab,
            ),
          ],
        ),
      ),
    );
  }
}

class _CountMetric extends StatelessWidget {
  const _CountMetric({
    required this.count,
    required this.unit,
    required this.color,
  });

  final int count;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          '$count',
          style: AppTextStyles.metric(28, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          unit,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _HomeTaskCard extends StatelessWidget {
  const _HomeTaskCard({
    required this.item,
    required this.room,
    required this.onTap,
    required this.onComplete,
  });

  final MaintenanceItem item;
  final RoomDefinition room;
  final VoidCallback onTap;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final status =
        ScheduleCalculator.evaluateItem(item, isEnglish: l10n.isEn);
    final iconColor = StatusBadge.foregroundFor(status.urgency);
    final iconBg = StatusBadge.backgroundFor(status.urgency);
    final dueText = ScheduleCalculator.formatIsoToShortMonthDay(
      item.nextDueIso,
      isEnglish: l10n.isEn,
    );

    final subtitleParts = <String>[
      l10n.roomName(room),
      if (item.consumableModel.trim().isNotEmpty) item.consumableModel.trim(),
      l10n.nextDueShort(dueText),
    ];

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              RoomIconBox(
                iconKey: room.iconKey,
                size: 42,
                iconSize: 21,
                overrideBg: iconBg,
                overrideColor: iconColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitleParts.join(l10n.separator),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontFeatures: AppTextStyles.tabular,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 7),
                    StatusBadge(
                      urgency: status.urgency,
                      label: status.statusLabel,
                      compact: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onComplete,
                icon: const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: Text(l10n.doneButton),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  backgroundColor: AppColors.primarySoft,
                  side: const BorderSide(color: AppColors.primaryBorder),
                  minimumSize: const Size(0, 36),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthlyCostMiniCard extends StatelessWidget {
  const _MonthlyCostMiniCard({
    required this.summary,
    required this.onTap,
  });

  final HomeConditionSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.monthlyCostTitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.formatCurrency(summary.thisMonthCostYen),
                          style: AppTextStyles.metric(20),
                        ),
                        Text(
                          l10n.monthlyCostSubtitle(
                            summary.thisMonthCostCount,
                            summary.lastMonthCostDiffYen,
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontFeatures: AppTextStyles.tabular,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHomeCard extends StatelessWidget {
  const _EmptyHomeCard({required this.onStartPresets});

  final VoidCallback onStartPresets;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.checklist_rounded,
                size: 26,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.emptyHomeTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.emptyHomeBody,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onStartPresets,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.emptyHomeCta),
            ),
          ],
        ),
      ),
    );
  }
}
