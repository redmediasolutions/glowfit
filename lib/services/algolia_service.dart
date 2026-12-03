import 'package:algoliasearch/algoliasearch.dart';
import 'package:glowfit/services/gladskin_api.dart';
import 'package:glowfit/services/remoteconfig.dart';

class AlgoliaService {

  static const String appId =
      'U50GIUJMNN';

  static const String apiKey =
      'cfc0d2e5c91c0de8a315463fe219b236';

  static const String productsIndex =
      'products';

  static final SearchClient client =
      SearchClient(
    appId: appId,
    apiKey: apiKey,
  );

  static Future<List<Map<String, dynamic>>>
    searchProducts(
  String query,
) async {

  if (query.trim().isEmpty) {
    return [];
  }

  // Gladskin backend search (when the catalog is switched to Node);
  // falls back to Algolia if the backend can't be reached.
  if (RemoteConfigService.catalogFromNode) {
    try {
      final data = await GladskinApi.catalogGet('search', {
        'q': query.trim(),
        'limit': '20',
      });
      if (data is List) {
        return data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      GladskinApi.log('search → Algolia fallback ($e)');
    }
  }

  try {

    final response =
        await client.search(
      searchMethodParams:
          SearchMethodParams(
        requests: [

          SearchForHits(
            indexName:
                productsIndex,

            query: query,

            hitsPerPage: 20,
          ),
        ],
      ),
    );

    // =====================================
    // EXTRACT RESULTS SAFELY
    // =====================================

    final results =
        response.toJson()['results']
            as List;

    if (results.isEmpty) {
      return [];
    }

    final firstResult =
        results.first
            as Map<String, dynamic>;

    final hits =
        firstResult['hits']
            as List;

    return hits
        .map(
          (e) => Map<String, dynamic>.from(e),
        )
        .toList();

  } catch (e) {

    print(
      'Algolia search error: $e',
    );

    return [];
  }
}
}