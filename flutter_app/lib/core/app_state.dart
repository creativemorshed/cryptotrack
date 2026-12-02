import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'calc.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  List<Holding> holdings = [];
  Map<String, PriceInfo> prices = {};
  ThemeMode themeMode = ThemeMode.system;
  String currency = 'USD'; // USD or BDT
  double? bdtRate;
  double defaultFeePct = 0;
  String sortKey = 'value'; // value | pct | name
  bool sortAsc = false;
  DateTime? updatedAt;
  bool refreshing = false;
  String? error;
  bool loaded = false;

  SharedPreferences? _sp;
  Timer? _timer;

  List<Holding> get open => holdings.where((h) => dca(h).open).toList();

  Future<void> load() async {
    final sp = await SharedPreferences.getInstance();
    _sp = sp;
    final raw = sp.getString('holdings');
    if (raw != null) {
      try {
        holdings = (jsonDecode(raw) as List).map((e) => Holding.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      } catch (_) {
        holdings = [];
      }
    }
    themeMode = ThemeMode.values.firstWhere((m) => m.name == sp.getString('theme'), orElse: () => ThemeMode.system);
    currency = sp.getString('currency') == 'BDT' ? 'BDT' : 'USD';
    bdtRate = sp.getDouble('bdtRate');
    defaultFeePct = sp.getDouble('feePct') ?? 0;
    sortKey = sp.getString('sortKey') ?? 'value';
    sortAsc = sp.getBool('sortAsc') ?? false;
    loaded = true;
    notifyListeners();
    refresh();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 2), (_) => refresh());
  }

  Future<void> saveHoldings() async {
    await _sp?.setString('holdings', jsonEncode(holdings.map((h) => h.toJson()).toList()));
  }

  Future<void> refresh() async {
    if (refreshing) return;
    final ids = open.map((h) => h.coinId).toSet().toList();
    refreshing = true;
    error = null;
    notifyListeners();
    try {
      if (ids.isNotEmpty) {
        final m = await Api.markets(ids);
        prices = {...prices, ...m};
        updatedAt = DateTime.now();
      }
      if (currency == 'BDT') {
        final r = await Api.bdtRate();
        if (r != null) {
          bdtRate = r;
          await _sp?.setDouble('bdtRate', r);
        }
      }
    } catch (e) {
      error = '$e';
    }
    refreshing = false;
    notifyListeners();
  }

  // Money shown on the main screen is converted to the chosen currency.
  double get rate => currency == 'BDT' ? (bdtRate ?? 0) : 1;
  bool get showBdt => currency == 'BDT' && (bdtRate ?? 0) > 0;

  Future<void> setTheme(ThemeMode m) async {
    themeMode = m;
    await _sp?.setString('theme', m.name);
    notifyListeners();
  }

  Future<void> setCurrency(String c) async {
    currency = c;
    await _sp?.setString('currency', c);
    notifyListeners();
    refresh();
  }

  Future<void> setFee(double v) async {
    defaultFeePct = v.clamp(0, 10).toDouble();
    await _sp?.setDouble('feePct', defaultFeePct);
    notifyListeners();
  }

  Future<void> setSort(String key) async {
    if (sortKey == key) {
      sortAsc = !sortAsc;
    } else {
      sortKey = key;
      sortAsc = key == 'name';
    }
    await _sp?.setString('sortKey', sortKey);
    await _sp?.setBool('sortAsc', sortAsc);
    notifyListeners();
  }

  List<Holding> sorted() {
    final list = open;
    final k = sortAsc ? 1 : -1;
    list.sort((a, b) {
      if (sortKey == 'name') return k * a.name.toLowerCase().compareTo(b.name.toLowerCase());
      final x = sortKey == 'pct' ? metricsOf(a, prices).pct : metricsOf(a, prices).value;
      final y = sortKey == 'pct' ? metricsOf(b, prices).pct : metricsOf(b, prices).value;
      if (x == null && y == null) return 0;
      if (x == null) return 1; // unknown values always last
      if (y == null) return -1;
      return (k * x.compareTo(y));
    });
    return list;
  }

  String newId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

  Holding? find(String coinId) {
    for (final h in holdings) {
      if (h.coinId == coinId) return h;
    }
    return null;
  }

  Future<void> addBuy(CoinHit coin, Buy buy) async {
    var h = find(coin.id);
    if (h == null) {
      h = Holding(coinId: coin.id, name: coin.name, symbol: coin.symbol, image: coin.image);
      holdings.add(h);
    }
    h.buys.add(buy);
    await saveHoldings();
    notifyListeners();
    refresh();
  }

  /// Returns an error message, or null when the sale was recorded.
  Future<String?> addSell(Holding h, Sell sell) async {
    h.sells.add(sell);
    final sumQ = h.sells.fold<double>(0, (a, s) => a + s.qty);
    if (dca(h).soldQty < sumQ * (1 - 1e-9) - eps) {
      h.sells.removeLast();
      return 'That would make a later sale bigger than what you held then. Check the date or amount.';
    }
    await saveHoldings();
    notifyListeners();
    return null;
  }

  Future<void> deleteBuy(Holding h, String id) async {
    h.buys.removeWhere((b) => b.id == id);
    if (h.buys.isEmpty) holdings.remove(h);
    await saveHoldings();
    notifyListeners();
  }

  Future<void> deleteSell(Holding h, String id) async {
    h.sells.removeWhere((s) => s.id == id);
    await saveHoldings();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
