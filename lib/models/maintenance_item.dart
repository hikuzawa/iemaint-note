enum CycleUnit {
  days('days', '日', '日ごと'),
  weeks('weeks', '週間', '週間ごと'),
  months('months', 'か月', 'か月ごと'),
  years('years', '年', '年ごと');

  const CycleUnit(this.id, this.unitLabel, this.everyLabel);

  final String id;
  final String unitLabel;
  final String everyLabel;

  static CycleUnit fromId(String raw) {
    final lower = raw.trim().toLowerCase();
    for (final u in CycleUnit.values) {
      if (u.id == lower || u.unitLabel == raw) return u;
    }
    return CycleUnit.months;
  }
}

enum CostCategory {
  consumable('consumable', '消耗品・フィルター'),
  disasterStock('disaster_stock', '防災備蓄の入替'),
  cleaning('cleaning', '清掃・洗剤・メンテ'),
  repair('repair', '修理・部品交換');

  const CostCategory(this.id, this.label);

  final String id;
  final String label;

  static CostCategory fromId(String raw) {
    final lower = raw.trim().toLowerCase();
    for (final c in CostCategory.values) {
      if (c.id == lower || c.label == raw) return c;
    }
    return CostCategory.consumable;
  }
}

enum EcPreference {
  both('both', 'Amazon / 楽天'),
  amazon('amazon', 'Amazon優先'),
  rakuten('rakuten', '楽天優先');

  const EcPreference(this.id, this.label);

  final String id;
  final String label;

  static EcPreference fromId(String raw) {
    for (final e in EcPreference.values) {
      if (e.id == raw) return e;
    }
    return EcPreference.both;
  }
}

enum AppLanguage {
  system('system'),
  ja('ja'),
  en('en');

  const AppLanguage(this.id);

  final String id;

  static AppLanguage fromId(String raw) {
    for (final lang in AppLanguage.values) {
      if (lang.id == raw) return lang;
    }
    return AppLanguage.system;
  }
}

class RoomDefinition {
  const RoomDefinition({
    required this.id,
    required this.name,
    required this.shortName,
    required this.iconKey,
    this.isBuiltIn = false,
  });

  final String id;
  final String name;
  final String shortName;
  final String iconKey;
  final bool isBuiltIn;

  RoomDefinition copyWith({
    String? id,
    String? name,
    String? shortName,
    String? iconKey,
    bool? isBuiltIn,
  }) {
    return RoomDefinition(
      id: id ?? this.id,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      iconKey: iconKey ?? this.iconKey,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shortName': shortName,
        'iconKey': iconKey,
        'isBuiltIn': isBuiltIn,
      };

  factory RoomDefinition.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? 'その他').toString();
    return RoomDefinition(
      id: (json['id'] ?? 'custom').toString(),
      name: name,
      shortName: (json['shortName'] ?? name).toString(),
      iconKey: (json['iconKey'] ?? 'custom').toString(),
      isBuiltIn: json['isBuiltIn'] == true,
    );
  }

  static const List<RoomDefinition> kDefaultRooms = [
    RoomDefinition(
      id: 'kitchen',
      name: 'キッチン',
      shortName: 'キッチン',
      iconKey: 'kitchen',
      isBuiltIn: true,
    ),
    RoomDefinition(
      id: 'bath',
      name: '浴室・洗面',
      shortName: '浴室',
      iconKey: 'bath',
      isBuiltIn: true,
    ),
    RoomDefinition(
      id: 'living',
      name: 'リビング',
      shortName: 'リビング',
      iconKey: 'living',
      isBuiltIn: true,
    ),
    RoomDefinition(
      id: 'hvac',
      name: '空調・換気',
      shortName: '空調',
      iconKey: 'hvac',
      isBuiltIn: true,
    ),
    RoomDefinition(
      id: 'disaster',
      name: '防災備蓄',
      shortName: '防災',
      iconKey: 'disaster',
      isBuiltIn: true,
    ),
    RoomDefinition(
      id: 'appliance',
      name: '家電・保証',
      shortName: '家電',
      iconKey: 'appliance',
      isBuiltIn: true,
    ),
  ];

  static RoomDefinition findById(List<RoomDefinition> rooms, String id) {
    for (final room in rooms) {
      if (room.id == id) return room;
    }
    return rooms.isNotEmpty ? rooms.first : kDefaultRooms.first;
  }
}

class MaintenanceItem {
  const MaintenanceItem({
    required this.id,
    required this.name,
    required this.roomId,
    required this.cycleValue,
    required this.cycleUnit,
    required this.nextDueIso,
    this.lastDoneIso,
    this.manufacturer = '',
    this.modelNumber = '',
    this.consumableModel = '',
    this.searchKeyword = '',
    this.warrantyEndIso,
    this.photoPaths = const [],
    this.defaultCostCategory = CostCategory.consumable,
    this.memo = '',
    required this.createdAtIso,
  });

