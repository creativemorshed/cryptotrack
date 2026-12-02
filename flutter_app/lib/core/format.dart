import 'package:intl/intl.dart';
import 'app_state.dart';

final _usd2 = NumberFormat('#,##0.00', 'en_US');
final _usd4 = NumberFormat('#,##0.0000', 'en_US');
final _bdt0 = NumberFormat('#,##,##0', 'en_IN');
final _bdt2 = NumberFormat('#,##,##0.00', 'en_IN');
final _day = DateFormat('yyyy-MM-dd');

String todayIso() => _day.format(DateTime.now());
String isoOf(DateTime d) => _day.format(d);

String numStr(double v) {
  // quantity: up to 8 decimals, no trailing zeros, K/M for big values
  if (v.abs() >= 1e6) return '${(v / 1e6).toStringAsFixed(2)}M';
  if (v.abs() >= 1e4) return '${(v / 1e3).toStringAsFixed(2)}K';
  var s = v.toStringAsFixed(v.abs() >= 1 ? 4 : 8);
  if (s.contains('.')) s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  return s;
}

String pctStr(double v) => '${v > 0 ? '+' : ''}${v.toStringAsFixed(2)}%';

String _priceUsd(double v) {
  final a = v.abs();
  if (a >= 1) return _usd2.format(a);
  if (a >= 0.01) return _usd4.format(a);
  var s = a.toStringAsFixed(8);
  s = s.replaceFirst(RegExp(r'0+$'), '');
  return s.endsWith('.') ? '${s}0' : s;
}

/// A price in USD (used in sheets and details).
String usdPrice(double v) => '${v < 0 ? '-' : ''}\$${_priceUsd(v)}';

/// Money in the chosen display currency (main screen).
String money(AppState s, double v, {bool sign = false}) {
  final neg = v < 0;
  final a = v.abs();
  String body;
  if (s.showBdt) {
    final t = a * s.rate;
    body = '৳${t >= 100 ? _bdt0.format(t.round()) : _bdt2.format(t)}';
  } else {
    body = '\$${a >= 1 || a == 0 ? _usd2.format(a) : _priceUsd(a)}';
  }
  if (neg) return '-$body';
  return sign && v > 0 ? '+$body' : body;
}

/// A coin price in the chosen display currency.
String priceIn(AppState s, double v) {
  if (s.showBdt) {
    final t = v * s.rate;
    return '৳${t >= 1 ? _bdt2.format(t) : _priceUsd(t)}';
  }
  return usdPrice(v);
}
