import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iemaint_note/main.dart';
import 'package:iemaint_note/models/maintenance_item.dart';
import 'package:iemaint_note/screens/settings_screen.dart';
import 'package:iemaint_note/services/maintenance_store.dart';
import 'package:iemaint_note/services/pro_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('all 4 tabs, item detail, add preset sheet, and CSV-only settings render', (
    tester,
  ) async {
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
      IeMaintNoteApp(store: store, pro: pro, enableAds: false),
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

    // 5. Settings tab (CSV-only, NO JSON, NO 家族共有)
    await tester.tap(find.text('設定'));
    await tester.pumpAndSettle();
    expect(find.text('リマインド通知'), findsOneWidget);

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
}
