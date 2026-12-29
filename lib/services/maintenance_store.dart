import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/preset_catalog.dart';
import '../models/maintenance_item.dart';
import 'csv_backup_service.dart';
import 'notification_service.dart';
import 'photo_storage_service.dart';
import 'schedule_calculator.dart';

/// Local-first state container backed by `SharedPreferences`.
/// Zero server DB, zero running cost, works 100% offline.
class MaintenanceStore extends ChangeNotifier {
  MaintenanceStore({bool enablePlatformSideEffects = true})
      : _enablePlatformSideEffects = enablePlatformSideEffects;

  static const String _prefKeyItems = 'iemaint_note_items_v1';
  static const String _prefKeyLogs = 'iemaint_note_logs_v1';
  static const String _prefKeySettings = 'iemaint_note_settings_v1';
  static const String _prefKeyLastReviewIso = 'iemaint_note_last_review_v1';

  final bool _enablePlatformSideEffects;

  List<MaintenanceItem> _items = [];
  List<MaintenanceLog> _logs = [];
  AppSettings _settings = const AppSettings();
  LocalPhotoStats _photoStats = const LocalPhotoStats(count: 0, totalBytes: 0);
  bool _loaded = false;
  int _idSeq = 0;

  bool get isLoaded => _loaded;
  List<MaintenanceItem> get items => List.unmodifiable(_items);
  List<MaintenanceLog> get logs => List.unmodifiable(_logs);
  AppSettings get settings => _settings;
  LocalPhotoStats get photoStats => _photoStats;

