import '../models/maintenance_item.dart';

enum MaintenanceUrgency {
  overdue,
  dueSoon,
  healthy,
}

class ItemScheduleStatus {
  const ItemScheduleStatus({
    required this.urgency,
    required this.remainingDays,
    required this.progress,
    required this.statusLabel,
    required this.shortStatusLabel,
  });

  final MaintenanceUrgency urgency;

  /// Negative = overdue by `-remainingDays` days, 0 = due today, >0 = days left.
  final int remainingDays;

  /// Elapsed cycle ratio from 0.0 (just completed) to 1.0 (due / overdue).
  final double progress;

  final String statusLabel;
  final String shortStatusLabel;
}

class HomeConditionSummary {
  const HomeConditionSummary({
    required this.thisWeekCount,
    required this.thisMonthCount,
    required this.overdueCount,
    required this.conditionBadge,
    required this.conditionMessage,
    required this.thisMonthCostYen,
    required this.thisMonthCostCount,
    required this.lastMonthCostDiffYen,
  });

  final int thisWeekCount;
  final int thisMonthCount;
  final int overdueCount;
  final String conditionBadge;
  final String conditionMessage;
  final int thisMonthCostYen;
  final int thisMonthCostCount;
  final int lastMonthCostDiffYen;
}

class CategoryCostBreakdown {
  const CategoryCostBreakdown({
    required this.category,
    required this.amountYen,
    required this.sharePercent,
    required this.shareRatio,
  });

  final CostCategory category;
  final int amountYen;
  final int sharePercent;
  final double shareRatio;
}

class AnnualCostSummary {
  const AnnualCostSummary({
    required this.year,
    required this.totalYen,
    required this.logCount,
    required this.categories,
  });

  final int year;
  final int totalYen;
  final int logCount;
  final List<CategoryCostBreakdown> categories;
}

/// Pure-Dart date & maintenance schedule calculation logic (zero Flutter imports).
class ScheduleCalculator {
  ScheduleCalculator._();

  static const int dueSoonThresholdDays = 7;

  static const List<String> _enMonthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _enMonthsFull = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _jaWeekdays = ['月', '火', '水', '木', '金', '土', '日'];
  static const List<String> _enWeekdaysShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime? parseIsoDate(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final normalized = trimmed.replaceAll('/', '-');
    final parts = normalized.split('T').first.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final dt = DateTime(y, m, d);
    if (dt.year != y || dt.month != m || dt.day != d) return null;
    return dt;
  }

  static String formatIsoDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static String formatSlashDate(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y/$m/$day';
  }

  static String formatDisplayDate(DateTime d, {bool isEnglish = false}) {
    if (!isEnglish) return formatSlashDate(d);
    return '${_enMonthsShort[d.month - 1]} ${d.day}, ${d.year}';
  }

  static String formatShortMonthDay(DateTime d, {bool isEnglish = false}) {
    if (!isEnglish) return '${d.month}/${d.day}';
    return '${_enMonthsShort[d.month - 1]} ${d.day}';
  }

  static String formatMonthYear(DateTime d, {bool isEnglish = false}) {
    if (!isEnglish) return '${d.year}年${d.month}月';
    return '${_enMonthsFull[d.month - 1]} ${d.year}';
  }

  static String formatMonthDayWeekday(DateTime d, {bool isEnglish = false}) {
    if (!isEnglish) {
      return '${d.month}/${d.day}（${_jaWeekdays[d.weekday - 1]}）';
    }
    return '${_enWeekdaysShort[d.weekday - 1]}, ${_enMonthsShort[d.month - 1]} ${d.day}';
  }

  static String formatIsoToSlash(String? iso, {bool isEnglish = false}) {
    final dt = parseIsoDate(iso);
    if (dt == null) return '-';
    return formatDisplayDate(dt, isEnglish: isEnglish);
  }

  static String formatIsoToShortMonthDay(String? iso, {bool isEnglish = false}) {
    final dt = parseIsoDate(iso);
    if (dt == null) return '-';
    return formatShortMonthDay(dt, isEnglish: isEnglish);
  }

  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  /// Adds [months] while clamping day-of-month to the target month's last day
  /// (e.g. Jan 31 + 1 month -> Feb 28 / Feb 29).
  static DateTime addMonthsClamped(DateTime base, int months) {
    final totalMonths = (base.year * 12 + (base.month - 1)) + months;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final maxDay = daysInMonth(targetYear, targetMonth);
    final targetDay = base.day > maxDay ? maxDay : base.day;
    return DateTime(targetYear, targetMonth, targetDay);
  }

  static DateTime addCycle(DateTime base, int value, CycleUnit unit) {
    final safeValue = value < 1 ? 1 : value;
    final cleanBase = dateOnly(base);
    return switch (unit) {
      CycleUnit.days => cleanBase.add(Duration(days: safeValue)),
      CycleUnit.weeks => cleanBase.add(Duration(days: safeValue * 7)),
      CycleUnit.months => addMonthsClamped(cleanBase, safeValue),
      CycleUnit.years => addMonthsClamped(cleanBase, safeValue * 12),
    };
  }

