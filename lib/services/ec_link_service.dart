import '../models/maintenance_item.dart';

/// Build-time affiliate tag injection (never hardcode tags in source):
/// `flutter build ipa --release --dart-define=AMAZON_ASSOCIATE_TAG=yourtag-22`
const String kAmazonAssociateTag =
    String.fromEnvironment('AMAZON_ASSOCIATE_TAG', defaultValue: '');

/// Builds safe external EC search links without embedding scraped prices
/// or requiring PA-API.
class EcLinkService {
  EcLinkService._();

  static String buildSearchQuery(MaintenanceItem item) {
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
      return '${parts.join(' ')} 消耗品';
    }

    return item.name.trim();
  }

  static Uri buildAmazonSearchUri(
    MaintenanceItem item, {
    String associateTag = kAmazonAssociateTag,
  }) {
    final query = buildSearchQuery(item);
    return Uri.https('www.amazon.co.jp', '/s', {
      'k': query,
      if (associateTag.isNotEmpty) 'tag': associateTag,
    });
  }

  static Uri buildRakutenSearchUri(MaintenanceItem item) {
    final query = buildSearchQuery(item);
    final encoded = Uri.encodeComponent(query);
    return Uri.parse('https://search.rakuten.co.jp/search/mall/$encoded/');
  }
}
