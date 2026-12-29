import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/maintenance_item.dart';
import '../services/csv_backup_service.dart';
import '../services/pro_controller.dart';
import '../services/schedule_calculator.dart';

/// Typed bilingual (ja / en) localization for HomeCare Note / 家メンテノート.
class AppL10n {
  const AppL10n(this.locale);

  final Locale locale;

  bool get isJa => locale.languageCode == 'ja';
  bool get isEn => !isJa;

  static const List<Locale> supportedLocales = [
    Locale('ja'),
    Locale('en'),
  ];

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n) ??
        const AppL10n(Locale('en'));
  }

  static Locale resolveLocale(Locale? deviceLocale, Iterable<Locale> supported) {
    if (deviceLocale != null && deviceLocale.languageCode == 'ja') {
      return const Locale('ja');
    }
    return const Locale('en');
  }

  static Locale? localeOverrideFor(AppLanguage language) {
    return switch (language) {
      AppLanguage.system => null,
      AppLanguage.ja => const Locale('ja'),
      AppLanguage.en => const Locale('en'),
    };
  }

  // ---------------------------------------------------------------------------
  // App & Navigation
  // ---------------------------------------------------------------------------

  String get appName => isEn ? 'HomeCare Note' : '家メンテノート';
  String get appSubtitle => isEn ? 'Home Maintenance Notebook' : '住まいのホームケア手帳';
  String get navHome => isEn ? 'Home' : 'ホーム';
  String get navRooms => isEn ? 'Rooms' : '場所別';
  String get navCosts => isEn ? 'Costs' : 'コスト';
  String get navSettings => isEn ? 'Settings' : '設定';
  String get fabAdd => isEn ? 'Add' : '追加';

  // ---------------------------------------------------------------------------
  // Common Buttons & Words
  // ---------------------------------------------------------------------------

  String get back => isEn ? 'Back' : '戻る';
  String get edit => isEn ? 'Edit' : '編集';
  String get delete => isEn ? 'Delete' : '削除';
  String get cancel => isEn ? 'Cancel' : 'キャンセル';
  String get close => isEn ? 'Close' : '閉じる';
  String get save => isEn ? 'Save' : '保存';
  String get saveChanges => isEn ? 'Save Changes' : '変更を保存';
  String get add => isEn ? 'Add' : '追加';
  String get copy => isEn ? 'Copy' : 'コピー';
  String get search => isEn ? 'Search' : '検索';
  String get all => isEn ? 'All' : 'すべて';
  String get notSet => isEn ? 'Not set' : '未設定';
  String get separator => isEn ? ' · ' : '｜';

  // ---------------------------------------------------------------------------
  // Model Labels
  // ---------------------------------------------------------------------------

  String cycleLabel(int value, CycleUnit unit) {
    if (!isEn) return '$value${unit.everyLabel}';
    return switch (unit) {
      CycleUnit.days => value == 1 ? 'Every day' : 'Every $value days',
      CycleUnit.weeks => value == 1 ? 'Every week' : 'Every $value weeks',
      CycleUnit.months => value == 1 ? 'Every month' : 'Every $value months',
      CycleUnit.years => value == 1 ? 'Every year' : 'Every $value years',
    };
  }

  String cycleUnitOptionLabel(CycleUnit unit) {
    if (!isEn) return unit.everyLabel;
    return switch (unit) {
      CycleUnit.days => 'Days',
      CycleUnit.weeks => 'Weeks',
      CycleUnit.months => 'Months',
      CycleUnit.years => 'Years',
    };
  }

  String costCategoryLabel(CostCategory category) {
    if (!isEn) return category.label;
    return switch (category) {
      CostCategory.consumable => 'Consumables & Filters',
      CostCategory.disasterStock => 'Emergency Supplies',
      CostCategory.cleaning => 'Cleaning & Upkeep',
      CostCategory.repair => 'Repairs & Parts',
    };
  }

  String ecPreferenceLabel(EcPreference pref) {
    if (!isEn) return pref.label;
    return switch (pref) {
      EcPreference.both => 'Amazon.com',
      EcPreference.amazon => 'Amazon.com',
      EcPreference.rakuten => 'Amazon.com',
    };
  }

  String roomName(RoomDefinition room) {
    if (isEn && room.isBuiltIn && _isDefaultRoomName(room)) {
      return switch (room.id) {
        'kitchen' => 'Kitchen',
        'bath' => 'Bath & Laundry',
        'living' => 'Living Room',
        'hvac' => 'HVAC & Air',
        'disaster' => 'Safety & Emergency',
        'appliance' => 'Appliances & Warranty',
        _ => room.name,
      };
    }
    return room.name;
  }

  String roomShortName(RoomDefinition room) {
    if (isEn && room.isBuiltIn && _isDefaultRoomName(room)) {
      return switch (room.id) {
        'kitchen' => 'Kitchen',
        'bath' => 'Bath',
        'living' => 'Living',
        'hvac' => 'HVAC',
        'disaster' => 'Safety',
        'appliance' => 'Appliances',
        _ => room.shortName,
      };
    }
    return room.shortName;
  }

  bool _isDefaultRoomName(RoomDefinition room) {
    for (final def in RoomDefinition.kDefaultRooms) {
      if (def.id == room.id) return def.name == room.name;
    }
    return false;
  }

  String itemShortHint(MaintenanceItem item) {
    if (item.consumableModel.trim().isNotEmpty) {
      return isEn
          ? 'Part: ${item.consumableModel.trim()}'
          : '適合: ${item.consumableModel.trim()}';
    }
    if (item.modelNumber.trim().isNotEmpty) {
      return isEn
          ? 'Model: ${item.modelNumber.trim()}'
          : '型番: ${item.modelNumber.trim()}';
    }
    return cycleLabel(item.cycleValue, item.cycleUnit);
  }

  String preReminderLabel(int days) {
    if (!isEn) {
      if (days <= 0) return '当日のみ';
      return '$days日前・当日';
    }
    if (days <= 0) return 'Due date only';
    if (days == 1) return '1 day before & due date';
    return '$days days before & due date';
  }

  String languageValueLabel(AppLanguage language) {
    return switch (language) {
      AppLanguage.system => isEn ? 'System Default' : '端末設定に合わせる',
      AppLanguage.ja => isEn ? 'Japanese' : '日本語',
      AppLanguage.en => 'English',
    };
  }

  String formatCurrency(int amount) =>
      ScheduleCalculator.formatCurrency(amount, isEnglish: isEn);

  String get currencyPrefix => isEn ? '\$ ' : '¥ ';

  // ---------------------------------------------------------------------------
  // Screen 1: Home
  // ---------------------------------------------------------------------------

  String get notificationSettingsTooltip => isEn ? 'Reminder Settings' : '通知設定';
  String get homeConditionTitle => isEn ? 'Home Condition' : '住まいのコンディション';
  String get thisWeekLabel => isEn ? 'This Week' : '今週やること';
  String get thisMonthLabel => isEn ? 'This Month' : '今月';
  String countUnit(int count) => isEn ? (count == 1 ? 'task' : 'tasks') : '件';
  String get upNextSectionTitle => isEn ? 'Up Next & Due' : 'もうすぐ・要対応';
  String get viewAll => isEn ? 'View All' : 'すべて見る';
  String nextDueShort(String date) => isEn ? 'Due $date' : '次回 $date';
  String get doneButton => isEn ? 'Done' : '完了';
  String get monthlyCostTitle => isEn ? 'This Month\'s Home Costs' : '今月の住まい維持費';

  String monthlyCostSubtitle(int count, int diff) {
    final zeroStr = formatCurrency(0);
    final diffText = diff == 0
        ? (isEn ? 'vs last mo ±$zeroStr' : '前月比 ±$zeroStr')
        : (diff > 0
            ? (isEn
                ? 'vs last mo +${formatCurrency(diff)}'
                : '前月比 +${formatCurrency(diff)}')
            : (isEn
                ? 'vs last mo ${formatCurrency(diff)}'
                : '前月比 ${formatCurrency(diff)}'));
    if (isEn) {
      final entryLabel = count == 1 ? '1 entry' : '$count entries';
      return '$entryLabel · $diffText';
    }
    return '$count件・$diffText';
  }

  String get emptyHomeTitle =>
      isEn ? 'Start with Home Care Presets' : 'まずは定番メンテをまとめて登録';
  String get emptyHomeBody => isEn
      ? 'Add essentials like HVAC filters, water filters, smoke detectors, and washer cleaning in one tap. You can customize intervals and model numbers anytime.'
      : 'エアコン掃除・浄水器・洗濯槽・非常水などを1タップで登録できます。周期や型番はあとから調整可能です。';
  String get emptyHomeCta =>
      isEn ? 'Add from Presets' : '定番プリセットから始める';

  // ---------------------------------------------------------------------------
  // Screen 2: Rooms
  // ---------------------------------------------------------------------------

  String get roomsTitle => isEn ? 'Rooms & Areas' : '場所・カテゴリ別';
  String totalItemsBadge(int count) =>
      isEn ? (count == 1 ? '1 item' : '$count items') : '全$count件';
  String get searchHint =>
      isEn ? 'Search by name, model, or brand' : '項目名・型番・メーカーで検索';
  String get noItemsYet =>
      isEn ? 'No maintenance items yet' : 'まだ項目が登録されていません';
  String get noMatchingItems =>
      isEn ? 'No matching items found' : '該当するメンテ項目が見つかりませんでした';
  String get addFromPresets => isEn ? 'Add from Presets' : '定番プリセットから追加';
  String nextDatePrefix(String date) => isEn ? 'Next: $date' : '次回: $date';

  // ---------------------------------------------------------------------------
  // Screen 3: Item Detail
  // ---------------------------------------------------------------------------

  String get itemDetailTitle => isEn ? 'Item Details' : 'アイテム詳細';
  String get itemDeletedMessage =>
      isEn ? 'This item has been deleted.' : 'この項目は削除されました';
  String copiedSnackbar(String label, String value) =>
      isEn ? 'Copied $label: $value' : '$label「$value」をコピーしました';
  String get cannotOpenBrowser =>
      isEn ? 'Could not open external browser' : '外部ブラウザを開けませんでした';
  String get deleteItemMenu => isEn ? 'Delete Item' : 'この項目を削除';
  String get deleteItemDialogTitle =>
      isEn ? 'Delete this item?' : '項目を削除しますか？';
  String deleteItemDialogBody(String name) => isEn
      ? 'Delete "$name" and its attached photos? Past maintenance and cost logs will be kept.'
      : '「$name」と添付写真を削除します。過去の履歴・維持費ログは残ります。';
  String nextScheduleDetail(String date, String cycle) =>
      isEn ? 'Next due: $date ($cycle)' : '次回予定: $date（$cycle）';
  String photosTileTitle(int count) => isEn
      ? 'Warranty & Receipt Photos ($count)'
      : '保証書・領収書写真（$count枚）';
  String get storedOnDeviceBadge => isEn ? 'On-device' : '端末内保存';
  String get modelMemoTitle => isEn ? 'Model & Parts Memo' : '型番・消耗品メモ';
  String get fieldManufacturer => isEn ? 'Brand' : 'メーカー';
  String get fieldModelNumber => isEn ? 'Model No.' : '本体型番';
  String get fieldConsumableModel =>
      isEn ? 'Compatible Filter / Part No.' : '適合消耗品・フィルター型番';
  String get fieldConsumableCopyLabel => isEn ? 'Part No.' : '消耗品型番';
  String get fieldMemo => isEn ? 'Notes' : 'メモ';
  String get reorderSectionLabel =>
      isEn ? 'Reorder Consumables' : '消耗品を再購入する';
  String get searchAmazonEn => 'Search on Amazon';
  String get searchAmazonJa => 'Amazonで探す';
  String get searchRakutenJa => '楽天で探す';
  String get historyTitle => isEn ? 'Maintenance History' : 'メンテナンス履歴';
  String totalLogsBadge(int count) =>
      isEn ? (count == 1 ? '1 log' : '$count logs') : '全$count件';
  String get emptyHistoryMessage => isEn
      ? 'No history yet. Tap the button below to record your first completion.'
      : 'まだ履歴がありません。下のボタンから最初の完了記録を残せます。';
  String get completeActionCta => isEn ? 'Log Completion' : 'メンテ完了を記録する';
  String nextAutoScheduleHint(String date) => isEn
      ? 'Auto-schedules next due date ($date)'
      : 'タップで次回予定日（$date）を自動設定';
  String get photosSheetTitle =>
      isEn ? 'Warranty & Receipt Photos (Local)' : '保証書・領収書写真（端末内保存）';
  String get photosPrivacyNote => isEn
      ? 'Photos are never uploaded and stay exclusively inside this device.'
      : '写真はサーバーへ送信されず、この端末のアプリ領域だけに保存されます。';
  String get takePhoto => isEn ? 'Take Photo' : 'カメラで撮影';
  String get choosePhoto => isEn ? 'Choose Photo' : '写真から選ぶ';
  String get noPhotosYet =>
      isEn ? 'No photos attached yet' : '添付された写真はまだありません';
  String get photoAddError => isEn
      ? 'Could not add photo. Please check camera/photo permissions.'
      : '写真を追加できませんでした。権限をご確認ください';

  // ---------------------------------------------------------------------------
  // Screen 4: Add / Edit Item Sheet
  // ---------------------------------------------------------------------------

  String get editItemTitle => isEn ? 'Edit Item' : 'アイテムを編集';
  String get addItemTitle => isEn ? 'Add Maintenance Item' : 'メンテ項目を追加';
  String get tabPresets => isEn ? 'Presets' : '定番プリセット';
  String get tabCustom => isEn ? 'Custom' : 'カスタムで追加';
  String get presetsIntro => isEn
      ? 'Select common home care tasks to add at once. You can adjust schedules anytime.'
      : 'よく使われる家メンテを選んで一括登録。周期はあとから調整できます。';
  String allPresetsHeader(int total) =>
      isEn ? 'All Presets ($total)' : 'すべての定番（$total件）';
  String popularPresetsHeader(int count) =>
      isEn ? 'Popular Presets ($count)' : 'よく選ばれる定番（$count件）';
  String selectedCountBadge(int count) =>
      isEn ? '$count selected' : '$count件選択中';
  String showMorePresets(int remaining) => isEn
      ? 'Show more presets ($remaining more)'
      : '他の定番プリセットも見る（残り$remaining件）';
  String get selectAtLeastOnePreset =>
      isEn ? 'Select items to add' : '登録する項目を選んでください';
  String addSelectedPresetsCta(int count) => isEn
      ? (count == 1 ? 'Add 1 Selected Item' : 'Add $count Selected Items')
      : '選択した$count件をまとめて登録';
  String addedPresetsSnackbar(int count) => isEn
      ? (count == 1 ? 'Added 1 maintenance item' : 'Added $count maintenance items')
      : '$count件のメンテ項目を登録しました';
  String get saveItemChangesCta => isEn ? 'Save Changes' : '変更を保存する';
  String get addCustomItemCta => isEn ? 'Add This Item' : 'この項目を登録する';
  String get enterNameError => isEn ? 'Please enter an item name' : '項目名を入力してください';
  String get formNameLabel => isEn ? 'Item Name *' : '項目名 *';
  String get formNameHint =>
      isEn ? 'e.g. Living Room AC Filter' : '例: リビング エアコンフィルター';
  String get formRoomLabel => isEn ? 'Room / Area' : '場所・カテゴリ';
  String get formCycleLabel => isEn ? 'Interval' : '周期';
  String get formUnitLabel => isEn ? 'Unit' : '単位';
  String get formNextDueLabel => isEn ? 'Next Due Date' : '次回予定日';
  String get formModelSection =>
      isEn ? 'Model & Warranty Info (Optional)' : '型番・保証メモ（任意）';
  String get formManufacturerHint =>
      isEn ? 'e.g. Carrier, Bosch, Panasonic' : '例: パナソニック (Panasonic)';
  String get formModelHint => isEn ? 'e.g. MERV11-1625' : '例: CS-X403D2-W';
  String get formConsumableHint =>
      isEn ? 'e.g. 16x25x1 Air Filter' : '例: CZ-SAF14（空気清浄フィルター）';
  String get formWarrantyEndLabel =>
      isEn ? 'Warranty End Date (Optional)' : '保証終了日（任意）';
  String get formCostCategoryLabel =>
      isEn ? 'Default Cost Category' : '標準の費用カテゴリ';
  String get formMemoHint => isEn
      ? 'e.g. Check drain pan and spare filter shelf'
      : '例: お掃除ロボ付き／ダストボックスは手動確認';

  // ---------------------------------------------------------------------------
  // Screen 5: Cost & Calendar
  // ---------------------------------------------------------------------------

  String get costsTitle => isEn ? 'Costs & Calendar' : '維持費・予定';
  String yearLabel(int year) => isEn ? '$year' : '$year年';
  String annualCostTotalTitle(int year) =>
      isEn ? '$year Total Home Costs' : '$year年 維持費合計';
  String totalEntriesBadge(int count) =>
      isEn ? (count == 1 ? '1 entry' : '$count entries') : '全$count件';
  String get addStandaloneExpenseCta =>
      isEn ? 'Add Expense / Maintenance Log' : '修理費・消耗品コストを記録する';
  String yearLogsTitle(int year) => isEn ? '$year Logs' : '$year年の記録';
  String shortCount(int count) => isEn ? '$count' : '$count件';
  String get emptyYearLogsMessage => isEn
      ? 'No logs for this year yet. Complete a task or tap the button above to record one.'
      : 'この年の記録はまだありません。メンテ完了ボタンや上のボタンから記録できます。';
  List<String> weekdays({required bool sundayFirst}) {
    if (!isEn) {
      return sundayFirst
          ? const ['日', '月', '火', '水', '木', '金', '土']
          : const ['月', '火', '水', '木', '金', '土', '日'];
    }
    return sundayFirst
        ? const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
        : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  }

  String agendaNoEvents(String dateHeader) =>
      isEn ? '$dateHeader · No tasks or logs' : '$dateHeader 予定・記録なし';
  String agendaDueItem(String dateHeader, String name) =>
      isEn ? '$dateHeader · Due: $name' : '$dateHeader 予定：$name';
  String agendaLogItem(String dateHeader, String title, String cost) =>
      isEn ? '$dateHeader · Logged: $title ($cost)' : '$dateHeader 記録：$title（$cost）';

  // ---------------------------------------------------------------------------
  // Complete Maintenance / Expense Sheet
  // ---------------------------------------------------------------------------

  String get editLogTitle => isEn ? 'Edit Log' : '履歴を編集';
  String get logCompletionTitle => isEn ? 'Log Completion' : 'メンテ完了を記録';
  String get addExpenseLogTitle => isEn ? 'Add Expense / Log' : '維持費・履歴を追加';
  String nextDuePreviewBanner(String date, String cycle) => isEn
      ? 'Next due date will be set to $date ($cycle)'
      : '次回予定日を $date（$cycle）に自動設定します';
  String get doneDateLabel => isEn ? 'Date Completed' : '実施日';
  String get logTitleLabel => isEn ? 'Description' : '内容';
  String get logTitleHint =>
      isEn ? 'e.g. Replaced HEPA filter' : '例: 空気清浄フィルター交換';
  String get enterLogTitleError =>
      isEn ? 'Please enter a description' : '内容を入力してください';
  String get costInputLabel => isEn ? 'Cost (Optional)' : '費用（円・任意）';
  String get costCategoryTitle => isEn ? 'Cost Category' : '費用カテゴリ';
  String get memoOptionalLabel => isEn ? 'Notes (Optional)' : 'メモ（任意）';
  String get logMemoHint =>
      isEn ? 'e.g. Light dust, check brush next time' : '例: ホコリ少なめ、次回はブラシ掃除も';
  String get recordButton => isEn ? 'Save Log' : '記録する';

  // ---------------------------------------------------------------------------
  // Screen 6: Settings
  // ---------------------------------------------------------------------------

  String get settingsTitle => isEn ? 'Settings' : '設定';
  String get settingsSubtitle =>
      isEn ? 'Preferences & Data Management' : 'アプリの設定・データ管理';
  String get proTitle => isEn ? 'HomeCare Note Pro' : '家メンテノート Pro';
  String get proUnlockedBadge => isEn ? 'Unlocked' : '購入済み';
  String proOneTimeBadge(String price) =>
      isEn ? 'One-time $price' : '買い切り $price';
  String get proCardSubtitle => isEn
      ? 'Remove banner ads permanently & unlock CSV backup export'
      : 'バナー広告を非表示・CSVバックアップに対応';
  String get proViewBenefitsCta => isEn ? 'View Pro Benefits' : 'Pro特典を確認する';
  String get processingLabel => isEn ? 'Processing...' : '処理中...';
  String get proUpgradeCta => isEn ? 'View Pro Plan' : 'Proプランを見る';
  String get restorePurchases => isEn ? 'Restore Purchases' : '購入履歴を復元';
  String proDialogTitleUnlocked() =>
      isEn ? 'HomeCare Note Pro (Unlocked)' : '家メンテノート Pro（購入済み）';
  String proDialogTitleLocked(String price) =>
      isEn ? 'HomeCare Note Pro (One-time $price)' : '家メンテノート Pro（買い切り $price）';
  String get proDialogNoSub => isEn
      ? 'One-time purchase — no subscription, yours forever.'
      : '月額課金なし・一度の購入でずっと使えます。';
  String get proBenefitNoAds =>
      isEn ? '• Permanently remove banner ads' : '・バナー広告を永久に非表示';
  String get proBenefitCsv =>
      isEn ? '• Export CSV backups anytime' : '・CSVでバックアップを書き出し';
  String get proFreeNote => isEn
      ? 'Note: Maintenance tracking, model memos, local photos, calendar, cost charts, and CSV restore remain free with no limits.'
      : '※すべての記録・型番メモ・写真保存・カレンダー・維持費グラフ・CSV復元は無料のまま使えます。';
  String proBuyCta(String price) => isEn ? 'Buy for $price' : '$priceで購入';

  String proStatusMessage(ProStatusCode code) {
    return switch (code) {
      ProStatusCode.verifyFailed => isEn
          ? 'Could not verify purchase status. Please try again later.'
          : '購入状態の確認に失敗しました。時間をおいて再度お試しください。',
      ProStatusCode.storeUnavailable => isEn
          ? 'Store unavailable. Please try on a real device or TestFlight.'
          : 'ストアに接続できませんでした。実機またはTestFlightでお試しください。',
      ProStatusCode.productNotFound => isEn
          ? 'Could not load product info from the App Store. Please check your connection.'
          : 'App Store から商品情報を取得できませんでした。通信状況をご確認ください。',
      ProStatusCode.purchaseStartFailed => isEn
          ? 'Could not start purchase. Please try again.'
          : '購入手続きを開始できませんでした。再度お試しください。',
      ProStatusCode.restoreUnavailable => isEn
          ? 'Restore Purchases requires an active App Store connection.'
          : '購入履歴の復元は App Store 接続環境で利用できます。',
      ProStatusCode.restored => isEn ? 'Pro plan restored.' : 'Pro版を復元しました。',
      ProStatusCode.noPurchaseFound => isEn
          ? 'No previous purchases found to restore.'
          : '復元対象の購入履歴が見つかりませんでした。',
      ProStatusCode.restoreFailed =>
          isEn ? 'Failed to restore purchases.' : '購入の復元に失敗しました。',
      ProStatusCode.restoredThanks => isEn
          ? 'Pro plan restored. Thank you!'
          : 'Pro版を復元しました。ありがとうございます。',
      ProStatusCode.purchasedThanks => isEn
          ? 'Pro plan unlocked. Thank you!'
          : 'Pro版を有効にしました。ありがとうございます。',
      ProStatusCode.purchaseError => isEn
          ? 'Purchase error occurred. Please try again.'
          : '購入処理でエラーが発生しました。再度お試しください。',
      ProStatusCode.purchaseCanceled =>
          isEn ? 'Purchase canceled.' : '購入がキャンセルされました。',
    };
  }

  String get sectionReminders => isEn ? 'Reminders' : 'リマインド通知';
  String get reminderToggleTitle => isEn ? 'Maintenance Reminders' : 'メンテ予定の通知';
  String get reminderHourTitle => isEn ? 'Reminder Time' : '通知する時間';
  String get preReminderTitle => isEn ? 'Advance Notice' : '事前リマインド';
  String get overdueReminderTitle =>
      isEn ? 'Overdue Follow-up' : '期限超過の再通知';

  String get sectionDisplay => isEn ? 'Display & Customize' : '表示・カスタマイズ';
  String get languageTitle => isEn ? 'Language' : '言語';
  String get languageSystemOption => isEn ? 'System Default' : '端末設定に合わせる';
  String get editRoomsTitle => isEn ? 'Rooms & Areas' : '部屋・カテゴリの編集';
  String roomsCountValue(int count) =>
      isEn ? (count == 1 ? '1 area' : '$count areas') : '$countカテゴリ';
  String get ecPreferenceTitle => isEn ? 'Shopping Store' : '消耗品の検索先（EC）';
  String get weekStartTitle => isEn ? 'Week Starts On' : 'カレンダーの週の始まり';
  String get sunday => isEn ? 'Sunday' : '日曜日';
  String get monday => isEn ? 'Monday' : '月曜日';
  String get addRoomHint => isEn
      ? 'Add a new room or area (e.g. Garage)'
      : '新しい部屋・カテゴリを追加（例: 玄関）';

  String get sectionData => isEn ? 'Data & Backup' : 'データ管理・バックアップ';
  String get localStorageTitle =>
      isEn ? 'Local On-Device Storage' : '端末内ローカル保存';
  String get offlineBadge => isEn ? '100% Offline' : 'オフライン完結';
  String localStorageSummary(int items, int photos, String formattedSize) {
    if (isEn) {
      final itemWord = items == 1 ? 'item' : 'items';
      final photoWord = photos == 1 ? 'photo' : 'photos';
      return 'No cloud servers\n$items $itemWord · $photos warranty $photoWord ($formattedSize)';
    }
    return 'サーバー送信なし\nアイテム $items件・保証書写真 $photos枚（$formattedSize）';
  }

  String get exportCsvTitle =>
      isEn ? 'Export CSV Backup' : 'CSVでバックアップを書き出す';
  String get importCsvTitle => isEn ? 'Restore from CSV' : 'CSVからデータを復元する';
  String get csvShareSubject =>
      isEn ? 'HomeCare Note CSV Backup' : '家メンテノート CSVバックアップ';
  String get csvExportFailed =>
      isEn ? 'Failed to export CSV backup' : 'CSVの書き出しに失敗しました';
  String get csvImportDialogTitle =>
      isEn ? 'Restore from CSV?' : 'CSVから復元しますか？';
  String get csvImportDialogBody => isEn
      ? 'This replaces your current maintenance items and history with the selected CSV file. Warranty photos stored on your device remain intact.'
      : '選んだCSVファイルの内容で現在のメンテ項目と履歴を置き換えます。保証書写真は端末内に残ったまま維持されます。';
  String get csvChooseFileCta => isEn ? 'Choose File' : 'ファイルを選ぶ';
  String csvImportSuccess(int items, int logs) => isEn
      ? 'Restored $items items and $logs history logs'
      : 'アイテム$items件・履歴$logs件を復元しました';
  String csvImportError(Object error) {
    if (error is CsvFormatException) {
      final detail = switch (error.code) {
        CsvErrorCode.empty => isEn ? 'The CSV file is empty.' : 'CSVファイルが空です。',
        CsvErrorCode.noRows => isEn
            ? 'No restorable data rows were found.'
            : '復元できるデータ行が見つかりませんでした。',
        CsvErrorCode.unrecognized => isEn
            ? 'No valid HomeCare Note CSV data found.'
            : '家メンテノート形式のCSVデータが見つかりませんでした。',
      };
      return isEn ? 'Failed to restore CSV: $detail' : 'CSVの復元に失敗しました: $detail';
    }
    return isEn ? 'Failed to restore CSV: $error' : 'CSVの復元に失敗しました: $error';
  }

  String get sectionAbout => isEn ? 'About' : 'このアプリについて';
  String get addPresetsSettingTitle =>
      isEn ? 'Add from Presets' : '定番プリセットからまとめて追加';
  String get privacyPolicyTitle => isEn ? 'Privacy Policy' : 'プライバシーポリシー';
  String get privacyPolicyBody => isEn
      ? 'HomeCare Note is a 100% local-first app. All maintenance items, model memos, warranty photos, and cost logs are stored solely on your device and are never uploaded to developer servers.\n\nThe free version may display a non-intrusive banner ad via Google AdMob.'
      : '家メンテノートは完全ローカル保存アプリです。登録したメンテ項目・型番メモ・保証書写真・維持費記録はすべてお使いの端末内にのみ保存され、開発者サーバーへ送信されることはありません。\n\n無料版では控えめなバナー広告配信のため Google AdMob を利用する場合があります。';
  String get feedbackTitle => isEn ? 'Feedback & Support' : 'ご意見・不具合報告';
  String get feedbackBody => isEn
      ? 'Have feedback or found a bug? Please reach out via an App Store review or our support page. We continuously improve HomeCare Note to keep home care calm and effortless.'
      : 'ご要望や不具合は App Store のレビューまたはサポート窓口からお寄せください。日々の暮らしに寄り添う改善を続けていきます。';
  String get versionTitle => isEn ? 'Version' : 'バージョン';
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'ja' || locale.languageCode == 'en';

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(AppL10n(locale));
  }

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}