  final String id;
  final String name;
  final String roomId;
  final int cycleValue;
  final CycleUnit cycleUnit;
  final String nextDueIso;
  final String? lastDoneIso;
  final String manufacturer;
  final String modelNumber;
  final String consumableModel;
  final String searchKeyword;
  final String? warrantyEndIso;
  final List<String> photoPaths;
  final CostCategory defaultCostCategory;
  final String memo;
  final String createdAtIso;

  String get cycleLabel => '$cycleValue${cycleUnit.everyLabel}';

  String get shortHint {
    if (consumableModel.trim().isNotEmpty) {
      return '適合: ${consumableModel.trim()}';
    }
    if (modelNumber.trim().isNotEmpty) {
      return '型番: ${modelNumber.trim()}';
    }
    return cycleLabel;
  }

  MaintenanceItem copyWith({
    String? id,
    String? name,
    String? roomId,
    int? cycleValue,
    CycleUnit? cycleUnit,
    String? nextDueIso,
    String? lastDoneIso,
    bool clearLastDone = false,
    String? manufacturer,
    String? modelNumber,
    String? consumableModel,
    String? searchKeyword,
    String? warrantyEndIso,
    bool clearWarrantyEnd = false,
    List<String>? photoPaths,
    CostCategory? defaultCostCategory,
    String? memo,
    String? createdAtIso,
  }) {
    return MaintenanceItem(
      id: id ?? this.id,
      name: name ?? this.name,
      roomId: roomId ?? this.roomId,
      cycleValue: cycleValue ?? this.cycleValue,
      cycleUnit: cycleUnit ?? this.cycleUnit,
      nextDueIso: nextDueIso ?? this.nextDueIso,
      lastDoneIso: clearLastDone ? null : (lastDoneIso ?? this.lastDoneIso),
      manufacturer: manufacturer ?? this.manufacturer,
      modelNumber: modelNumber ?? this.modelNumber,
      consumableModel: consumableModel ?? this.consumableModel,
      searchKeyword: searchKeyword ?? this.searchKeyword,
      warrantyEndIso:
          clearWarrantyEnd ? null : (warrantyEndIso ?? this.warrantyEndIso),
      photoPaths: photoPaths ?? this.photoPaths,
      defaultCostCategory: defaultCostCategory ?? this.defaultCostCategory,
      memo: memo ?? this.memo,
      createdAtIso: createdAtIso ?? this.createdAtIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'roomId': roomId,
        'cycleValue': cycleValue,
        'cycleUnit': cycleUnit.id,
        'nextDueIso': nextDueIso,
        'lastDoneIso': lastDoneIso,
        'manufacturer': manufacturer,
        'modelNumber': modelNumber,
        'consumableModel': consumableModel,
        'searchKeyword': searchKeyword,
        'warrantyEndIso': warrantyEndIso,
        'photoPaths': photoPaths,
        'defaultCostCategory': defaultCostCategory.id,
        'memo': memo,
        'createdAtIso': createdAtIso,
      };

  factory MaintenanceItem.fromJson(Map<String, dynamic> json) {
    final rawPhotos = json['photoPaths'];
    final photos = rawPhotos is List
        ? rawPhotos.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    final parsedCycle = json['cycleValue'];
    final cycleValue = parsedCycle is int
        ? parsedCycle
        : int.tryParse('$parsedCycle') ?? 1;

    return MaintenanceItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      roomId: (json['roomId'] ?? 'kitchen').toString(),
      cycleValue: cycleValue < 1 ? 1 : cycleValue,
      cycleUnit: CycleUnit.fromId((json['cycleUnit'] ?? 'months').toString()),
      nextDueIso: (json['nextDueIso'] ?? '').toString(),
      lastDoneIso: _nullableString(json['lastDoneIso']),
      manufacturer: (json['manufacturer'] ?? '').toString(),
      modelNumber: (json['modelNumber'] ?? '').toString(),
      consumableModel: (json['consumableModel'] ?? '').toString(),
      searchKeyword: (json['searchKeyword'] ?? '').toString(),
      warrantyEndIso: _nullableString(json['warrantyEndIso']),
      photoPaths: photos,
      defaultCostCategory:
          CostCategory.fromId((json['defaultCostCategory'] ?? '').toString()),
      memo: (json['memo'] ?? '').toString(),
      createdAtIso: (json['createdAtIso'] ?? '').toString(),
    );
  }
}

class MaintenanceLog {
  const MaintenanceLog({
    required this.id,
    this.itemId,
    required this.doneDateIso,
    required this.title,
    this.costYen = 0,
    this.costCategory = CostCategory.cleaning,
    this.memo = '',
    required this.createdAtIso,
  });

  final String id;
  final String? itemId;
  final String doneDateIso;
  final String title;
  final int costYen;
  final CostCategory costCategory;
  final String memo;
  final String createdAtIso;

