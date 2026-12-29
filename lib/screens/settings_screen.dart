import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/maintenance_item.dart';
import '../services/maintenance_store.dart';
import '../services/notification_service.dart';
import '../services/pro_controller.dart';
import '../services/schedule_calculator.dart';
import '../theme/app_theme.dart';

/// Screen 6 — 設定画面（CSVバックアップのみ・完全ローカル保存）。
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.onOpenPresets});

  final VoidCallback onOpenPresets;

  static const String appVersionLabel = 'v1.0.0';

  Future<void> _exportCsv(BuildContext context) async {
    final store = context.read<MaintenanceStore>();
    final pro = context.read<ProController>();
    if (!pro.isPro) {
      _showProDialog(context);
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      final stamp = ScheduleCalculator.formatIsoDate(DateTime.now());
      final file = File('${dir.path}/iemaint_note_$stamp.csv');
      await file.writeAsString(store.exportCsv());
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: '家メンテノート CSVバックアップ',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CSVの書き出しに失敗しました')),
        );
      }
    }
  }

  Future<void> _importCsv(BuildContext context) async {
    final store = context.read<MaintenanceStore>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('CSVから復元しますか？'),
        content: const Text(
          '選んだCSVファイルの内容で現在のメンテ項目と履歴を置き換えます。保証書写真は端末内に残ったまま維持されます。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(minimumSize: const Size(92, 40)),
            child: const Text('ファイルを選ぶ'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      if (picked == null || picked.files.isEmpty) return;
      final path = picked.files.single.path;
      if (path == null) return;
      final text = await File(path).readAsString();
      final data = await store.importCsv(text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'アイテム${data.items.length}件・履歴${data.logs.length}件を復元しました',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSVの復元に失敗しました: $e')),
        );
      }
    }
  }

  Future<void> _pickReminderHour(BuildContext context) async {
    final store = context.read<MaintenanceStore>();
    final current = store.settings.reminderHour;
    const hours = [7, 8, 9, 10, 12, 18, 20];
    final chosen = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                '通知する時間',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            for (final h in hours)
              ListTile(
                title: Text('$h:00'),
                trailing: h == current
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, h),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await store.updateSettings(
        store.settings.copyWith(reminderHour: chosen),
      );
    }
  }

  Future<void> _pickPreReminderDays(BuildContext context) async {
    final store = context.read<MaintenanceStore>();
    final current = store.settings.preReminderDays;
    const options = [
      (0, '当日のみ'),
      (1, '1日前・当日'),
      (3, '3日前・当日'),
      (7, '7日前・当日'),
    ];
    final chosen = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                '事前リマインド',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            for (final opt in options)
              ListTile(
                title: Text(opt.$2),
                trailing: opt.$1 == current
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, opt.$1),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await store.updateSettings(
        store.settings.copyWith(preReminderDays: chosen),
      );
    }
  }

  Future<void> _pickEcPreference(BuildContext context) async {
    final store = context.read<MaintenanceStore>();
    final current = store.settings.preferredEc;
    final chosen = await showModalBottomSheet<EcPreference>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                '消耗品の検索先（EC）',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            for (final pref in EcPreference.values)
              ListTile(
                title: Text(pref.label),
                trailing: pref == current
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, pref),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await store.updateSettings(store.settings.copyWith(preferredEc: chosen));
    }
  }

  Future<void> _pickWeekStart(BuildContext context) async {
    final store = context.read<MaintenanceStore>();
    final current = store.settings.weekStartSunday;
    final chosen = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                'カレンダーの週の始まり',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            ListTile(
              title: const Text('日曜日'),
              trailing: current
                  ? const Icon(Icons.check_rounded, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.pop(ctx, true),
            ),
            ListTile(
              title: const Text('月曜日'),
              trailing: !current
                  ? const Icon(Icons.check_rounded, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.pop(ctx, false),
            ),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await store.updateSettings(
        store.settings.copyWith(weekStartSunday: chosen),
      );
    }
  }

  void _openRoomsEditor(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _RoomsEditorSheet(),
    );
  }

  void _showProDialog(BuildContext context) {
    final pro = context.read<ProController>();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          pro.isPro
              ? '家メンテノート Pro（購入済み）'
              : '家メンテノート Pro（買い切り ${pro.priceLabel}）',
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('月額課金なし・一度の購入でずっと使えます。'),
            SizedBox(height: 12),
            Text('・バナー広告を永久に非表示'),
            SizedBox(height: 6),
            Text('・CSVでバックアップを書き出し'),
            SizedBox(height: 10),
            Text(
              '※すべての記録・型番メモ・写真保存・カレンダー・維持費グラフ・CSV復元は無料のまま使えます。',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('閉じる'),
          ),
          if (!pro.isPro)
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                pro.buyPro();
              },
              style: FilledButton.styleFrom(minimumSize: const Size(120, 40)),
              child: Text('${pro.priceLabel}で購入'),
            ),
        ],
      ),
    );
  }

  void _showInfoDialog(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(
          body,
          style: const TextStyle(fontSize: 13.5, height: 1.55),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MaintenanceStore>();
    final pro = context.watch<ProController>();
    final settings = store.settings;
    final photoStats = store.photoStats;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            // Header
            const Text(
              '設定',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'アプリの設定・データ管理',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),

            // Pro One-Time Upgrade Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_outlined,
                        size: 20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          '家メンテノート Pro',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.primaryBorder),
                        ),
                        child: Text(
                          pro.isPro ? '購入済み' : '買い切り ${pro.priceLabel}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            fontFeatures: AppTextStyles.tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'バナー広告を非表示・CSVバックアップに対応',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (pro.statusMessage != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      pro.statusMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: pro.isBusy ? null : () => _showProDialog(context),
                    child: Text(
                      pro.isPro
                          ? 'Pro特典を確認する'
                          : (pro.isBusy ? '処理中...' : 'Proプランを見る'),
                    ),
                  ),
                  if (!pro.isPro) ...[
                    const SizedBox(height: 4),
                    Center(
                      child: TextButton(
                        onPressed:
                            pro.isBusy ? null : () => pro.restorePurchases(),
                        child: const Text(
                          '購入履歴を復元',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Group 1: Reminder Notifications
            const _SectionLabel('リマインド通知'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text(
                      'メンテ予定の通知',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    value: settings.notificationsEnabled,
                    activeThumbColor: AppColors.primary,
                    onChanged: (val) async {
                      if (val) {
                        await NotificationService.requestPermission();
                      }
                      await store.updateSettings(
                        settings.copyWith(notificationsEnabled: val),
                      );
                    },
                  ),
                  const Divider(),
                  _ValueChevronTile(
                    title: '通知する時間',
                    value: '${settings.reminderHour}:00',
                    onTap: () => _pickReminderHour(context),
                  ),
                  const Divider(),
                  _ValueChevronTile(
                    title: '事前リマインド',
                    value: settings.preReminderLabel,
                    onTap: () => _pickPreReminderDays(context),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text(
                      '期限超過の再通知',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    value: settings.overdueReminderEnabled,
                    activeThumbColor: AppColors.primary,
                    onChanged: (val) => store.updateSettings(
                      settings.copyWith(overdueReminderEnabled: val),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Group 2: Display & Customize
            const _SectionLabel('表示・カスタマイズ'),
            Card(
              child: Column(
                children: [
                  _ValueChevronTile(
                    title: '部屋・カテゴリの編集',
                    value: '${settings.rooms.length}カテゴリ',
                    onTap: () => _openRoomsEditor(context),
                  ),
                  const Divider(),
                  _ValueChevronTile(
                    title: '消耗品の検索先（EC）',
                    value: settings.preferredEc.label,
                    onTap: () => _pickEcPreference(context),
                  ),
                  const Divider(),
                  _ValueChevronTile(
                    title: 'カレンダーの週の始まり',
                    value: settings.weekStartSunday ? '日曜日' : '月曜日',
                    onTap: () => _pickWeekStart(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Group 3: Local Data & CSV Backup
            const _SectionLabel('データ管理・バックアップ'),
            Card(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.verified_user_outlined,
                            size: 20,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      '端末内ローカル保存',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Text(
                                      'オフライン完結',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'サーバー送信なし\nアイテム ${store.items.length}件・保証書写真 ${photoStats.count}枚（${photoStats.formattedSize}）',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  height: 1.45,
                                  fontFeatures: AppTextStyles.tabular,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text(
                      'CSVでバックアップを書き出す',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!pro.isPro)
                          Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Pro',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                    onTap: () => _exportCsv(context),
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text(
                      'CSVからデータを復元する',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                    onTap: () => _importCsv(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Group 4: About This App
            const _SectionLabel('このアプリについて'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: const Text(
                      '定番プリセットからまとめて追加',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                    onTap: onOpenPresets,
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text(
                      'プライバシーポリシー',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                    onTap: () => _showInfoDialog(
                      context,
                      title: 'プライバシーポリシー',
                      body:
                          '家メンテノートは完全ローカル保存アプリです。登録したメンテ項目・型番メモ・保証書写真・維持費記録はすべてお使いの端末内にのみ保存され、開発者サーバーへ送信されることはありません。\n\n無料版では控えめなバナー広告配信のため Google AdMob を利用する場合があります。',
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text(
                      'ご意見・不具合報告',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                    onTap: () => _showInfoDialog(
                      context,
                      title: 'ご意見・不具合報告',
                      body:
                          'ご要望や不具合は App Store のレビューまたはサポート窓口からお寄せください。日々の暮らしに寄り添う改善を続けていきます。',
                    ),
                  ),
                  const Divider(),
                  const ListTile(
                    title: Text(
                      'バージョン',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: Text(
                      appVersionLabel,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        fontFeatures: AppTextStyles.tabular,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _ValueChevronTile extends StatelessWidget {
  const _ValueChevronTile({
    required this.title,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              fontFeatures: AppTextStyles.tabular,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _RoomsEditorSheet extends StatefulWidget {
  const _RoomsEditorSheet();

  @override
  State<_RoomsEditorSheet> createState() => _RoomsEditorSheetState();
}

class _RoomsEditorSheetState extends State<_RoomsEditorSheet> {
  final TextEditingController _addController = TextEditingController();

  @override
  void dispose() {
    _addController.dispose();
    super.dispose();
  }

  Future<void> _addRoom() async {
    final name = _addController.text.trim();
    if (name.isEmpty) return;
    await context.read<MaintenanceStore>().addRoom(name);
    _addController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MaintenanceStore>();
    final rooms = store.settings.rooms;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: const EdgeInsets.only(top: 72),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grabber,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '部屋・カテゴリの編集',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _addController,
                      decoration: const InputDecoration(
                        hintText: '新しい部屋・カテゴリを追加（例: 玄関）',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addRoom,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(72, 48),
                    ),
                    child: const Text('追加'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: Card(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: rooms.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final r = rooms[index];
                      return ListTile(
                        title: Text(r.name),
                        trailing: rooms.length > 1
                            ? IconButton(
                                tooltip: '削除',
                                onPressed: () => store.deleteRoom(r.id),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: AppColors.textSecondary,
                                ),
                              )
                            : null,
                      );
                    },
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
