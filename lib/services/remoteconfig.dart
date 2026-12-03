import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

class RemoteConfigService {
  static final _remoteConfig = FirebaseRemoteConfig.instance;

  // =====================================
  // CATALOG SWITCH (set in Firebase Console → Remote Config)
  //   catalog_source    "woo" (default) | "node"
  //   catalog_api_url   Gladskin backend, e.g. https://api-12v1.gladskin.in/api
  //   order_cancel_via  "firestore" (default) | "node"
  // Defaults keep the app exactly as before until the switch is flipped.
  // =====================================
  static const String defaultCatalogApiUrl =
      'https://api-12v1.gladskin.in/api';

  static Future<void> init() async {
    await _remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(minutes: 5),
      ),
    );

    try {
      await _remoteConfig.setDefaults(const {
        'catalog_source': 'woo',
        'catalog_api_url': defaultCatalogApiUrl,
        'order_cancel_via': 'firestore',
      });
    } catch (e) {
      debugPrint('RemoteConfig defaults error: $e');
    }

    await _remoteConfig.fetchAndActivate();
  }

  static String getProductCategories() {
    return _remoteConfig.getString('productcategories');
  }

  /// true → products, categories, search and stock come from the Gladskin backend.
  static bool get catalogFromNode {
    try {
      return _remoteConfig.getString('catalog_source').trim().toLowerCase() ==
          'node';
    } catch (_) {
      return false;
    }
  }

  /// Gladskin backend base URL (without trailing slash).
  static String get catalogApiUrl {
    try {
      final url = _remoteConfig.getString('catalog_api_url').trim();
      if (url.startsWith('https://')) {
        return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
      }
    } catch (_) {}
    return defaultCatalogApiUrl;
  }

  /// true → order cancel goes through the backend (keeps WooCommerce in step).
  static bool get cancelViaNode {
    try {
      return _remoteConfig.getString('order_cancel_via').trim().toLowerCase() ==
          'node';
    } catch (_) {
      return false;
    }
  }
}
