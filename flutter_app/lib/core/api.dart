import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

class RateLimited implements Exception {
  @override
  String toString() => 'Rate limited by CoinGecko. Try again later.';
}

class CoinHit {
  final String id;
  final String name;
  final String symbol;
  final String image;
  CoinHit(this.id, this.name, this.symbol, this.image);
}

class Api {
  static const _base = 'https://api.coingecko.com/api/v3';
  static const _key = 'CG-gT6X7UDgrGNwCRPdz4Whsjjh'; // CoinGecko demo key (same as the web app)

  static Future<dynamic> _get(String path, [int attempt = 0]) async {
    final sep = path.contains('?') ? '&' : '?';
    final uri = Uri.parse('$_base$path${sep}x_cg_demo_api_key=$_key');
    try {
      final r = await http.get(uri).timeout(const Duration(seconds: 20));
      if (r.statusCode == 429) {
        if (attempt < 3) {
          await Future.delayed(Duration(seconds: 5 * (attempt + 1)));
          return _get(path, attempt + 1);
        }
        throw RateLimited();
      }
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      return jsonDecode(r.body);
    } on RateLimited {
      rethrow;
    } catch (e) {
      if (attempt < 2) {
        await Future.delayed(const Duration(seconds: 2));
        return _get(path, attempt + 1);
      }
      rethrow;
    }
  }

  static Future<Map<String, PriceInfo>> markets(List<String> ids) async {
    if (ids.isEmpty) return {};
    final j = await _get('/coins/markets?vs_currency=usd&ids=${ids.join(',')}&sparkline=true&price_change_percentage=24h&per_page=250');
    final out = <String, PriceInfo>{};
    for (final r in (j as List)) {
      final m = Map<String, dynamic>.from(r as Map);
      final price = (m['current_price'] as num?)?.toDouble();
      if (price == null) continue;
      final spark = ((m['sparkline_in_7d']?['price'] as List?) ?? []).map((e) => (e as num).toDouble()).toList();
      final ch = (m['price_change_percentage_24h_in_currency'] ?? m['price_change_percentage_24h']) as num?;
      out['${m['id']}'] = PriceInfo(price, ch?.toDouble(), spark);
    }
    return out;
  }

  static Future<List<CoinHit>> search(String q) async {
    final j = await _get('/search?query=${Uri.encodeQueryComponent(q)}');
    final coins = (j['coins'] as List?) ?? [];
    return coins.take(12).map((c) {
      final m = Map<String, dynamic>.from(c as Map);
      return CoinHit('${m['id']}', '${m['name']}', '${m['symbol']}'.toUpperCase(), '${m['large'] ?? m['thumb'] ?? ''}');
    }).toList();
  }

  static Future<double?> bdtRate() async {
    final j = await _get('/simple/price?ids=tether&vs_currencies=bdt');
    final v = j['tether']?['bdt'];
    return v is num && v > 0 ? v.toDouble() : null;
  }
}
