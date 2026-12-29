import '../models/maintenance_item.dart';

/// Build-time affiliate tag injection (never hardcode tags in source):
/// `flutter build ipa --release --dart-define=AMAZON_ASSOCIATE_TAG=yourtag-22`
const String kAmazonAssociateTag =
    String.fromEnvironment('AMAZON_ASSOCIATE_TAG', defaultValue: '');

/// Optional US Amazon Associates tag for English users:
/// `--dart-define=AMAZON_US_ASSOCIATE_TAG=yourtag-20`
const String kAmazonUsAssociateTag =
    String.fromEnvironment('AMAZON_US_ASSOCIATE_TAG', defaultValue: '');

/// Builds safe external EC search links without embedding scraped prices
/// or requiring PA-API.
class EcLinkService {
  EcLinkService._();

  static String buildSearchQuery(
    MaintenanceItem item, {
    bool isEnglish = false,
  }) {
    final keyword = item.searchKeyword.trim();
    if (keyword.isNotEmpty) return keyword;

    final consumable = item.consumableModel.trim();
    if (consumable.isNotEmpty) {
      final clean = consumable.split('（').first.split('(').first.trim();
      return clean.isNotEmpty ? clean : consumable;
    }

    final parts = <String>[
      if (item.manufacturer.trim().isNotEmpty) item.manufacturer.trim(),
      if (item.modelNumber.trim().isNotEmpty) item.modelNumber.trim(),
    ];
    if (parts.isNotEmpty) {
      return isEnglish
          ? '${parts.join(' ')} replacement'
          : '${parts.join(' ')} 消耗品';
    }

    return item.name.trim();
  }

  static Uri buildAmazonSearchUri(
    MaintenanceItem item, {
    String? associateTag,
    bool isEnglish = false,
  }) {
    final query = buildSearchQuery(item, isEnglish: isEnglish);
    final effectiveTag = associateTag ??
        (isEnglish ? kAmazonUsAssociateTag : kAmazonAssociateTag);
    final host = isEnglish ? 'www.amazon.com' : 'www.amazon.co.jp';
    return Uri.https(host, '/s', {
      'k': query,
      if (effectiveTag.isNotEmpty) 'tag': effectiveTag,
    });
  }

  static Uri buildRakutenSearchUri(MaintenanceItem item) {
    final query = buildSearchQuery(item, isEnglish: false);
    final encoded = Uri.encodeComponent(query);
    return Uri.parse('https://search.rakuten.co.jp/search/mall/$encoded/');
  }
}
