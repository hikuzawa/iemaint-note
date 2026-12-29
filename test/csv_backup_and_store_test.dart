import 'package:flutter_test/flutter_test.dart';
import 'package:iemaint_note/data/preset_catalog.dart';
import 'package:iemaint_note/models/maintenance_item.dart';
import 'package:iemaint_note/services/csv_backup_service.dart';
import 'package:iemaint_note/services/ec_link_service.dart';
import 'package:iemaint_note/services/maintenance_store.dart';
import 'package:iemaint_note/services/pro_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _jpRegex = RegExp(r'[\u3040-\u309F\u30A0-\u30FF\u4E00-\u9FFF]');

void main() {
  test(
      'MaintenanceStore handles presets, completion auto-schedule, and CSV round-trip',
      () async {
    SharedPreferences.setMockInitialValues({});
    final store = MaintenanceStore(enablePlatformSideEffects: false);
    await store.init();

    final defaults =
        kMaintenancePresets.where((p) => p.defaultSelected).toList();
    final added = await store.addPresets(defaults, now: DateTime(2026, 12, 28));
    expect(added, 4);
    expect(store.items.length, 4);

    // Add detailed item with model & consumable memo
    await store.addItem(
      const MaintenanceItem(
        id: 'ac_1',
        name: 'リビング エアコン',
        roomId: 'hvac',
        cycleValue: 2,
        cycleUnit: CycleUnit.weeks,
        nextDueIso: '2027-01-03',
        manufacturer: 'パナソニック',
        modelNumber: 'CS-X403D2-W',
        consumableModel: 'CZ-SAF14（空気清浄フィルター）',
        warrantyEndIso: '2029-06-30',
        memo: 'メモ, "引用符あり"',
        createdAtIso: '2026-12-20T00:00:00Z',
      ),
    );

    final updated = await store.completeMaintenance(
      itemId: 'ac_1',
      doneDate: DateTime(2027, 1, 3),
      title: '空気清浄フィルター交換',
      costYen: 2480,
      costCategory: CostCategory.consumable,
      memo: 'CZ-SAF14 を交換',
    );
    expect(updated, isNotNull);
    expect(updated!.lastDoneIso, '2027-01-03');
    expect(updated.nextDueIso, '2027-01-17');
    expect(store.logs.length, 1);

    // Export CSV (UTF-8 BOM + Japanese headers)
    final csv = store.exportCsv();
    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv, contains('種別,ID,アイテムID'));
    expect(csv, contains('CS-X403D2-W'));
    expect(csv, contains('CZ-SAF14'));

    // Restore into a fresh store
    SharedPreferences.setMockInitialValues({});
    final restored = MaintenanceStore(enablePlatformSideEffects: false);
    await restored.init();
    final parsed = await restored.importCsv(csv);
    expect(parsed.items.length, 5);
    expect(parsed.logs.length, 1);

    final restoredAc = restored.itemById('ac_1');
    expect(restoredAc, isNotNull);
    expect(restoredAc!.memo, 'メモ, "引用符あり"');
    expect(restoredAc.nextDueIso, '2027-01-17');
    expect(restored.logs.first.costYen, 2480);
  });

  test('English presets and English CSV export/restore contain zero Japanese',
      () async {
    for (final preset in kMaintenancePresets) {
      expect(_jpRegex.hasMatch(preset.nameEn), isFalse, reason: preset.key);
      expect(
        _jpRegex.hasMatch(preset.searchKeywordEn),
        isFalse,
        reason: preset.key,
      );
      expect(_jpRegex.hasMatch(preset.memoEn), isFalse, reason: preset.key);
      expect(preset.nameEn.trim().isNotEmpty, isTrue);
    }

    SharedPreferences.setMockInitialValues({});
    final store = MaintenanceStore(enablePlatformSideEffects: false);
    await store.init();

    final defaults =
        kMaintenancePresets.where((p) => p.defaultSelected).toList();
    final added = await store.addPresets(
      defaults,
      now: DateTime(2026, 12, 28),
      isEnglish: true,
    );
    expect(added, 4);
    expect(store.items.first.name, 'HVAC / AC Filter');

    final csvEn = store.exportCsv(isEnglish: true);
    expect(csvEn.startsWith('\uFEFF'), isTrue);
    expect(csvEn, contains('Type,ID,Item ID,Name'));
    expect(csvEn, contains('Item,'));
    expect(_jpRegex.hasMatch(csvEn), isFalse);

    // Restore English CSV into a fresh store
    SharedPreferences.setMockInitialValues({});
    final restored = MaintenanceStore(enablePlatformSideEffects: false);
    await restored.init();
    final parsed = await restored.importCsv(csvEn);
    expect(parsed.items.length, 4);
    expect(parsed.items.first.name, 'HVAC / AC Filter');
  });

  test('CsvBackupService throws friendly error on empty input', () {
    expect(
      () => CsvBackupService.parseCsv('   '),
      throwsA(isA<FormatException>()),
    );
  });

  test('EcLinkService builds JP and US search URIs accurately', () {
    const item = MaintenanceItem(
      id: 'i1',
      name: 'リビング エアコン',
      roomId: 'hvac',
      cycleValue: 2,
      cycleUnit: CycleUnit.weeks,
      nextDueIso: '2027-01-03',
      consumableModel: 'CZ-SAF14（空気清浄フィルター）',
      createdAtIso: '2026-12-20T00:00:00Z',
    );

    expect(EcLinkService.buildSearchQuery(item), 'CZ-SAF14');
    final amazonNoTag =
        EcLinkService.buildAmazonSearchUri(item, associateTag: '');
    expect(amazonNoTag.host, 'www.amazon.co.jp');
    expect(amazonNoTag.queryParameters['k'], 'CZ-SAF14');
    expect(amazonNoTag.queryParameters.containsKey('tag'), isFalse);

    final amazonTagged = EcLinkService.buildAmazonSearchUri(
      item,
      associateTag: 'iemaint-22',
    );
    expect(amazonTagged.queryParameters['tag'], 'iemaint-22');

    final rakuten = EcLinkService.buildRakutenSearchUri(item);
    expect(rakuten.host, 'search.rakuten.co.jp');
    expect(rakuten.path, contains('CZ-SAF14'));

    // English mode routes to amazon.com with clean English fallback query
    const enItem = MaintenanceItem(
      id: 'i2',
      name: 'HVAC / AC Filter',
      roomId: 'hvac',
      cycleValue: 2,
      cycleUnit: CycleUnit.weeks,
      nextDueIso: '2027-01-03',
      manufacturer: 'Carrier',
      modelNumber: 'MERV11-1625',
      createdAtIso: '2026-12-20T00:00:00Z',
    );
    final amazonUs = EcLinkService.buildAmazonSearchUri(
      enItem,
      isEnglish: true,
    );
    expect(amazonUs.host, 'www.amazon.com');
    expect(amazonUs.queryParameters['k'], 'Carrier MERV11-1625 replacement');
    expect(_jpRegex.hasMatch(amazonUs.toString()), isFalse);
  });

  test('ProController exposes localized fallback prices', () {
    final pro = ProController(enableStoreListener: false);
    expect(pro.priceLabelFor(isEnglish: false), '¥600');
    expect(pro.priceLabelFor(isEnglish: true), '\$3.99');
  });
}
