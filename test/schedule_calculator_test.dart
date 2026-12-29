import 'package:flutter_test/flutter_test.dart';
import 'package:iemaint_note/models/maintenance_item.dart';
import 'package:iemaint_note/services/schedule_calculator.dart';

void main() {
  group('ScheduleCalculator date math', () {
    test('addMonthsClamped handles month-end and leap years', () {
      expect(
        ScheduleCalculator.formatIsoDate(
          ScheduleCalculator.addMonthsClamped(DateTime(2026, 1, 31), 1),
        ),
        '2026-02-28',
      );
      expect(
        ScheduleCalculator.formatIsoDate(
          ScheduleCalculator.addMonthsClamped(DateTime(2028, 1, 31), 1),
        ),
        '2028-02-29',
      );
      expect(
        ScheduleCalculator.formatIsoDate(
          ScheduleCalculator.addCycle(
            DateTime(2026, 12, 20),
            2,
            CycleUnit.weeks,
          ),
        ),
        '2027-01-03',
      );
    });

    test('parseIsoDate rejects invalid calendar dates', () {
      expect(ScheduleCalculator.parseIsoDate('2026-02-30'), isNull);
      expect(ScheduleCalculator.parseIsoDate(''), isNull);
      expect(
        ScheduleCalculator.parseIsoDate('2027/01/03'),
        DateTime(2027, 1, 3),
      );
    });
  });

  group('ScheduleCalculator status & summaries (ja & en)', () {
    final today = DateTime(2026, 12, 28);

    const overdue = MaintenanceItem(
      id: 'a',
      name: 'エアコンフィルター',
      roomId: 'hvac',
      cycleValue: 2,
      cycleUnit: CycleUnit.weeks,
      nextDueIso: '2026-12-26',
      createdAtIso: '2026-12-01T00:00:00Z',
    );
    const dueSoon = MaintenanceItem(
      id: 'b',
      name: '浄水カートリッジ',
      roomId: 'kitchen',
      cycleValue: 4,
      cycleUnit: CycleUnit.months,
      nextDueIso: '2026-12-31',
      createdAtIso: '2026-08-31T00:00:00Z',
    );
    const healthy = MaintenanceItem(
      id: 'c',
      name: '非常水チェック',
      roomId: 'disaster',
      cycleValue: 1,
      cycleUnit: CycleUnit.years,
      nextDueIso: '2027-01-15',
      createdAtIso: '2026-01-15T00:00:00Z',
    );

    test('classifies overdue, due soon, and healthy items properly in Japanese',
        () {
      final stOver = ScheduleCalculator.evaluateItem(overdue, now: today);
      expect(stOver.urgency, MaintenanceUrgency.overdue);
      expect(stOver.remainingDays, -2);
      expect(stOver.progress, 1.0);
      expect(stOver.statusLabel, '期限超過（2日遅れ）');

      final stSoon = ScheduleCalculator.evaluateItem(dueSoon, now: today);
      expect(stSoon.urgency, MaintenanceUrgency.dueSoon);
      expect(stSoon.remainingDays, 3);
      expect(stSoon.statusLabel, 'あと3日・もうすぐ');

      final stHealthy = ScheduleCalculator.evaluateItem(healthy, now: today);
      expect(stHealthy.urgency, MaintenanceUrgency.healthy);
      expect(stHealthy.remainingDays, 18);
      expect(stHealthy.statusLabel, 'あと18日・余裕あり');

      final summary = ScheduleCalculator.computeHomeSummary(
        items: [overdue, dueSoon, healthy],
        logs: const [
          MaintenanceLog(
            id: 'l1',
            doneDateIso: '2026-12-10',
            title: 'フィルター',
            costYen: 2480,
            costCategory: CostCategory.consumable,
            createdAtIso: '2026-12-10T00:00:00Z',
          ),
          MaintenanceLog(
            id: 'l2',
            doneDateIso: '2026-11-10',
            title: '洗剤',
            costYen: 1000,
            costCategory: CostCategory.cleaning,
            createdAtIso: '2026-11-10T00:00:00Z',
          ),
        ],
        now: today,
      );
      expect(summary.overdueCount, 1);
      expect(summary.thisWeekCount, 2);
      expect(summary.thisMonthCount, 3);
      expect(summary.thisMonthCostYen, 2480);
      expect(summary.thisMonthCostCount, 1);
      expect(summary.lastMonthCostDiffYen, 1480);
    });

    test('formats statuses, dates, warranty, and currency cleanly in English',
        () {
      final stOver = ScheduleCalculator.evaluateItem(
        overdue,
        now: today,
        isEnglish: true,
      );
      expect(stOver.statusLabel, 'Overdue (2 days late)');
      expect(stOver.shortStatusLabel, 'Overdue');

      final stSoon = ScheduleCalculator.evaluateItem(
        dueSoon,
        now: today,
        isEnglish: true,
      );
      expect(stSoon.statusLabel, 'In 3 days · Due soon');
      expect(stSoon.shortStatusLabel, 'Soon (3d left)');

      final stHealthy = ScheduleCalculator.evaluateItem(
        healthy,
        now: today,
        isEnglish: true,
      );
      expect(stHealthy.statusLabel, 'In 18 days · On track');
      expect(stHealthy.shortStatusLabel, 'On track (18d)');

      final summary = ScheduleCalculator.computeHomeSummary(
        items: [overdue, dueSoon, healthy],
        logs: const [],
        now: today,
        isEnglish: true,
      );
      expect(summary.conditionBadge, 'Good');
      expect(summary.conditionMessage, contains('1 overdue task'));

      expect(
        ScheduleCalculator.warrantyRemainingLabel(
          '2027-01-10',
          now: today,
          isEnglish: true,
        ),
        'Warranty ends: Jan 10, 2027 (13 days left)',
      );
      expect(
        ScheduleCalculator.formatCurrency(1250, isEnglish: true),
        '\$1,250',
      );
      expect(
        ScheduleCalculator.formatCurrency(-45, isEnglish: true),
        '-\$45',
      );
      expect(
        ScheduleCalculator.formatDisplayDate(today, isEnglish: true),
        'Dec 28, 2026',
      );
      expect(
        ScheduleCalculator.formatMonthYear(today, isEnglish: true),
        'December 2026',
      );
      expect(
        ScheduleCalculator.formatMonthDayWeekday(today, isEnglish: true),
        'Mon, Dec 28',
      );
    });

    test('computes annual cost breakdown accurately', () {
      final annual = ScheduleCalculator.computeAnnualCost(
        year: 2026,
        logs: const [
          MaintenanceLog(
            id: '1',
            doneDateIso: '2026-03-01',
            title: 'フィルター',
            costYen: 6000,
            costCategory: CostCategory.consumable,
            createdAtIso: '2026-03-01T00:00:00Z',
          ),
          MaintenanceLog(
            id: '2',
            doneDateIso: '2026-09-01',
            title: '備蓄水',
            costYen: 4000,
            costCategory: CostCategory.disasterStock,
            createdAtIso: '2026-09-01T00:00:00Z',
          ),
          MaintenanceLog(
            id: '3',
            doneDateIso: '2025-12-31',
            title: '前年分',
            costYen: 9999,
            costCategory: CostCategory.repair,
            createdAtIso: '2025-12-31T00:00:00Z',
          ),
        ],
      );
      expect(annual.totalYen, 10000);
      expect(annual.logCount, 2);
      expect(annual.categories.first.sharePercent, 60);
      expect(annual.categories[1].sharePercent, 40);
      expect(ScheduleCalculator.formatYen(42680), '¥42,680');
      expect(ScheduleCalculator.formatYen(-1200), '-¥1,200');
    });
  });
}
