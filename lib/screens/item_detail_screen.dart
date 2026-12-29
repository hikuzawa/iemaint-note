import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/maintenance_item.dart';
import '../services/ec_link_service.dart';
import '../services/maintenance_store.dart';
import '../services/photo_storage_service.dart';
import '../services/schedule_calculator.dart';
import '../theme/app_theme.dart';
import '../widgets/complete_maintenance_sheet.dart';
import '../widgets/room_icon.dart';
import '../widgets/status_badge.dart';
import 'add_item_sheet.dart';

/// Screen 3 — アイテム詳細＆型番メモ画面 (pushed view without bottom tab bar).
class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.itemId});

  final String itemId;

  static Future<void> push(BuildContext context, String itemId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailScreen(itemId: itemId),
      ),
    );
  }

  Future<void> _copyText(
    BuildContext context,
    String label,
    String value,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label「$value」をコピーしました')),
      );
    }
  }

  Future<void> _openUrl(BuildContext context, Uri uri) async {
    final launched =
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('外部ブラウザを開けませんでした')),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MaintenanceItem item,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('項目を削除しますか？'),
        content: Text('「${item.name}」と添付写真を削除します。過去の履歴・維持費ログは残ります。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.overdue),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<MaintenanceStore>().deleteItem(item.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  void _openPhotosSheet(BuildContext context, MaintenanceItem item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LocalPhotosSheet(itemId: item.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MaintenanceStore>();
    final item = store.itemById(itemId);

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('アイテム詳細')),
        body: const Center(child: Text('この項目は削除されました')),
      );
    }

    final room = store.roomById(item.roomId);
    final status = ScheduleCalculator.evaluateItem(item);
    final warrantyLabel =
        ScheduleCalculator.warrantyRemainingLabel(item.warrantyEndIso);
    final logs = store.logsForItem(item.id);
    final nextIfDoneToday = ScheduleCalculator.addCycle(
      ScheduleCalculator.dateOnly(DateTime.now()),
      item.cycleValue,
      item.cycleUnit,
    );
    final ecPref = store.settings.preferredEc;

    return Scaffold(
      appBar: AppBar(
        title: const Text('アイテム詳細'),
        centerTitle: true,
        leadingWidth: 92,
        leading: TextButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.chevron_left_rounded, size: 22),
          label: const Text(
            '戻る',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.only(left: 8),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => AddItemSheet.showEdit(context, item),
            child: const Text(
              '編集',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (value) {
              if (value == 'delete') _confirmDelete(context, item);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'この項目を削除',
                  style: TextStyle(color: AppColors.overdue),
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          // Top Hero Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      RoomIconBox(
                        iconKey: room.iconKey,
                        size: 48,
                        iconSize: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSubtle,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                room.name,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '次回予定: ${ScheduleCalculator.formatIsoToSlash(item.nextDueIso)}（${item.cycleLabel}）',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontFeatures: AppTextStyles.tabular,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        urgency: status.urgency,
                        label: status.statusLabel,
                      ),
                      if (warrantyLabel != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  warrantyLabel,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDark,
                                    fontFeatures: AppTextStyles.tabular,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => _openPhotosSheet(context, item),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.photo_camera_outlined,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '保証書・領収書写真（${item.photoPaths.length}枚）',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              '端末内保存',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Model & Consumable Memo Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '型番・消耗品メモ',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SpecRow(
                    label: 'メーカー',
                    value: item.manufacturer.trim().isNotEmpty
                        ? item.manufacturer.trim()
                        : '未設定',
                  ),
                  const Divider(height: 20),
                  _SpecRow(
                    label: '本体型番',
                    value: item.modelNumber.trim().isNotEmpty
                        ? item.modelNumber.trim()
                        : '未設定',
                    monospace: item.modelNumber.trim().isNotEmpty,
                    onCopy: item.modelNumber.trim().isNotEmpty
                        ? () => _copyText(
                              context,
                              '本体型番',
                              item.modelNumber.trim(),
                            )
                        : null,
                  ),
                  const Divider(height: 20),
                  _SpecRow(
                    label: '適合消耗品・フィルター型番',
                    value: item.consumableModel.trim().isNotEmpty
                        ? item.consumableModel.trim()
                        : '未設定',
                    monospace: item.consumableModel.trim().isNotEmpty,
                    stacked: true,
                    onCopy: item.consumableModel.trim().isNotEmpty
                        ? () => _copyText(
                              context,
                              '消耗品型番',
                              item.consumableModel.trim(),
                            )
                        : null,
                  ),
                  if (item.memo.trim().isNotEmpty) ...[
                    const Divider(height: 20),
                    _SpecRow(
                      label: 'メモ',
                      value: item.memo.trim(),
                      stacked: true,
                    ),
                  ],
                  const Divider(height: 24),
                  const Text(
                    '消耗品を再購入する',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (ecPref != EcPreference.rakuten)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openUrl(
                              context,
                              EcLinkService.buildAmazonSearchUri(item),
                            ),
                            icon: const Icon(Icons.open_in_new_rounded, size: 16),
                            label: const Text('Amazonで探す'),
                          ),
                        ),
                      if (ecPref == EcPreference.both) const SizedBox(width: 10),
                      if (ecPref != EcPreference.amazon)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openUrl(
                              context,
                              EcLinkService.buildRakutenSearchUri(item),
                            ),
                            icon: const Icon(Icons.open_in_new_rounded, size: 16),
                            label: const Text('楽天で探す'),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Maintenance History Timeline Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'メンテナンス履歴',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        '全${logs.length}件',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          fontFeatures: AppTextStyles.tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (logs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'まだ履歴がありません。下のボタンから最初の完了記録を残せます。',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  else
                    for (var i = 0; i < logs.length; i++)
                      _TimelineLogRow(
                        log: logs[i],
                        isLast: i == logs.length - 1,
                        onTap: () => CompleteMaintenanceSheet.showStandaloneLog(
                          context,
                          existingLog: logs[i],
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.icon(
                  onPressed: () =>
                      CompleteMaintenanceSheet.showForItem(context, item),
                  icon: const Icon(Icons.check_rounded, size: 20),
                  label: const Text('メンテ完了を記録する'),
                ),
                const SizedBox(height: 6),
                Text(
                  'タップで次回予定日（${ScheduleCalculator.formatSlashDate(nextIfDoneToday)}）を自動設定',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    fontFeatures: AppTextStyles.tabular,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({
    required this.label,
    required this.value,
    this.monospace = false,
    this.stacked = false,
    this.onCopy,
  });

  final String label;
  final String value;
  final bool monospace;
  final bool stacked;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final valueStyle = TextStyle(
      fontSize: 14,
      fontWeight: monospace ? FontWeight.w700 : FontWeight.w500,
      color: value == '未設定' ? AppColors.textMuted : AppColors.textPrimary,
      fontFeatures: AppTextStyles.tabular,
      height: 1.4,
    );

    final copyBtn = onCopy == null
        ? null
        : InkWell(
            onTap: onCopy,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.copy_rounded, size: 13, color: AppColors.textSecondary),
                  SizedBox(width: 4),
                  Text(
                    'コピー',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              ?copyBtn,
            ],
          ),
          const SizedBox(height: 5),
          Text(value, style: valueStyle),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(value, style: valueStyle)),
        if (copyBtn != null) ...[
          const SizedBox(width: 8),
          copyBtn,
        ],
      ],
    );
  }
}

class _TimelineLogRow extends StatelessWidget {
  const _TimelineLogRow({
    required this.log,
    required this.isLast,
    required this.onTap,
  });

  final MaintenanceLog log;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 18,
              child: Column(
                children: [
                  const SizedBox(height: 5),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 1.5,
                        color: AppColors.border,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 4 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ScheduleCalculator.formatIsoToSlash(log.doneDateIso),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontFeatures: AppTextStyles.tabular,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      log.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (log.memo.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        log.memo.trim(),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                ScheduleCalculator.formatYen(log.costYen),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontFeatures: AppTextStyles.tabular,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocalPhotosSheet extends StatelessWidget {
  const _LocalPhotosSheet({required this.itemId});

  final String itemId;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final store = context.read<MaintenanceStore>();
    try {
      final path = await PhotoStorageService.pickAndSave(source);
      if (path != null) {
        await store.addPhotoToItem(itemId, path);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('写真を追加できませんでした。権限をご確認ください')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<MaintenanceStore>();
    final item = store.itemById(itemId);
    final photos = item?.photoPaths ?? const <String>[];

    return Container(
      margin: const EdgeInsets.only(top: 64),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.grabber,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '保証書・領収書写真（端末内保存）',
                      style: TextStyle(
                        fontSize: 16.5,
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
              const Text(
                '写真はサーバーへ送信されず、この端末のアプリ領域だけに保存されます。',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pick(context, ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('カメラで撮影'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pick(context, ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('写真から選ぶ'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (photos.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      '添付された写真はまだありません',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: GridView.builder(
                    shrinkWrap: true,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: photos.length,
                    itemBuilder: (context, index) {
                      final path = photos[index];
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: !kIsWeb && File(path).existsSync()
                                ? Image.file(File(path), fit: BoxFit.cover)
                                : Container(
                                    color: AppColors.surfaceSubtle,
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: IconButton(
                              onPressed: () =>
                                  store.removePhotoFromItem(itemId, path),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black54,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(30, 30),
                                padding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
