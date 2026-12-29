import 'package:csv/csv.dart';

import '../models/maintenance_item.dart';

enum CsvErrorCode {
  empty,
  noRows,
  unrecognized,
}

class CsvFormatException extends FormatException {
  const CsvFormatException(this.code, super.message);

  final CsvErrorCode code;
}

class CsvBackupData {
  const CsvBackupData({
    required this.items,
    required this.logs,
  });

  final List<MaintenanceItem> items;
  final List<MaintenanceLog> logs;
}

/// CSV-only backup & restore service (UTF-8 with Excel-friendly BOM).
/// Photos remain in local device storage and are not embedded in CSV files.
class CsvBackupService {
  CsvBackupService._();

  static const String _bom = '\uFEFF';
  static const String _typeItemJa = 'アイテム';
  static const String _typeLogJa = '履歴';
  static const String _typeItemEn = 'Item';
  static const String _typeLogEn = 'Log';

  static const List<String> headers = [
    '種別',
    'ID',
    'アイテムID',
    '項目名',
    '場所ID',
    '周期数値',
    '周期単位',
    '次回予定日',
    '前回実施日',
    'メーカー',
    '本体型番',
    '消耗品型番',
    '検索キーワード',
    '保証終了日',
    '費用(円)',
    '費用区分',
    'メモ',
    '作成日時',
  ];

  static const List<String> headersEn = [
    'Type',
    'ID',
    'Item ID',
    'Name',
    'Room ID',
    'Cycle Value',
    'Cycle Unit',
    'Next Due',
    'Last Done',
    'Brand',
    'Model Number',
    'Consumable Model',
    'Search Keyword',
    'Warranty End',
    'Cost',
    'Cost Category',
    'Notes',
    'Created At',
  ];

  static String exportCsv({
    required List<MaintenanceItem> items,
    required List<MaintenanceLog> logs,
    bool isEnglish = false,
  }) {
    final typeItem = isEnglish ? _typeItemEn : _typeItemJa;
    final typeLog = isEnglish ? _typeLogEn : _typeLogJa;
    final rows = <List<dynamic>>[isEnglish ? headersEn : headers];

    for (final item in items) {
      rows.add([
        typeItem,
        item.id,
        '',
        item.name,
        item.roomId,
        item.cycleValue,
        item.cycleUnit.id,
        item.nextDueIso,
        item.lastDoneIso ?? '',
        item.manufacturer,
        item.modelNumber,
        item.consumableModel,
        item.searchKeyword,
        item.warrantyEndIso ?? '',
        '',
        item.defaultCostCategory.id,
        item.memo,
        item.createdAtIso,
      ]);
    }

    for (final log in logs) {
      rows.add([
        typeLog,
        log.id,
        log.itemId ?? '',
        log.title,
        '',
        '',
        '',
        '',
        log.doneDateIso,
        '',
        '',
        '',
        '',
        '',
        log.costYen,
        log.costCategory.id,
        log.memo,
        log.createdAtIso,
      ]);
    }

    return '$_bom${const ListToCsvConverter().convert(rows)}';
  }

  static CsvBackupData parseCsv(String raw) {
    final stripped = raw.startsWith(_bom) ? raw.substring(1) : raw;
    final normalized =
        stripped.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    if (normalized.isEmpty) {
      throw const CsvFormatException(
        CsvErrorCode.empty,
        'CSV file is empty.',
      );
    }

    final rows = const CsvToListConverter(eol: '\n').convert(normalized);
    if (rows.length < 2) {
      throw const CsvFormatException(
        CsvErrorCode.noRows,
        'No restorable data rows found.',
      );
    }

    final items = <MaintenanceItem>[];
    final logs = <MaintenanceLog>[];

    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) continue;
      String col(int index) =>
          index < row.length ? row[index].toString().trim() : '';

      final type = col(0);
      final typeLower = type.toLowerCase();
      if (type == _typeItemJa || typeLower == 'item') {
        final name = col(3);
        final nextDue = col(7);
        if (name.isEmpty || nextDue.isEmpty) continue;
        final id = col(1).isNotEmpty
            ? col(1)
            : 'csv_item_${DateTime.now().microsecondsSinceEpoch}_$i';
        final cycleValue = int.tryParse(col(5)) ?? 1;
        items.add(
          MaintenanceItem(
            id: id,
            name: name,
            roomId: col(4).isNotEmpty ? col(4) : 'kitchen',
            cycleValue: cycleValue < 1 ? 1 : cycleValue,
            cycleUnit: CycleUnit.fromId(col(6)),
            nextDueIso: nextDue,
            lastDoneIso: col(8).isNotEmpty ? col(8) : null,
            manufacturer: col(9),
            modelNumber: col(10),
            consumableModel: col(11),
            searchKeyword: col(12),
            warrantyEndIso: col(13).isNotEmpty ? col(13) : null,
            defaultCostCategory: CostCategory.fromId(col(15)),
            memo: col(16),
            createdAtIso: col(17).isNotEmpty
                ? col(17)
                : DateTime.now().toIso8601String(),
          ),
        );
      } else if (type == _typeLogJa || typeLower == 'log') {
        final doneDate = col(8);
        final title = col(3);
        if (doneDate.isEmpty || title.isEmpty) continue;
        final id = col(1).isNotEmpty
            ? col(1)
            : 'csv_log_${DateTime.now().microsecondsSinceEpoch}_$i';
        final costYen = int.tryParse(col(14)) ?? 0;
        logs.add(
          MaintenanceLog(
            id: id,
            itemId: col(2).isNotEmpty ? col(2) : null,
            doneDateIso: doneDate,
            title: title,
            costYen: costYen < 0 ? 0 : costYen,
            costCategory: CostCategory.fromId(col(15)),
            memo: col(16),
            createdAtIso: col(17).isNotEmpty
                ? col(17)
                : DateTime.now().toIso8601String(),
          ),
        );
      }
    }

    if (items.isEmpty && logs.isEmpty) {
      throw const CsvFormatException(
        CsvErrorCode.unrecognized,
        'No valid HomeCare Note CSV data found.',
      );
    }

    logs.sort((a, b) => b.doneDateIso.compareTo(a.doneDateIso));
    return CsvBackupData(items: items, logs: logs);
  }
}
