import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iemaint_note/main.dart';
import 'package:iemaint_note/models/maintenance_item.dart';
import 'package:iemaint_note/screens/settings_screen.dart';
import 'package:iemaint_note/services/maintenance_store.dart';
import 'package:iemaint_note/services/pro_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _japanesePattern = RegExp(r'[\u3040-\u309F\u30A0-\u30FF\u4E00-\u9FFF]');

void _expectNoJapaneseText(WidgetTester tester, {required String contextLabel}) {
  for (final element in tester.allElements) {
    final widget = element.widget;
    if (widget is Text) {
      final text = widget.data ?? widget.textSpan?.toPlainText() ?? '';
      expect(
        _japanesePattern.hasMatch(text),
        isFalse,
        reason: 'Japanese text leaked in English mode ($contextLabel): "$text"',
      );
    }
  }
}

void main() {
  testWidgets(
      'Japanese locale: all 4 tabs, item detail, add preset sheet, and CSV-only settings render',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = MaintenanceStore(enablePlatformSideEffects: false);
    final pro = ProController(enableStoreListener: false);
    await store.init();
    await pro.init();

    await store.addItem(
      const MaintenanceItem(
        id: 'ac1',
        name: 'リビング エアコンフィルター',
        roomId: 'hvac',
        cycleValue: 2,
        cycleUnit: CycleUnit.weeks,
        nextDueIso: '2026-12-26',
        manufacturer: 'パナソニック (Panasonic)',
        modelNumber: 'CS-X403D2-W',
        consumableModel: 'CZ-SAF14（空気清浄フィルター）',
        warrantyEndIso: '2029-06-30',
        createdAtIso: '2026-12-10T00:00:00Z',
      ),
    );

    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      IeMaintNoteApp(
        store: store,
        pro: pro,
        enableAds: false,
        locale: const Locale('ja'),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Home screen
    expect(find.text('家メンテノート'), findsOneWidget);
    expect(find.text('住まいのコンディション'), findsOneWidget);
    expect(find.text('リビング エアコンフィルター'), findsOneWidget);

    // 2. Detail screen pushed from Home
    await tester.tap(find.text('リビング エアコンフィルター'));
    await tester.pumpAndSettle();
    expect(find.text('アイテム詳細'), findsOneWidget);
    expect(find.text('CS-X403D2-W'), findsOneWidget);
    expect(find.text('Amazonで探す'), findsOneWidget);
    expect(find.text('楽天で探す'), findsOneWidget);
    await tester.tap(find.text('戻る'));
    await tester.pumpAndSettle();

    // 3. Rooms tab
    await tester.tap(find.text('場所別'));
    await tester.pumpAndSettle();
    expect(find.text('場所・カテゴリ別'), findsOneWidget);
    expect(find.text('すべて'), findsOneWidget);

    // 4. Cost & Calendar tab
    await tester.tap(find.text('コスト'));
    await tester.pumpAndSettle();
    expect(find.text('維持費・予定'), findsOneWidget);
    expect(find.text('消耗品・フィルター'), findsOneWidget);

    // 5. Settings tab (CSV-only, Pro ¥600 fallback, language selector)
    await tester.tap(find.text('設定'));
    await tester.pumpAndSettle();
    expect(find.text('リマインド通知'), findsOneWidget);
    expect(find.text('買い切り ¥600'), findsOneWidget);

    final settingsScrollable = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('CSVでバックアップを書き出す'),
      300,
      scrollable: settingsScrollable,
    );
    expect(find.text('CSVでバックアップを書き出す'), findsOneWidget);
    expect(find.text('CSVからデータを復元する'), findsOneWidget);
    expect(find.textContaining('JSON'), findsNothing);
    expect(find.textContaining('家族共有'), findsNothing);

    // 6. Preset quick-add sheet from Home FAB
    await tester.tap(find.text('ホーム'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('追加'));
    await tester.pumpAndSettle();
    expect(find.text('メンテ項目を追加'), findsOneWidget);
    expect(find.text('定番プリセット'), findsOneWidget);
    expect(find.text('カスタムで追加'), findsOneWidget);
    await tester.tap(find.text('選択した4件をまとめて登録'));
    await tester.pumpAndSettle();
    expect(store.items.length, 5);
  });

  testWidgets(
      'English locale: all screens, presets, detail, costs, and settings render with zero Japanese characters',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = MaintenanceStore(enablePlatformSideEffects: false);
    final pro = ProController(enableStoreListener: false);
    await store.init();
    await pro.init();

    await store.addItem(
      const MaintenanceItem(
        id: 'hvac1',
        name: 'Living Room HVAC Filter',
        roomId: 'hvac',
        cycleValue: 2,
        cycleUnit: CycleUnit.weeks,
        nextDueIso: '2026-12-26',
        manufacturer: 'Carrier',
        modelNumber: 'MERV11-1625',
        consumableModel: '16x25x1 Air Filter',
        warrantyEndIso: '2029-06-30',
        createdAtIso: '2026-12-10T00:00:00Z',
      ),
    );

    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      IeMaintNoteApp(
        store: store,
        pro: pro,
        enableAds: false,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Home screen
    expect(find.text('HomeCare Note'), findsOneWidget);
    expect(find.text('Home Condition'), findsOneWidget);
    expect(find.text('Living Room HVAC Filter'), findsOneWidget);
    _expectNoJapaneseText(tester, contextLabel: 'Home');

    // 2. Complete sheet from Home
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Log Completion'), findsOneWidget);
    _expectNoJapaneseText(tester, contextLabel: 'CompleteMaintenanceSheet');
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 3. Detail screen (Amazon.com only, no Rakuten)
    await tester.tap(find.text('Living Room HVAC Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Item Details'), findsOneWidget);
    expect(find.text('MERV11-1625'), findsOneWidget);
    expect(find.text('Search on Amazon'), findsOneWidget);
    expect(find.textContaining('Rakuten'), findsNothing);
    _expectNoJapaneseText(tester, contextLabel: 'ItemDetailScreen');
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    // 4. Rooms tab
    await tester.tap(find.text('Rooms'));
    await tester.pumpAndSettle();
    expect(find.text('Rooms & Areas'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('HVAC'), findsWidgets);
    _expectNoJapaneseText(tester, contextLabel: 'RoomsScreen');

    // 5. Costs & Calendar tab (dollar formatting)
    await tester.tap(find.text('Costs'));
    await tester.pumpAndSettle();
    expect(find.text('Costs & Calendar'), findsOneWidget);
    expect(find.text('Consumables & Filters'), findsOneWidget);
    expect(find.text('\$0'), findsWidgets);
    _expectNoJapaneseText(tester, contextLabel: 'CostCalendarScreen');

    // 6. Settings tab (Pro $3.99 fallback, Language selector, CSV backup)
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('One-time \$3.99'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('System Default'), findsOneWidget);
    _expectNoJapaneseText(tester, contextLabel: 'SettingsScreen-top');

    final settingsScrollable = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Export CSV Backup'),
      300,
      scrollable: settingsScrollable,
    );
    expect(find.text('Export CSV Backup'), findsOneWidget);
    expect(find.text('Restore from CSV'), findsOneWidget);
    _expectNoJapaneseText(tester, contextLabel: 'SettingsScreen-bottom');

    // 7. Preset quick-add sheet & Custom tab from Home FAB
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Add Maintenance Item'), findsOneWidget);
    expect(find.text('HVAC / AC Filter'), findsOneWidget);
    expect(find.text('Range Hood Filter'), findsOneWidget);
    _expectNoJapaneseText(tester, contextLabel: 'AddItemSheet-Presets');

    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    _expectNoJapaneseText(tester, contextLabel: 'AddItemSheet-Custom');

    await tester.tap(find.text('Presets'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add 4 Selected Items'));
    await tester.pumpAndSettle();
    expect(store.items.length, 5);
    expect(
      store.items.any((i) => i.name == 'HVAC / AC Filter'),
      isTrue,
    );
    _expectNoJapaneseText(tester, contextLabel: 'Home-AfterAddPresets');
  });

  testWidgets('Settings language override switches between English and Japanese',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = MaintenanceStore(enablePlatformSideEffects: false);
    final pro = ProController(enableStoreListener: false);
    await store.init();
    await pro.init();
    await store.updateSettings(
      store.settings.copyWith(language: AppLanguage.en),
    );

    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      IeMaintNoteApp(store: store, pro: pro, enableAds: false),
    );
    await tester.pumpAndSettle();
    expect(find.text('HomeCare Note'), findsOneWidget);

    await store.updateSettings(
      store.settings.copyWith(language: AppLanguage.ja),
    );
    await tester.pumpAndSettle();
    expect(find.text('家メンテノート'), findsOneWidget);
  });
}
