import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/maintenance_item.dart';
import '../services/maintenance_store.dart';
import '../services/schedule_calculator.dart';
import '../theme/app_theme.dart';

/// Quick modal sheet to record completion (or standalone cost log) and
/// preview the automatically calculated next scheduled date.
class CompleteMaintenanceSheet extends StatefulWidget {
  const CompleteMaintenanceSheet({
    super.key,
    this.item,
    this.existingLog,
  });

  final MaintenanceItem? item;
  final MaintenanceLog? existingLog;

  static Future<bool?> showForItem(
    BuildContext context,
    MaintenanceItem item,
  ) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CompleteMaintenanceSheet(item: item),
    );
  }

  static Future<bool?> showStandaloneLog(
    BuildContext context, {
    MaintenanceLog? existingLog,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CompleteMaintenanceSheet(existingLog: existingLog),
    );
  }

  @override
  State<CompleteMaintenanceSheet> createState() =>
      _CompleteMaintenanceSheetState();
}

class _CompleteMaintenanceSheetState extends State<CompleteMaintenanceSheet> {
  late DateTime _doneDate;
  late TextEditingController _titleController;
  late TextEditingController _costController;
  late TextEditingController _memoController;
  late CostCategory _category;

  bool get _isEditingLog => widget.existingLog != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingLog;
    final item = widget.item;
    if (existing != null) {
      _doneDate = ScheduleCalculator.parseIsoDate(existing.doneDateIso) ??
          DateTime.now();
      _titleController = TextEditingController(text: existing.title);
      _costController = TextEditingController(
        text: existing.costYen > 0 ? existing.costYen.toString() : '',
      );
      _memoController = TextEditingController(text: existing.memo);
      _category = existing.costCategory;
    } else {
      _doneDate = ScheduleCalculator.dateOnly(DateTime.now());
      _titleController = TextEditingController(text: item?.name ?? '');
      _costController = TextEditingController();
      _memoController = TextEditingController();
      _category = item?.defaultCostCategory ?? CostCategory.cleaning;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _costController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _doneDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
      locale: Localizations.localeOf(context),
    );
    if (picked != null) {
      setState(() => _doneDate = ScheduleCalculator.dateOnly(picked));
    }
  }

  Future<void> _save() async {
    final l10n = AppL10n.of(context);
    final store = context.read<MaintenanceStore>();
    final rawCost = _costController.text.replaceAll(',', '').trim();
    final costYen = int.tryParse(rawCost) ?? 0;
    final title = _titleController.text.trim();
    if (title.isEmpty && widget.item == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.enterLogTitleError)),
      );
      return;
    }

    if (_isEditingLog) {
      final updated = widget.existingLog!.copyWith(
        doneDateIso: ScheduleCalculator.formatIsoDate(_doneDate),
        title: title.isNotEmpty ? title : widget.existingLog!.title,
        costYen: costYen < 0 ? 0 : costYen,
        costCategory: _category,
        memo: _memoController.text.trim(),
      );
      await store.updateLog(updated);
    } else if (widget.item != null) {
      await store.completeMaintenance(
        itemId: widget.item!.id,
        doneDate: _doneDate,
        title: title.isNotEmpty ? title : widget.item!.name,
        costYen: costYen < 0 ? 0 : costYen,
        costCategory: _category,
        memo: _memoController.text.trim(),
      );
    } else {
      await store.addLog(
        MaintenanceLog(
          id: '',
          doneDateIso: ScheduleCalculator.formatIsoDate(_doneDate),
          title: title,
          costYen: costYen < 0 ? 0 : costYen,
          costCategory: _category,
          memo: _memoController.text.trim(),
          createdAtIso: DateTime.now().toIso8601String(),
        ),
      );
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final item = widget.item;
    final previewNext = item == null
        ? null
        : ScheduleCalculator.addCycle(
            _doneDate,
            item.cycleValue,
            item.cycleUnit,
          );
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: const EdgeInsets.only(top: 48),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditingLog
                            ? l10n.editLogTitle
                            : (item != null
                                ? l10n.logCompletionTitle
                                : l10n.addExpenseLogTitle),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context, false),
                      icon: const Icon(Icons.close_rounded),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceSubtle,
                      ),
                    ),
                  ],
                ),
                if (previewNext != null && item != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primaryBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.event_repeat_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.nextDuePreviewBanner(
                              ScheduleCalculator.formatDisplayDate(
                                previewNext,
                                isEnglish: l10n.isEn,
                              ),
                              l10n.cycleLabel(item.cycleValue, item.cycleUnit),
                            ),
                            style: const TextStyle(
                              fontSize: 12.5,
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
                const SizedBox(height: 14),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: l10n.doneDateLabel,
                      suffixIcon:
                          const Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(
                      ScheduleCalculator.formatDisplayDate(
                        _doneDate,
                        isEnglish: l10n.isEn,
                      ),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppTextStyles.tabular,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: l10n.logTitleLabel,
                    hintText: l10n.logTitleHint,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _costController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: l10n.costInputLabel,
                    hintText: '0',
                    prefixText: l10n.currencyPrefix,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.costCategoryTitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in CostCategory.values)
                      ChoiceChip(
                        label: Text(l10n.costCategoryLabel(c)),
                        selected: _category == c,
                        selectedColor: AppColors.primarySoft,
                        backgroundColor: AppColors.surface,
                        side: BorderSide(
                          color: _category == c
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _category == c
                              ? AppColors.primaryDark
                              : AppColors.textPrimary,
                        ),
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _memoController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l10n.memoOptionalLabel,
                    hintText: l10n.logMemoHint,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    _isEditingLog ? l10n.saveChanges : l10n.recordButton,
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