  String _nextId(String prefix) {
    _idSeq++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idSeq';
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    final rawItems = prefs.getString(_prefKeyItems);
    if (rawItems != null && rawItems.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawItems);
        if (decoded is List) {
          _items = decoded
              .whereType<Map<String, dynamic>>()
              .map(MaintenanceItem.fromJson)
              .where((i) => i.name.isNotEmpty && i.nextDueIso.isNotEmpty)
              .toList();
        }
      } catch (_) {
        _items = [];
      }
    }

    final rawLogs = prefs.getString(_prefKeyLogs);
    if (rawLogs != null && rawLogs.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawLogs);
        if (decoded is List) {
          _logs = decoded
              .whereType<Map<String, dynamic>>()
              .map(MaintenanceLog.fromJson)
              .where((l) => l.doneDateIso.isNotEmpty)
              .toList()
            ..sort((a, b) => b.doneDateIso.compareTo(a.doneDateIso));
        }
      } catch (_) {
        _logs = [];
      }
    }

    final rawSettings = prefs.getString(_prefKeySettings);
    if (rawSettings != null && rawSettings.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSettings);
        if (decoded is Map<String, dynamic>) {
          _settings = AppSettings.fromJson(decoded);
        }
      } catch (_) {
        _settings = const AppSettings();
      }
    }

    _loaded = true;
    notifyListeners();
    await refreshPhotoStats();
    await _syncNotifications();
  }

  MaintenanceItem? itemById(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  RoomDefinition roomById(String roomId) =>
      RoomDefinition.findById(_settings.rooms, roomId);

  List<MaintenanceItem> itemsSortedByUrgency({
    String? roomId,
    String query = '',
    DateTime? now,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _items.where((item) {
      if (roomId != null && roomId.isNotEmpty && item.roomId != roomId) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.name.toLowerCase().contains(q) ||
          item.manufacturer.toLowerCase().contains(q) ||
          item.modelNumber.toLowerCase().contains(q) ||
          item.consumableModel.toLowerCase().contains(q) ||
          item.memo.toLowerCase().contains(q);
    }).toList();
    filtered.sort(
      (a, b) => ScheduleCalculator.compareByUrgency(a, b, now: now),
    );
    return filtered;
  }

  List<MaintenanceLog> logsForItem(String itemId) =>
      _logs.where((l) => l.itemId == itemId).toList()
        ..sort((a, b) => b.doneDateIso.compareTo(a.doneDateIso));

  HomeConditionSummary homeSummary({DateTime? now, bool isEnglish = false}) =>
      ScheduleCalculator.computeHomeSummary(
        items: _items,
        logs: _logs,
        now: now,
        isEnglish: isEnglish,
      );

  AnnualCostSummary annualCost(int year) =>
      ScheduleCalculator.computeAnnualCost(logs: _logs, year: year);

  Future<void> addItem(MaintenanceItem draft) async {
    final item = draft.id.isEmpty ? draft.copyWith(id: _nextId('item')) : draft;
    _items = [..._items, item];
    await _persist();
    notifyListeners();
    await _syncNotifications();
  }

  Future<int> addPresets(
    List<PresetTemplate> templates, {
    DateTime? now,
    bool isEnglish = false,
  }) async {
    if (templates.isEmpty) return 0;
    final today = ScheduleCalculator.dateOnly(now ?? DateTime.now());
    final createdAt = DateTime.now().toIso8601String();
    final created = <MaintenanceItem>[];
    for (final t in templates) {
      final nextDue = ScheduleCalculator.addCycle(
        today,
        t.cycleValue,
        t.cycleUnit,
      );
      created.add(
        MaintenanceItem(
          id: _nextId('item'),
          name: t.localizedName(isEnglish: isEnglish),
          roomId: t.roomId,
          cycleValue: t.cycleValue,
          cycleUnit: t.cycleUnit,
          nextDueIso: ScheduleCalculator.formatIsoDate(nextDue),
          searchKeyword: t.localizedSearchKeyword(isEnglish: isEnglish),
          defaultCostCategory: t.defaultCostCategory,
          memo: t.localizedMemo(isEnglish: isEnglish),
          createdAtIso: createdAt,
        ),
      );
    }
    _items = [..._items, ...created];
    await _persist();
    notifyListeners();
    await _syncNotifications();
    return created.length;
  }

  Future<void> updateItem(MaintenanceItem updated) async {
    _items = [
      for (final item in _items)
        if (item.id == updated.id) updated else item,
    ];
    await _persist();
    notifyListeners();
    await refreshPhotoStats();
    await _syncNotifications();
  }

  Future<void> deleteItem(String id, {bool deleteLogs = false}) async {
    final target = itemById(id);
    if (target != null && _enablePlatformSideEffects) {
      for (final path in target.photoPaths) {
        await PhotoStorageService.deleteLocalFile(path);
      }
    }
    _items = _items.where((i) => i.id != id).toList();
    if (deleteLogs) {
      _logs = _logs.where((l) => l.itemId != id).toList();
    }
    await _persist();
    notifyListeners();
    await refreshPhotoStats();
    await _syncNotifications();
  }

  /// Marks an item completed on [doneDate], creates a history/cost log entry,
  /// and automatically computes the next due date from the item's cycle.
  Future<MaintenanceItem?> completeMaintenance({
    required String itemId,
    DateTime? doneDate,
    String? title,
    int costYen = 0,
    CostCategory? costCategory,
    String memo = '',
  }) async {
    final item = itemById(itemId);
    if (item == null) return null;
    final cleanDate = ScheduleCalculator.dateOnly(doneDate ?? DateTime.now());
    final doneIso = ScheduleCalculator.formatIsoDate(cleanDate);
    final nextDue = ScheduleCalculator.addCycle(
      cleanDate,
      item.cycleValue,
      item.cycleUnit,
    );
    final updatedItem = item.copyWith(
      lastDoneIso: doneIso,
      nextDueIso: ScheduleCalculator.formatIsoDate(nextDue),
    );
    final log = MaintenanceLog(
      id: _nextId('log'),
      itemId: item.id,
      doneDateIso: doneIso,
      title: (title != null && title.trim().isNotEmpty)
          ? title.trim()
          : item.name,
      costYen: costYen < 0 ? 0 : costYen,
      costCategory: costCategory ?? item.defaultCostCategory,
      memo: memo.trim(),
      createdAtIso: DateTime.now().toIso8601String(),
    );

    _items = [
      for (final cur in _items)
        if (cur.id == item.id) updatedItem else cur,
    ];
    _logs = [..._logs, log]
      ..sort((a, b) => b.doneDateIso.compareTo(a.doneDateIso));

    await _persist();
    notifyListeners();
    await _syncNotifications();
    await _maybeRequestReview();
    return updatedItem;
  }

  Future<void> addLog(MaintenanceLog draft) async {
    final log = draft.id.isEmpty ? draft.copyWith(id: _nextId('log')) : draft;
    _logs = [..._logs, log]
      ..sort((a, b) => b.doneDateIso.compareTo(a.doneDateIso));
    await _persist();
    notifyListeners();
  }

  Future<void> updateLog(MaintenanceLog updated) async {
    _logs = [
      for (final l in _logs)
        if (l.id == updated.id) updated else l,
    ]..sort((a, b) => b.doneDateIso.compareTo(a.doneDateIso));
    await _persist();
    notifyListeners();
  }

  Future<void> deleteLog(String id) async {
    _logs = _logs.where((l) => l.id != id).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> addPhotoToItem(String itemId, String path) async {
    final item = itemById(itemId);
    if (item == null) return;
    await updateItem(item.copyWith(photoPaths: [...item.photoPaths, path]));
  }

  Future<void> removePhotoFromItem(String itemId, String path) async {
    final item = itemById(itemId);
    if (item == null) return;
    if (_enablePlatformSideEffects) {
      await PhotoStorageService.deleteLocalFile(path);
    }
    final next = item.photoPaths.where((p) => p != path).toList();
    await updateItem(item.copyWith(photoPaths: next));
  }

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    await _persist();
    notifyListeners();
    await _syncNotifications();
  }

  Future<void> addRoom(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final room = RoomDefinition(
      id: _nextId('room'),
      name: trimmed,
      shortName: trimmed.length > 12 ? trimmed.substring(0, 12) : trimmed,
      iconKey: 'custom',
      isBuiltIn: false,
    );
    await updateSettings(_settings.copyWith(rooms: [..._settings.rooms, room]));
  }

  Future<void> renameRoom(String roomId, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final nextRooms = [
      for (final r in _settings.rooms)
        if (r.id == roomId)
          r.copyWith(
            name: trimmed,
            shortName: trimmed.length > 12 ? trimmed.substring(0, 12) : trimmed,
          )
        else
          r,
    ];
    await updateSettings(_settings.copyWith(rooms: nextRooms));
  }

  Future<void> deleteRoom(String roomId) async {
    final remaining = _settings.rooms.where((r) => r.id != roomId).toList();
    if (remaining.isEmpty) return;
    final fallbackId = remaining.first.id;
    _items = [
      for (final item in _items)
        if (item.roomId == roomId) item.copyWith(roomId: fallbackId) else item,
    ];
    await updateSettings(_settings.copyWith(rooms: remaining));
  }

  String exportCsv({bool isEnglish = false}) => CsvBackupService.exportCsv(
        items: _items,
        logs: _logs,
        isEnglish: isEnglish,
      );

  Future<CsvBackupData> importCsv(String raw) async {
    final data = CsvBackupService.parseCsv(raw);
    _items = data.items;
    _logs = data.logs;
    await _persist();
    notifyListeners();
    await refreshPhotoStats();
    await _syncNotifications();
    return data;
  }

  Future<void> refreshPhotoStats() async {
    if (!_enablePlatformSideEffects) return;
    final allPaths = _items.expand((i) => i.photoPaths);
    _photoStats = await PhotoStorageService.computeStats(allPaths);
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefKeyItems,
      jsonEncode(_items.map((i) => i.toJson()).toList()),
    );
    await prefs.setString(
      _prefKeyLogs,
      jsonEncode(_logs.map((l) => l.toJson()).toList()),
    );
    await prefs.setString(_prefKeySettings, jsonEncode(_settings.toJson()));
  }

  Future<void> _syncNotifications() async {
    if (!_enablePlatformSideEffects) return;
    await NotificationService.syncReminders(items: _items, settings: _settings);
  }

  Future<void> _maybeRequestReview() async {
    if (!_enablePlatformSideEffects || kIsWeb) return;
    if (_logs.length < 3) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastRaw = prefs.getString(_prefKeyLastReviewIso);
      if (lastRaw != null) {
        final last = DateTime.tryParse(lastRaw);
        if (last != null && DateTime.now().difference(last).inDays < 90) {
          return;
        }
      }
      final review = InAppReview.instance;
      if (await review.isAvailable()) {
        await prefs.setString(
          _prefKeyLastReviewIso,
          DateTime.now().toIso8601String(),
        );
        await review.requestReview();
      }
    } catch (_) {
      // Never block maintenance completion on review prompt errors.
    }
  }
}