  MaintenanceLog copyWith({
    String? id,
    String? itemId,
    bool clearItemId = false,
    String? doneDateIso,
    String? title,
    int? costYen,
    CostCategory? costCategory,
    String? memo,
    String? createdAtIso,
  }) {
    return MaintenanceLog(
      id: id ?? this.id,
      itemId: clearItemId ? null : (itemId ?? this.itemId),
      doneDateIso: doneDateIso ?? this.doneDateIso,
      title: title ?? this.title,
      costYen: costYen ?? this.costYen,
      costCategory: costCategory ?? this.costCategory,
      memo: memo ?? this.memo,
      createdAtIso: createdAtIso ?? this.createdAtIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'itemId': itemId,
        'doneDateIso': doneDateIso,
        'title': title,
        'costYen': costYen,
        'costCategory': costCategory.id,
        'memo': memo,
        'createdAtIso': createdAtIso,
      };

  factory MaintenanceLog.fromJson(Map<String, dynamic> json) {
    final rawCost = json['costYen'];
    final costYen =
        rawCost is int ? rawCost : int.tryParse('$rawCost') ?? 0;
    return MaintenanceLog(
      id: (json['id'] ?? '').toString(),
      itemId: _nullableString(json['itemId']),
      doneDateIso: (json['doneDateIso'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      costYen: costYen < 0 ? 0 : costYen,
      costCategory:
          CostCategory.fromId((json['costCategory'] ?? '').toString()),
      memo: (json['memo'] ?? '').toString(),
      createdAtIso: (json['createdAtIso'] ?? '').toString(),
    );
  }
}

class AppSettings {
  const AppSettings({
    this.notificationsEnabled = true,
    this.reminderHour = 9,
    this.preReminderDays = 3,
    this.overdueReminderEnabled = true,
    this.preferredEc = EcPreference.both,
    this.weekStartSunday = true,
    this.language = AppLanguage.system,
    this.rooms = RoomDefinition.kDefaultRooms,
  });

  final bool notificationsEnabled;
  final int reminderHour;
  final int preReminderDays;
  final bool overdueReminderEnabled;
  final EcPreference preferredEc;
  final bool weekStartSunday;
  final AppLanguage language;
  final List<RoomDefinition> rooms;

  String get preReminderLabel {
    if (preReminderDays <= 0) return '当日のみ';
    return '$preReminderDays日前・当日';
  }

  AppSettings copyWith({
    bool? notificationsEnabled,
    int? reminderHour,
    int? preReminderDays,
    bool? overdueReminderEnabled,
    EcPreference? preferredEc,
    bool? weekStartSunday,
    AppLanguage? language,
    List<RoomDefinition>? rooms,
  }) {
    return AppSettings(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      preReminderDays: preReminderDays ?? this.preReminderDays,
      overdueReminderEnabled:
          overdueReminderEnabled ?? this.overdueReminderEnabled,
      preferredEc: preferredEc ?? this.preferredEc,
      weekStartSunday: weekStartSunday ?? this.weekStartSunday,
      language: language ?? this.language,
      rooms: rooms ?? this.rooms,
    );
  }

  Map<String, dynamic> toJson() => {
        'notificationsEnabled': notificationsEnabled,
        'reminderHour': reminderHour,
        'preReminderDays': preReminderDays,
        'overdueReminderEnabled': overdueReminderEnabled,
        'preferredEc': preferredEc.id,
        'weekStartSunday': weekStartSunday,
        'language': language.id,
        'rooms': rooms.map((r) => r.toJson()).toList(),
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawRooms = json['rooms'];
    final rooms = rawRooms is List && rawRooms.isNotEmpty
        ? rawRooms
            .whereType<Map<String, dynamic>>()
            .map(RoomDefinition.fromJson)
            .toList()
        : RoomDefinition.kDefaultRooms;

    final rawHour = json['reminderHour'];
    final hour = rawHour is int ? rawHour : int.tryParse('$rawHour') ?? 9;
    final rawPre = json['preReminderDays'];
    final preDays = rawPre is int ? rawPre : int.tryParse('$rawPre') ?? 3;

    return AppSettings(
      notificationsEnabled: json['notificationsEnabled'] != false,
      reminderHour: hour.clamp(6, 22),
      preReminderDays: preDays.clamp(0, 14),
      overdueReminderEnabled: json['overdueReminderEnabled'] != false,
      preferredEc:
          EcPreference.fromId((json['preferredEc'] ?? 'both').toString()),
      weekStartSunday: json['weekStartSunday'] != false,
      language: AppLanguage.fromId((json['language'] ?? 'system').toString()),
      rooms: rooms.isNotEmpty ? rooms : RoomDefinition.kDefaultRooms,
    );
  }
}

String? _nullableString(Object? raw) {
  if (raw == null) return null;
  final s = raw.toString().trim();
  return s.isEmpty ? null : s;
}
