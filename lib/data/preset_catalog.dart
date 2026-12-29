import '../models/maintenance_item.dart';

class PresetTemplate {
  const PresetTemplate({
    required this.key,
    required this.name,
    required this.roomId,
    required this.cycleValue,
    required this.cycleUnit,
    required this.defaultCostCategory,
    this.searchKeyword = '',
    this.memo = '',
    this.popular = false,
    this.defaultSelected = false,
  });

  final String key;
  final String name;
  final String roomId;
  final int cycleValue;
  final CycleUnit cycleUnit;
  final CostCategory defaultCostCategory;
  final String searchKeyword;
  final String memo;
  final bool popular;
  final bool defaultSelected;

  String get cycleLabel => '$cycleValue${cycleUnit.everyLabel}';
}

/// Curated home maintenance presets for 1-tap onboarding.
/// Top 7 items (`popular: true`) appear first matching Screen 4.
const List<PresetTemplate> kMaintenancePresets = [
  PresetTemplate(
    key: 'ac_filter',
    name: 'エアコンフィルター掃除',
    roomId: 'hvac',
    cycleValue: 2,
    cycleUnit: CycleUnit.weeks,
    defaultCostCategory: CostCategory.cleaning,
    searchKeyword: 'エアコン フィルター',
    memo: '冷暖房シーズンは2週間ごとが目安です',
    popular: true,
    defaultSelected: true,
  ),
  PresetTemplate(
    key: 'washing_tub',
    name: '洗濯槽クリーナー洗浄',
    roomId: 'bath',
    cycleValue: 2,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.cleaning,
    searchKeyword: '洗濯槽クリーナー',
    memo: '塩素系・酸素系を使い分けてカビ対策',
    popular: true,
    defaultSelected: true,
  ),
  PresetTemplate(
    key: 'water_purifier',
    name: '浄水器カートリッジ交換',
    roomId: 'kitchen',
    cycleValue: 4,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.consumable,
    searchKeyword: '浄水カートリッジ',
    memo: '使用量・メーカー推奨の交換周期に調整してください',
    popular: true,
    defaultSelected: true,
  ),
  PresetTemplate(
    key: 'range_hood',
    name: 'レンジフード・換気扇掃除',
    roomId: 'kitchen',
    cycleValue: 3,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.cleaning,
    searchKeyword: 'レンジフード フィルター',
    memo: '整流板と使い捨てフィルターの汚れをチェック',
    popular: true,
  ),
  PresetTemplate(
    key: 'emergency_water',
    name: '非常水・非常食の期限点検',
    roomId: 'disaster',
    cycleValue: 1,
    cycleUnit: CycleUnit.years,
    defaultCostCategory: CostCategory.disasterStock,
    searchKeyword: '保存水 2L 長期保存',
    memo: 'ローリングストックで賞味期限が近いものから消費',
    popular: true,
    defaultSelected: true,
  ),
  PresetTemplate(
    key: 'vent_24h',
    name: '24時間換気フィルター交換',
    roomId: 'hvac',
    cycleValue: 6,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.consumable,
    searchKeyword: '24時間換気 フィルター',
    memo: '給気口のサイズ・型番をメモしておくと便利です',
    popular: true,
  ),
  PresetTemplate(
    key: 'fridge_ice',
    name: '冷蔵庫の製氷機洗浄',
    roomId: 'kitchen',
    cycleValue: 3,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.cleaning,
    searchKeyword: '製氷機 クリーナー 浄水フィルター',
    memo: '給水タンクと浄水フィルターもあわせて確認',
    popular: true,
  ),
  PresetTemplate(
    key: 'bath_drain',
    name: '浴室・排水口のカビ予防',
    roomId: 'bath',
    cycleValue: 1,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.cleaning,
    searchKeyword: '浴室 防カビ燻煙剤',
    memo: '排水トラップのぬめり取りとパッキン点検',
  ),
  PresetTemplate(
    key: 'air_purifier',
    name: '空気清浄機フィルター点検',
    roomId: 'living',
    cycleValue: 1,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.consumable,
    searchKeyword: '空気清浄機 フィルター',
    memo: 'プレフィルターのホコリ吸引と加湿トレー洗浄',
  ),
  PresetTemplate(
    key: 'smoke_alarm',
    name: '火災警報器・電池点検',
    roomId: 'disaster',
    cycleValue: 1,
    cycleUnit: CycleUnit.years,
    defaultCostCategory: CostCategory.disasterStock,
    searchKeyword: '火災警報器 電池',
    memo: '点検ボタンで動作確認。本体寿命は10年が目安',
  ),
  PresetTemplate(
    key: 'emergency_battery',
    name: '懐中電灯・乾電池の点検',
    roomId: 'disaster',
    cycleValue: 6,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.disasterStock,
    searchKeyword: '防災 乾電池 単3 単4',
    memo: 'モバイルバッテリーの充電残量もあわせて確認',
  ),
  PresetTemplate(
    key: 'dishwasher_clean',
    name: '食洗機の庫内洗浄',
    roomId: 'kitchen',
    cycleValue: 1,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.cleaning,
    searchKeyword: '食洗機 庫内クリーナー',
    memo: '残菜フィルターとノズルの詰まりも確認',
  ),
  PresetTemplate(
    key: 'vacuum_filter',
    name: '掃除機フィルター・ブラシ手入れ',
    roomId: 'living',
    cycleValue: 1,
    cycleUnit: CycleUnit.months,
    defaultCostCategory: CostCategory.consumable,
    searchKeyword: '掃除機 交換フィルター 紙パック',
    memo: '回転ブラシの絡み取りと紙パック残量チェック',
  ),
  PresetTemplate(
    key: 'bedding_dust',
    name: '布団・マットレス乾燥＆ケア',
    roomId: 'living',
    cycleValue: 2,
    cycleUnit: CycleUnit.weeks,
    defaultCostCategory: CostCategory.cleaning,
    searchKeyword: 'ダニ取りシート',
    memo: '裏返し・換気とあわせて湿気対策',
  ),
  PresetTemplate(
    key: 'appliance_warranty',
    name: '家電の保証期限まとめ点検',
    roomId: 'appliance',
    cycleValue: 1,
    cycleUnit: CycleUnit.years,
    defaultCostCategory: CostCategory.repair,
    memo: '延長保証の期限が近い家電の異音・不具合を確認',
  ),
];
