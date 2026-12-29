import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/preset_catalog.dart';
import '../l10n/app_l10n.dart';
import '../models/maintenance_item.dart';
import '../services/maintenance_store.dart';
import '../services/schedule_calculator.dart';
import '../theme/app_theme.dart';
import '../widgets/room_icon.dart';

/// Screen 4 — Quick-add presets modal sheet (also handles custom add & edit).
class AddItemSheet extends StatefulWidget {
  const AddItemSheet({
    super.key,
    this.initialCustomTab = false,
    this.editingItem,
  });

  final bool initialCustomTab;
  final MaintenanceItem? editingItem;

  static Future<void> show(
    BuildContext context, {
    bool initialCustomTab = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddItemSheet(initialCustomTab: initialCustomTab),
    );
  }

  static Future<void> showEdit(
    BuildContext context,
    MaintenanceItem item,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddItemSheet(
        initialCustomTab: true,
        editingItem: item,
      ),
    );
  }

  @override
  State<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<AddItemSheet> {
  late bool _isCustomTab;
  late Set<String> _selectedPresetKeys;
  bool _showAllPresets = false;

  // Custom / edit form state
  late TextEditingController _nameController;
  late TextEditingController _cycleValueController;
  late TextEditingController _manufacturerController;
  late TextEditingController _modelController;
  late TextEditingController _consumableController;
  late TextEditingController _memoController;
  late String _roomId;
  late CycleUnit _cycleUnit;
  late CostCategory _costCategory;
  late DateTime _nextDueDate;
  DateTime? _warrantyEndDate;

  bool get _isEditing => widget.editingItem != null;

  @override
  void initState() {
    super.initState();
    final editing = widget.editingItem;
    _isCustomTab = _isEditing || widget.initialCustomTab;
    _selectedPresetKeys = {
      for (final p in kMaintenancePresets)
        if (p.defaultSelected) p.key,
    };

    if (editing != null) {
      _nameController = TextEditingController(text: editing.name);
      _cycleValueController =
          TextEditingController(text: editing.cycleValue.toString());
      _manufacturerController =
          TextEditingController(text: editing.manufacturer);
      _modelController = TextEditingController(text: editing.modelNumber);
      _consumableController =
          TextEditingController(text: editing.consumableModel);
      _memoController = TextEditingController(text: editing.memo);
      _roomId = editing.roomId;
      _cycleUnit = editing.cycleUnit;
      _costCategory = editing.defaultCostCategory;
      _nextDueDate =
          ScheduleCalculator.parseIsoDate(editing.nextDueIso) ?? DateTime.now();
      _warrantyEndDate =
          ScheduleCalculator.parseIsoDate(editing.warrantyEndIso);
    } else {
      _nameController = TextEditingController();
      _cycleValueController = TextEditingController(text: '3');
      _manufacturerController = TextEditingController();
      _modelController = TextEditingController();
      _consumableController = TextEditingController();
      _memoController = TextEditingController();
      _roomId = RoomDefinition.kDefaultRooms.first.id;
      _cycleUnit = CycleUnit.months;
      _costCategory = CostCategory.consumable;
      _nextDueDate = ScheduleCalculator.addCycle(
        DateTime.now(),
        3,
        CycleUnit.months,
      );
      _warrantyEndDate = null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cycleValueController.dispose();
    _manufacturerController.dispose();
    _modelController.dispose();
    _consumableController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _registerPresets() async {
    final l10n = AppL10n.of(context);
    final chosen = [
      for (final p in kMaintenancePresets)
        if (_selectedPresetKeys.contains(p.key)) p,
    ];
    if (chosen.isEmpty) return;
    final store = context.read<MaintenanceStore>();
    final added = await store.addPresets(chosen, isEnglish: l10n.isEn);
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.addedPresetsSnackbar(added))),
      );
    }
  }

  Future<void> _saveCustom() async {
    final l10n = AppL10n.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.enterNameError)),
      );
      return;
    }
    final parsedCycle = int.tryParse(_cycleValueController.text.trim()) ?? 1;
    final cycleValue = parsedCycle < 1 ? 1 : parsedCycle;
    final store = context.read<MaintenanceStore>();

    if (_isEditing) {
      final existing = widget.editingItem!;
      await store.updateItem(
        existing.copyWith(
          name: name,
          roomId: _roomId,
          cycleValue: cycleValue,
          cycleUnit: _cycleUnit,
          nextDueIso: ScheduleCalculator.formatIsoDate(_nextDueDate),
          manufacturer: _manufacturerController.text.trim(),
          modelNumber: _modelController.text.trim(),
          consumableModel: _consumableController.text.trim(),
          warrantyEndIso: _warrantyEndDate == null
              ? null
              : ScheduleCalculator.formatIsoDate(_warrantyEndDate!),
          clearWarrantyEnd: _warrantyEndDate == null,
          defaultCostCategory: _costCategory,
          memo: _memoController.text.trim(),
        ),
      );
    } else {
      await store.addItem(
        MaintenanceItem(
          id: '',
          name: name,
          roomId: _roomId,
          cycleValue: cycleValue,
          cycleUnit: _cycleUnit,
          nextDueIso: ScheduleCalculator.formatIsoDate(_nextDueDate),
          manufacturer: _manufacturerController.text.trim(),
          modelNumber: _modelController.text.trim(),
          consumableModel: _consumableController.text.trim(),
          warrantyEndIso: _warrantyEndDate == null
              ? null
              : ScheduleCalculator.formatIsoDate(_warrantyEndDate!),
          defaultCostCategory: _costCategory,
          memo: _memoController.text.trim(),
          createdAtIso: DateTime.now().toIso8601String(),
        ),
      );
    }

    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickNextDue() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: Localizations.localeOf(context),
    );
    if (picked != null) {
      setState(() => _nextDueDate = ScheduleCalculator.dateOnly(picked));
    }
  }

  Future<void> _pickWarrantyEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          _warrantyEndDate ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
      locale: Localizations.localeOf(context),
    );
    if (picked != null) {
      setState(() => _warrantyEndDate = ScheduleCalculator.dateOnly(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final store = context.watch<MaintenanceStore>();
    final rooms = store.settings.rooms;
    if (!rooms.any((r) => r.id == _roomId) && rooms.isNotEmpty) {
      _roomId = rooms.first.id;
    }

    final visiblePresets = _showAllPresets
        ? kMaintenancePresets
        : kMaintenancePresets.where((p) => p.popular).toList();
    final sheetHeight = MediaQuery.of(context).size.height * 0.88;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: sheetHeight,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.grabber,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                const SizedBox(width: 28),
                Expanded(
                  child: Text(
                    _isEditing ? l10n.editItemTitle : l10n.addItemTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceSubtle,
                  ),
                ),
              ],
            ),
          ),

          if (!_isEditing)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _SegmentButton(
                      label: l10n.tabPresets,
                      active: !_isCustomTab,
                      onTap: () => setState(() => _isCustomTab = false),
                    ),
                    _SegmentButton(
                      label: l10n.tabCustom,
                      active: _isCustomTab,
                      onTap: () => setState(() => _isCustomTab = true),
                    ),
                  ],
                ),
              ),
            ),

          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: _isCustomTab
                  ? _buildCustomForm(l10n, rooms)
                  : _buildPresetList(l10n, store, visiblePresets),
            ),
          ),

          // Sticky bottom footer
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: _isCustomTab
                    ? FilledButton(
                        onPressed: _saveCustom,
                        child: Text(
                          _isEditing
                              ? l10n.saveItemChangesCta
                              : l10n.addCustomItemCta,
                        ),
                      )
                    : FilledButton(
                        onPressed: _selectedPresetKeys.isEmpty
                            ? null
                            : _registerPresets,
                        child: Text(
                          _selectedPresetKeys.isEmpty
                              ? l10n.selectAtLeastOnePreset
                              : l10n.addSelectedPresetsCta(
                                  _selectedPresetKeys.length,
                                ),
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetList(
    AppL10n l10n,
    MaintenanceStore store,
    List<PresetTemplate> presets,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        Text(
          l10n.presetsIntro,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                _showAllPresets
                    ? l10n.allPresetsHeader(kMaintenancePresets.length)
                    : l10n.popularPresetsHeader(presets.length),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                l10n.selectedCountBadge(_selectedPresetKeys.length),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  fontFeatures: AppTextStyles.tabular,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final preset in presets) ...[
          _PresetCard(
            preset: preset,
            room: store.roomById(preset.roomId),
            selected: _selectedPresetKeys.contains(preset.key),
            onToggle: () {
              setState(() {
                if (_selectedPresetKeys.contains(preset.key)) {
                  _selectedPresetKeys.remove(preset.key);
                } else {
                  _selectedPresetKeys.add(preset.key);
                }
              });
            },
          ),
          const SizedBox(height: 10),
        ],
        if (!_showAllPresets)
          TextButton.icon(
            onPressed: () => setState(() => _showAllPresets = true),
            icon: const Icon(Icons.expand_more_rounded),
            label: Text(
              l10n.showMorePresets(kMaintenancePresets.length - presets.length),
            ),
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          ),
      ],
    );
  }

  Widget _buildCustomForm(AppL10n l10n, List<RoomDefinition> rooms) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        TextField(
          controller: _nameController,
          decoration: InputDecoration(
            labelText: l10n.formNameLabel,
            hintText: l10n.formNameHint,
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _roomId,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.formRoomLabel),
          items: [
            for (final room in rooms)
              DropdownMenuItem(
                value: room.id,
                child: Text(
                  l10n.roomName(room),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _roomId = v);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                controller: _cycleValueController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: l10n.formCycleLabel),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<CycleUnit>(
                initialValue: _cycleUnit,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.formUnitLabel),
                items: [
                  for (final u in CycleUnit.values)
                    DropdownMenuItem(
                      value: u,
                      child: Text(
                        l10n.cycleUnitOptionLabel(u),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _cycleUnit = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: _pickNextDue,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: l10n.formNextDueLabel,
              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
            ),
            child: Text(
              ScheduleCalculator.formatDisplayDate(
                _nextDueDate,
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
        const SizedBox(height: 16),
        Text(
          l10n.formModelSection,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _manufacturerController,
          decoration: InputDecoration(
            labelText: l10n.fieldManufacturer,
            hintText: l10n.formManufacturerHint,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _modelController,
          decoration: InputDecoration(
            labelText: l10n.fieldModelNumber,
            hintText: l10n.formModelHint,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _consumableController,
          decoration: InputDecoration(
            labelText: l10n.fieldConsumableModel,
            hintText: l10n.formConsumableHint,
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: _pickWarrantyEnd,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: l10n.formWarrantyEndLabel,
              suffixIcon: _warrantyEndDate != null
                  ? IconButton(
                      onPressed: () => setState(() => _warrantyEndDate = null),
                      icon: const Icon(Icons.clear_rounded, size: 18),
                    )
                  : const Icon(Icons.verified_user_outlined, size: 18),
            ),
            child: Text(
              _warrantyEndDate == null
                  ? l10n.notSet
                  : ScheduleCalculator.formatDisplayDate(
                      _warrantyEndDate!,
                      isEnglish: l10n.isEn,
                    ),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _warrantyEndDate == null
                    ? AppColors.textMuted
                    : AppColors.textPrimary,
                fontFeatures: AppTextStyles.tabular,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<CostCategory>(
          initialValue: _costCategory,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.formCostCategoryLabel),
          items: [
            for (final c in CostCategory.values)
              DropdownMenuItem(
                value: c,
                child: Text(
                  l10n.costCategoryLabel(c),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _costCategory = v);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _memoController,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: l10n.fieldMemo,
            hintText: l10n.formMemoHint,
          ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: active ? Border.all(color: AppColors.border) : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.preset,
    required this.room,
    required this.selected,
    required this.onToggle,
  });

  final PresetTemplate preset;
  final RoomDefinition room;
  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.textMuted,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            RoomIconBox(
              iconKey: room.iconKey,
              size: 38,
              iconSize: 19,
              overrideBg: AppColors.surface,
              overrideColor: AppColors.textPrimary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    preset.localizedName(isEnglish: l10n.isEn),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _MiniTag(
                        label: l10n.cycleLabel(
                          preset.cycleValue,
                          preset.cycleUnit,
                        ),
                      ),
                      _MiniTag(label: l10n.roomShortName(room)),
                    ],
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

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
