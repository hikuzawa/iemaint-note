import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_l10n.dart';
import '../models/maintenance_item.dart';
import '../services/maintenance_store.dart';
import '../services/notification_service.dart';
import '../services/pro_controller.dart';
import '../services/schedule_calculator.dart';
import '../theme/app_theme.dart';

/// Screen 6 — Settings Screen (CSV-only backup, 100% local storage).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.onOpenPresets});

  final VoidCallback onOpenPresets;

  static const String appVersionLabel = 'v1.0.0';

  Future<void> _exportCsv(BuildContext context) async {
    final l10n = AppL10n.of(context);
    final store = context.read<MaintenanceStore>();
    final pro = context.read<ProController>();
    if (!pro.isPro) {
      _showProDialog(context);
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      final stamp = ScheduleCalculator.formatIsoDate(DateTime.now());
      final prefix = l10n.isEn ? 'homecare_note' : 'iemaint_note';
      final file = File('${dir.path}/${prefix}_$stamp.csv');
      await file.writeAsString(store.exportCsv(isEnglish: l10n.isEn));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: l10n.csvShareSubject,
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.csvExportFailed)),
        );
      }
    }
  }

  Future<void> _importCsv(BuildContext context) async {
    final l10n = AppL10n.of(context);
    final store = context.read<MaintenanceStore>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.csvImportDialogTitle),
        content: Text(l10n.csvImportDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(minimumSize: const Size(92, 40)),
            child: Text(l10n.csvChooseFileCta),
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
              l10n.csvImportSuccess(data.items.length, data.logs.length),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.csvImportError(e))),
        );
      }
    }
  }

  Future<void> _pickReminderHour(BuildContext context) async {
    final l10n = AppL10n.of(context);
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                l10n.reminderHourTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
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
    final l10n = AppL10n.of(context);
    final store = context.read<MaintenanceStore>();
    final current = store.settings.preReminderDays;
    const dayOptions = [0, 1, 3, 7];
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                l10n.preReminderTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final days in dayOptions)
              ListTile(
                title: Text(l10n.preReminderLabel(days)),
                trailing: days == current
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, days),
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

  Future<void> _pickLanguage(BuildContext context) async {
    final l10n = AppL10n.of(context);
    final store = context.read<MaintenanceStore>();
    final current = store.settings.language;
    final options = [
      (AppLanguage.system, l10n.languageSystemOption),
      (AppLanguage.ja, '日本語'),
      (AppLanguage.en, 'English'),
    ];
    final chosen = await showModalBottomSheet<AppLanguage>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                l10n.languageTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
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
      await store.updateSettings(store.settings.copyWith(language: chosen));
    }
  }

  Future<void> _pickEcPreference(BuildContext context) async {
    final l10n = AppL10n.of(context);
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                l10n.ecPreferenceTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final pref in EcPreference.values)
              ListTile(
                title: Text(l10n.ecPreferenceLabel(pref)),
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
    final l10n = AppL10n.of(context);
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(
                l10n.weekStartTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ListTile(
              title: Text(l10n.sunday),
              trailing: current
                  ? const Icon(Icons.check_rounded, color: AppColors.primary)
                  : null,
              onTap: () => Navigator.pop(ctx, true),
            ),
            ListTile(
              title: Text(l10n.monday),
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
    final l10n = AppL10n.of(context);
    final pro = context.read<ProController>();
    final price = pro.priceLabelFor(isEnglish: l10n.isEn);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          pro.isPro
              ? l10n.proDialogTitleUnlocked()
              : l10n.proDialogTitleLocked(price),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.proDialogNoSub),
            const SizedBox(height: 12),
            Text(l10n.proBenefitNoAds),
            const SizedBox(height: 6),
            Text(l10n.proBenefitCsv),
            const SizedBox(height: 10),
            Text(
              l10n.proFreeNote,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.close),
          ),
          if (!pro.isPro)
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                pro.buyPro();
              },
              style: FilledButton.styleFrom(minimumSize: const Size(120, 40)),
              child: Text(l10n.proBuyCta(price)),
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
    final l10n = AppL10n.of(context);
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
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final store = context.watch<MaintenanceStore>();
    final pro = context.watch<ProController>();
    final settings = store.settings;
    final photoStats = store.photoStats;
    final price = pro.priceLabelFor(isEnglish: l10n.isEn);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            // Header
            Text(
              l10n.settingsTitle,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              l10n.settingsSubtitle,
              style: const TextStyle(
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
                      Expanded(
                        child: Text(
                          l10n.proTitle,
                          style: const TextStyle(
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
                          pro.isPro
                              ? l10n.proUnlockedBadge
                              : l10n.proOneTimeBadge(price),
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
                  Text(
                    l10n.proCardSubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (pro.statusCode != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      l10n.proStatusMessage(pro.statusCode!),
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
                          ? l10n.proViewBenefitsCta
                          : (pro.isBusy
                              ? l10n.processingLabel
                              : l10n.proUpgradeCta),
                    ),
                  ),
                  if (!pro.isPro) ...[
                    const SizedBox(height: 4),
                    Center(
                      child: TextButton(
                        onPressed:
                            pro.isBusy ? null : () => pro.restorePurchases(),
                        child: Text(
                          l10n.restorePurchases,
                          style: const TextStyle(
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
            _SectionLabel(l10n.sectionReminders),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(
                      l10n.reminderToggleTitle,
                      style: const TextStyle(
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
                    title: l10n.reminderHourTitle,
                    value: '${settings.reminderHour}:00',
                    onTap: () => _pickReminderHour(context),
                  ),
                  const Divider(),
                  _ValueChevronTile(
                    title: l10n.preReminderTitle,
                    value: l10n.preReminderLabel(settings.preReminderDays),
                    onTap: () => _pickPreReminderDays(context),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: Text(
                      l10n.overdueReminderTitle,
                      style: const TextStyle(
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
            _SectionLabel(l10n.sectionDisplay),
            Card(
              child: Column(
                children: [
                  _ValueChevronTile(
                    title: l10n.languageTitle,
                    value: l10n.languageValueLabel(settings.language),
                    onTap: () => _pickLanguage(context),
                  ),
                  const Divider(),
                  _ValueChevronTile(
                    title: l10n.editRoomsTitle,
                    value: l10n.roomsCountValue(settings.rooms.length),
                    onTap: () => _openRoomsEditor(context),
                  ),
                  if (l10n.isJa) ...[
                    const Divider(),
                    _ValueChevronTile(
                      title: l10n.ecPreferenceTitle,
                      value: l10n.ecPreferenceLabel(settings.preferredEc),
                      onTap: () => _pickEcPreference(context),
                    ),
                  ],
                  const Divider(),
                  _ValueChevronTile(
                    title: l10n.weekStartTitle,
                    value: settings.weekStartSunday ? l10n.sunday : l10n.monday,
                    onTap: () => _pickWeekStart(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Group 3: Local Data & CSV Backup
            _SectionLabel(l10n.sectionData),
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
                                  Expanded(
                                    child: Text(
                                      l10n.localStorageTitle,
                                      style: const TextStyle(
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
                                    child: Text(
                                      l10n.offlineBadge,
                                      style: const TextStyle(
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
                                l10n.localStorageSummary(
                                  store.items.length,
                                  photoStats.count,
                                  photoStats.formattedSize,
                                ),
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
                    title: Text(
                      l10n.exportCsvTitle,
                      style: const TextStyle(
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
                    title: Text(
                      l10n.importCsvTitle,
                      style: const TextStyle(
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
            _SectionLabel(l10n.sectionAbout),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(
                      l10n.addPresetsSettingTitle,
                      style: const TextStyle(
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
                    title: Text(
                      l10n.privacyPolicyTitle,
                      style: const TextStyle(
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
                      title: l10n.privacyPolicyTitle,
                      body: l10n.privacyPolicyBody,
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    title: Text(
                      l10n.feedbackTitle,
                      style: const TextStyle(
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
                      title: l10n.feedbackTitle,
                      body: l10n.feedbackBody,
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    title: Text(
                      l10n.versionTitle,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: const Text(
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
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  fontFeatures: AppTextStyles.tabular,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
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
    final l10n = AppL10n.of(context);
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
                  Expanded(
                    child: Text(
                      l10n.editRoomsTitle,
                      style: const TextStyle(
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
                      decoration: InputDecoration(
                        hintText: l10n.addRoomHint,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addRoom,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(72, 48),
                    ),
                    child: Text(l10n.add),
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
                        title: Text(l10n.roomName(r)),
                        trailing: rooms.length > 1
                            ? IconButton(
                                tooltip: l10n.delete,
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
