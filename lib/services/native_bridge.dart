import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.fuelflow.glass/native');

  static Future<Map<String, dynamic>> loadStore() async {
    try {
      final raw = await _channel.invokeMethod<String>('loadStore');
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return {};
  }

  static Future<void> saveStore(Map<String, dynamic> data) async {
    try {
      await _channel.invokeMethod('saveStore', {'data': jsonEncode(data)});
    } catch (_) {}
  }

  static Future<bool> shareText(String title, String text) async {
    try {
      final ok = await _channel.invokeMethod<bool>('shareText', {
        'title': title,
        'text': text,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openUrl(String url) async {
    try {
      final ok = await _channel.invokeMethod<bool>('openUrl', {'url': url});
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, double>?> fetchOnlineEstimate(String city) async {
    try {
      final uri = Uri.parse(
        'https://fuelflow-glass-app.vercel.app/api/fuel-price?city=${Uri.encodeQueryComponent(city)}',
      );
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body);
      if (json is Map && json['prices'] is Map) {
        final prices = json['prices'] as Map;
        final out = <String, double>{};
        for (final entry in prices.entries) {
          final v = entry.value;
          if (v is num && v > 0) out[entry.key.toString()] = v.toDouble();
        }
        return out.isEmpty ? null : out;
      }
    } catch (_) {}
    return null;
  }
}
