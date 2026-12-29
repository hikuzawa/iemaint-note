import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/maintenance_item.dart';
import '../services/maintenance_store.dart';
import '../services/schedule_calculator.dart';
import '../theme/app_theme.dart';
import '../widgets/complete_maintenance_sheet.dart';
import 'item_detail_screen.dart';

/// Screen 5 — Costs & Calendar tab (monthly schedule calendar + annual cost chart).
class CostCalendarScreen extends StatefulWidget {
  const CostCalendarScreen({super.key});

  @override
  State<CostCalendarScreen> createState() => _CostCalendarScreenState();
}

class _CostCalendarScreenState extends State<CostCalendarScreen> {
  late int _selectedYear;
  late DateTime _displayedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final today = ScheduleCalculator.dateOnly(DateTime.now());
    _selectedYear = today.year;
    _displayedMonth = DateTime(today.year, today.month, 1);
    _selectedDate = today;
  }

  static Color _colorForCategory(CostCategory category) {
    return switch (category) {
      CostCategory.consumable => AppColors.chartConsumable,
      CostCategory.disasterStock => AppColors.chartDisaster,
      CostCategory.cleaning => AppColors.chartCleaning,
      CostCategory.repair => AppColors.chartRepair,
    };
  }

  void _shiftYear(int delta) {
    setState(() => _selectedYear += delta);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + delta,
        1,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final store = context.watch<MaintenanceStore>();
    final weekStartSunday = store.settings.weekStartSunday;
    final annual = store.annualCost(_selectedYear);

    // Map ISO dates to dot colors for the monthly calendar
    final dueByDate = <String, List<MaintenanceItem>>{};
    for (final item in store.items) {
      dueByDate.putIfAbsent(item.nextDueIso, () => []).add(item);
    }
    final logsByDate = <String, List<MaintenanceLog>>{};
    for (final log in store.logs) {
      logsByDate.putIfAbsent(log.doneDateIso, () => []).add(log);
    }

    final selectedIso = ScheduleCalculator.formatIsoDate(_selectedDate);
    final selectedDue = dueByDate[selectedIso] ?? const <MaintenanceItem>[];
    final selectedLogs = logsByDate[selectedIso] ?? const <MaintenanceLog>[];

    final yearLogs = store.logs.where((l) {
      final dt = ScheduleCalculator.parseIsoDate(l.doneDateIso);
      return dt != null && dt.year == _selectedYear;
    }).toList()
      ..sort((a, b) => b.doneDateIso.compareTo(a.doneDateIso));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            // Header
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.costsTitle,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _shiftYear(-1),
                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                        constraints: const BoxConstraints.tightFor(
                          width: 30,
                          height: 30,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      Text(
                        l10n.yearLabel(_selectedYear),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontFeatures: AppTextStyles.tabular,
                        ),
                      ),
                      IconButton(
                        onPressed: () => _shiftYear(1),
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                        constraints: const BoxConstraints.tightFor(
                          width: 30,
                          height: 30,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Card 1: Monthly Calendar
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
                            ScheduleCalculator.formatMonthYear(
                              _displayedMonth,
                              isEnglish: l10n.isEn,
                            ),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              fontFeatures: AppTextStyles.tabular,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _shiftMonth(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          onPressed: () => _shiftMonth(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _MonthCalendarGrid(
                      displayedMonth: _displayedMonth,
                      selectedDate: _selectedDate,
                      weekStartSunday: weekStartSunday,
                      dueByDate: dueByDate,
                      logsByDate: logsByDate,
                      onSelectDate: (dt) => setState(() => _selectedDate = dt),
                    ),
                    const SizedBox(height: 12),
                    _SelectedDayAgenda(
                      date: _selectedDate,
                      dueItems: selectedDue,
                      logs: selectedLogs,
                      onOpenItem: (id) => ItemDetailScreen.push(context, id),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Card 2: Annual Maintenance Cost Breakdown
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
                            l10n.annualCostTotalTitle(_selectedYear),
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.totalEntriesBadge(annual.logCount),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                              fontFeatures: AppTextStyles.tabular,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.formatCurrency(annual.totalYen),
                      style: AppTextStyles.metric(30),
                    ),
                    const SizedBox(height: 14),
                    _StackedCategoryBar(
                      categories: annual.categories,
                      totalYen: annual.totalYen,
                      colorForCategory: _colorForCategory,
                    ),
                    const SizedBox(height: 14),
                    for (final b in annual.categories) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: _colorForCategory(b.category),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                l10n.costCategoryLabel(b.category),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              l10n.formatCurrency(b.amountYen),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                                fontFeatures: AppTextStyles.tabular,
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 44,
                              child: Text(
                                '(${b.sharePercent}%)',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontFeatures: AppTextStyles.tabular,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Record standalone expense / maintenance log
            OutlinedButton.icon(
              onPressed: () =>
                  CompleteMaintenanceSheet.showStandaloneLog(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.addStandaloneExpenseCta),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.primaryDark,
                side: const BorderSide(color: AppColors.primaryBorder),
                minimumSize: const Size(double.infinity, 46),
              ),
            ),
            const SizedBox(height: 18),

            // Recent logs in selected year
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.yearLogsTitle(_selectedYear),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.shortCount(yearLogs.length),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    fontFeatures: AppTextStyles.tabular,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (yearLogs.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    l10n.emptyYearLogsMessage,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < yearLogs.length; i++) ...[
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        leading: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _colorForCategory(yearLogs[i].costCategory),
                            shape: BoxShape.circle,
                          ),
                        ),
                        title: Text(
                          yearLogs[i].title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          '${ScheduleCalculator.formatIsoToSlash(yearLogs[i].doneDateIso, isEnglish: l10n.isEn)}${l10n.separator}${l10n.costCategoryLabel(yearLogs[i].costCategory)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontFeatures: AppTextStyles.tabular,
                          ),
                        ),
                        trailing: Text(
                          l10n.formatCurrency(yearLogs[i].costYen),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontFeatures: AppTextStyles.tabular,
                          ),
                        ),
                        onTap: () => CompleteMaintenanceSheet.showStandaloneLog(
                          context,
                          existingLog: yearLogs[i],
                        ),
                      ),
                      if (i != yearLogs.length - 1) const Divider(indent: 14),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthCalendarGrid extends StatelessWidget {
  const _MonthCalendarGrid({
    required this.displayedMonth,
    required this.selectedDate,
    required this.weekStartSunday,
    required this.dueByDate,
    required this.logsByDate,
    required this.onSelectDate,
  });

  final DateTime displayedMonth;
  final DateTime selectedDate;
  final bool weekStartSunday;
  final Map<String, List<MaintenanceItem>> dueByDate;
  final Map<String, List<MaintenanceLog>> logsByDate;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final weekdays = l10n.weekdays(sundayFirst: weekStartSunday);

    final firstOfMonth = DateTime(displayedMonth.year, displayedMonth.month, 1);
    final leadingEmpty = weekStartSunday
        ? firstOfMonth.weekday % 7
        : (firstOfMonth.weekday - 1);
    final gridStart = firstOfMonth.subtract(Duration(days: leadingEmpty));
    final daysInThisMonth = ScheduleCalculator.daysInMonth(
      displayedMonth.year,
      displayedMonth.month,
    );
    final totalCells = ((leadingEmpty + daysInThisMonth + 6) ~/ 7) * 7;
    final rows = totalCells ~/ 7;

    return Column(
      children: [
        Row(
          children: [
            for (final w in weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    w,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _buildDayCell(
                      gridStart.add(Duration(days: r * 7 + c)),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDayCell(DateTime dt) {
    final inMonth = dt.month == displayedMonth.month;
    final selected = dt.year == selectedDate.year &&
        dt.month == selectedDate.month &&
        dt.day == selectedDate.day;
    final iso = ScheduleCalculator.formatIsoDate(dt);
    final dueItems = dueByDate[iso] ?? const <MaintenanceItem>[];
    final logs = logsByDate[iso] ?? const <MaintenanceLog>[];

    Color? dotColor;
    if (dueItems.isNotEmpty) {
      var worst = MaintenanceUrgency.healthy;
      for (final item in dueItems) {
        final st = ScheduleCalculator.evaluateItem(item);
        if (st.urgency.index < worst.index) worst = st.urgency;
      }
      dotColor = switch (worst) {
        MaintenanceUrgency.overdue => AppColors.overdue,
        MaintenanceUrgency.dueSoon => AppColors.dueSoon,
        MaintenanceUrgency.healthy => AppColors.primary,
      };
    } else if (logs.isNotEmpty) {
      dotColor = AppColors.chartCleaning;
    }

    return InkWell(
      onTap: () => onSelectDate(dt),
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 40,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${dt.day}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? Colors.white
                      : (inMonth
                          ? AppColors.textPrimary
                          : AppColors.textMuted),
                  fontFeatures: AppTextStyles.tabular,
                ),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 5,
              child: dotColor == null
                  ? null
                  : Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedDayAgenda extends StatelessWidget {
  const _SelectedDayAgenda({
    required this.date,
    required this.dueItems,
    required this.logs,
    required this.onOpenItem,
  });

  final DateTime date;
  final List<MaintenanceItem> dueItems;
  final List<MaintenanceLog> logs;
  final ValueChanged<String> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final header = ScheduleCalculator.formatMonthDayWeekday(
      date,
      isEnglish: l10n.isEn,
    );
    final hasEvents = dueItems.isNotEmpty || logs.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: !hasEvents
          ? Text(
              l10n.agendaNoEvents(header),
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in dueItems)
                  InkWell(
                    onTap: () => onOpenItem(item.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.agendaDueItem(header, item.name),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final log in logs)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.dueSoon,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.agendaLogItem(
                              header,
                              log.title,
                              l10n.formatCurrency(log.costYen),
                            ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textPrimary,
                              fontFeatures: AppTextStyles.tabular,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _StackedCategoryBar extends StatelessWidget {
  const _StackedCategoryBar({
    required this.categories,
    required this.totalYen,
    required this.colorForCategory,
  });

  final List<CategoryCostBreakdown> categories;
  final int totalYen;
  final Color Function(CostCategory) colorForCategory;

  @override
  Widget build(BuildContext context) {
    if (totalYen <= 0) {
      return Container(
        height: 12,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.progressTrack,
          borderRadius: BorderRadius.circular(999),
        ),
      );
    }

    final nonZero = categories.where((c) => c.amountYen > 0).toList();
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 12,
        child: Row(
          children: [
            for (var i = 0; i < nonZero.length; i++) ...[
              Expanded(
                flex: nonZero[i].amountYen,
                child: Container(color: colorForCategory(nonZero[i].category)),
              ),
              if (i != nonZero.length - 1) const SizedBox(width: 2),
            ],
          ],
        ),
      ),
    );
  }
}