  static int daysBetween(DateTime from, DateTime to) {
    final f = DateTime.utc(from.year, from.month, from.day);
    final t = DateTime.utc(to.year, to.month, to.day);
    return t.difference(f).inDays;
  }

  static int approximateCycleDays(int value, CycleUnit unit) {
    final safe = value < 1 ? 1 : value;
    return switch (unit) {
      CycleUnit.days => safe,
      CycleUnit.weeks => safe * 7,
      CycleUnit.months => safe * 30,
      CycleUnit.years => safe * 365,
    };
  }

  static ItemScheduleStatus evaluateItem(
    MaintenanceItem item, {
    DateTime? now,
    bool isEnglish = false,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    final due = parseIsoDate(item.nextDueIso) ?? today;
    final remaining = daysBetween(today, due);

    final last = parseIsoDate(item.lastDoneIso);
    int totalDays;
    int elapsedDays;
    if (last != null && due.isAfter(last)) {
      totalDays = daysBetween(last, due);
      elapsedDays = daysBetween(last, today);
    } else {
      totalDays = approximateCycleDays(item.cycleValue, item.cycleUnit);
      elapsedDays = totalDays - remaining;
    }

    final rawProgress = totalDays > 0 ? elapsedDays / totalDays : 1.0;
    final progress =
        remaining < 0 ? 1.0 : rawProgress.clamp(0.06, 1.0).toDouble();

    if (remaining < 0) {
      final late = -remaining;
      return ItemScheduleStatus(
        urgency: MaintenanceUrgency.overdue,
        remainingDays: remaining,
        progress: 1.0,
        statusLabel: isEnglish
            ? (late == 1 ? 'Overdue (1 day late)' : 'Overdue ($late days late)')
            : '期限超過（$late日遅れ）',
        shortStatusLabel: isEnglish ? 'Overdue' : '期限超過',
      );
    }
    if (remaining == 0) {
      return ItemScheduleStatus(
        urgency: MaintenanceUrgency.dueSoon,
        remainingDays: 0,
        progress: progress < 0.95 ? 0.95 : progress,
        statusLabel: isEnglish ? 'Due today' : '本日が予定日・もうすぐ',
        shortStatusLabel: isEnglish ? 'Due today' : '本日予定',
      );
    }
    if (remaining <= dueSoonThresholdDays) {
      return ItemScheduleStatus(
        urgency: MaintenanceUrgency.dueSoon,
        remainingDays: remaining,
        progress: progress,
        statusLabel: isEnglish
            ? (remaining == 1
                ? 'In 1 day · Due soon'
                : 'In $remaining days · Due soon')
            : 'あと$remaining日・もうすぐ',
        shortStatusLabel: isEnglish
            ? (remaining == 1 ? 'Soon (1d left)' : 'Soon (${remaining}d left)')
            : 'もうすぐ（あと$remaining日）',
      );
    }
    return ItemScheduleStatus(
      urgency: MaintenanceUrgency.healthy,
      remainingDays: remaining,
      progress: progress,
      statusLabel: isEnglish
          ? 'In $remaining days · On track'
          : 'あと$remaining日・余裕あり',
      shortStatusLabel: isEnglish
          ? 'On track (${remaining}d)'
          : '余裕あり（あと$remaining日）',
    );
  }

  static int compareByUrgency(
    MaintenanceItem a,
    MaintenanceItem b, {
    DateTime? now,
  }) {
    final sa = evaluateItem(a, now: now);
    final sb = evaluateItem(b, now: now);
    final byUrgency = sa.urgency.index.compareTo(sb.urgency.index);
    if (byUrgency != 0) return byUrgency;
    final byDays = sa.remainingDays.compareTo(sb.remainingDays);
    if (byDays != 0) return byDays;
    return a.name.compareTo(b.name);
  }

  static String? warrantyRemainingLabel(
    String? warrantyEndIso, {
    DateTime? now,
    bool isEnglish = false,
  }) {
    final end = parseIsoDate(warrantyEndIso);
    if (end == null) return null;
    final today = dateOnly(now ?? DateTime.now());
    final days = daysBetween(today, end);
    final dateStr = formatDisplayDate(end, isEnglish: isEnglish);
    if (days < 0) {
      return isEnglish ? 'Warranty expired: $dateStr' : '保証終了済: $dateStr';
    }
    if (days == 0) {
      return isEnglish
          ? 'Warranty ends today ($dateStr)'
          : '保証終了: 本日（$dateStr）';
    }
    if (days < 60) {
      return isEnglish
          ? (days == 1
              ? 'Warranty ends: $dateStr (1 day left)'
              : 'Warranty ends: $dateStr ($days days left)')
          : '保証終了: $dateStr（あと$days日）';
    }
    final years = days ~/ 365;
    final months = (days % 365) ~/ 30;
    if (years > 0 && months > 0) {
      return isEnglish
          ? 'Warranty ends: $dateStr (${years}y ${months}m left)'
          : '保証終了: $dateStr（あと$years年$monthsか月）';
    }
    if (years > 0) {
      return isEnglish
          ? 'Warranty ends: $dateStr (${years}y left)'
          : '保証終了: $dateStr（あと$years年）';
    }
    return isEnglish
        ? 'Warranty ends: $dateStr (${months}m left)'
        : '保証終了: $dateStr（あと$monthsか月）';
  }

  static HomeConditionSummary computeHomeSummary({
    required List<MaintenanceItem> items,
    required List<MaintenanceLog> logs,
    DateTime? now,
    bool isEnglish = false,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    var overdueCount = 0;
    var thisWeekCount = 0;
    var thisMonthCount = 0;

    for (final item in items) {
      final st = evaluateItem(item, now: today, isEnglish: isEnglish);
      if (st.urgency == MaintenanceUrgency.overdue) {
        overdueCount++;
        thisWeekCount++;
        thisMonthCount++;
      } else if (st.remainingDays <= 7) {
        thisWeekCount++;
        thisMonthCount++;
      } else if (st.remainingDays <= 30) {
        thisMonthCount++;
      }
    }

    final String badge;
    final String message;
    if (items.isEmpty) {
      badge = isEnglish ? 'Ready' : '準備中';
      message = isEnglish
          ? 'Start by adding common home care presets'
          : 'まずは定番プリセットから家メンテを登録しましょう';
    } else if (overdueCount >= 3) {
      badge = isEnglish ? 'Needs Care' : '要確認';
      message = isEnglish
          ? '$overdueCount overdue tasks need attention'
          : '期限を過ぎたお手入れが$overdueCount件あります';
    } else if (overdueCount > 0) {
      badge = isEnglish ? 'Good' : '良好';
      message = isEnglish
          ? (overdueCount == 1
              ? 'Complete 1 overdue task to stay right on track'
              : 'Complete $overdueCount overdue tasks to stay right on track')
          : '期限超過$overdueCount件を済ませるとスッキリ整います';
    } else {
      badge = isEnglish ? 'Good' : '良好';
      message = isEnglish
          ? 'Everything is right on schedule'
          : '予定どおり手入れできています';
    }

    final prevMonthDate = DateTime(today.year, today.month - 1, 1);
    var thisMonthCostYen = 0;
    var thisMonthCostCount = 0;
    var lastMonthCostYen = 0;

    for (final log in logs) {
      final dt = parseIsoDate(log.doneDateIso);
      if (dt == null) continue;
      if (dt.year == today.year && dt.month == today.month) {
        thisMonthCostYen += log.costYen;
        if (log.costYen > 0) thisMonthCostCount++;
      } else if (dt.year == prevMonthDate.year &&
          dt.month == prevMonthDate.month) {
        lastMonthCostYen += log.costYen;
      }
    }

    return HomeConditionSummary(
      thisWeekCount: thisWeekCount,
      thisMonthCount: thisMonthCount,
      overdueCount: overdueCount,
      conditionBadge: badge,
      conditionMessage: message,
      thisMonthCostYen: thisMonthCostYen,
      thisMonthCostCount: thisMonthCostCount,
      lastMonthCostDiffYen: thisMonthCostYen - lastMonthCostYen,
    );
  }

  static AnnualCostSummary computeAnnualCost({
    required List<MaintenanceLog> logs,
    required int year,
  }) {
    final totals = <CostCategory, int>{
      for (final c in CostCategory.values) c: 0,
    };
    var totalYen = 0;
    var logCount = 0;

    for (final log in logs) {
      final dt = parseIsoDate(log.doneDateIso);
      if (dt == null || dt.year != year) continue;
      totals[log.costCategory] = (totals[log.costCategory] ?? 0) + log.costYen;
      totalYen += log.costYen;
      logCount++;
    }

    final categories = <CategoryCostBreakdown>[];
    for (final c in CostCategory.values) {
      final amt = totals[c] ?? 0;
      final ratio = totalYen > 0 ? amt / totalYen : 0.0;
      final pct = totalYen > 0 ? (ratio * 100).round() : 0;
      categories.add(
        CategoryCostBreakdown(
          category: c,
          amountYen: amt,
          sharePercent: pct,
          shareRatio: ratio,
        ),
      );
    }

    return AnnualCostSummary(
      year: year,
      totalYen: totalYen,
      logCount: logCount,
      categories: categories,
    );
  }

  static String formatYen(int amount) => formatCurrency(amount, isEnglish: false);

  static String formatCurrency(int amount, {bool isEnglish = false}) {
    final abs = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < abs.length; i++) {
      if (i > 0 && (abs.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(abs[i]);
    }
    final symbol = isEnglish ? '\$' : '¥';
    final prefix = amount < 0 ? '-$symbol' : symbol;
    return '$prefix$buf';
  }
}
