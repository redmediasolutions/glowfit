import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:glowfit/services/remoteconfig.dart';
import 'package:http/http.dart' as http;

/// Calls to the Gladskin backend (Node.js). No secret keys live in the app:
/// the catalog is public and customer actions use the signed-in user's Firebase token.
class GladskinApi {
  static final http.Client _client = http.Client();
  static const Duration _timeout = Duration(seconds: 12);

  static String get _base => RemoteConfigService.catalogApiUrl;

  /// GET {base}/catalog/v1/{endpoint}?query → decoded JSON. Throws on any failure.
  static Future<dynamic> catalogGet(
    String endpoint, [
    Map<String, String>? query,
  ]) async {
    final uri = Uri.parse('$_base/catalog/v1/$endpoint').replace(
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(_timeout);
    if (response.statusCode == 404) {
      throw GladskinApiNotFound();
    }
    if (response.statusCode != 200) {
      throw Exception('Gladskin API ${response.statusCode} on $endpoint');
    }
    return jsonDecode(response.body);
  }

  /// POST {base}/catalog/v1/{endpoint} → `data` of the response. Throws on any failure.
  static Future<dynamic> catalogPost(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final response = await _client
        .post(
          Uri.parse('$_base/catalog/v1/$endpoint'),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Gladskin API ${response.statusCode} on $endpoint');
    }
    final decoded = jsonDecode(response.body);
    return decoded is Map ? decoded['data'] : decoded;
  }

  /// Cancel an order as the signed-in customer.
  /// Returns null on success, or the message to show when the server refused.
  /// Throws only when the server couldn't be reached (caller may fall back).
  static Future<String?> cancelOrder(String orderId, {String? reason}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 'Please sign in again.';
    final token = await user.getIdToken();
    final response = await _client
        .post(
          Uri.parse('$_base/app/v1/orders/$orderId/cancel'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({if (reason != null) 'reason': reason}),
        )
        .timeout(_timeout);
    if (response.statusCode == 200) return null;
    if (response.statusCode >= 500) {
      throw Exception('Gladskin API ${response.statusCode} on cancel');
    }
    try {
      final body = jsonDecode(response.body);
      return (body is Map && body['message'] != null)
          ? body['message'].toString()
          : 'This order can\'t be cancelled.';
    } catch (_) {
      return 'This order can\'t be cancelled.';
    }
  }

  static void log(String message) => debugPrint('🟢 [GladskinApi] $message');
}

class GladskinApiNotFound implements Exception {}
