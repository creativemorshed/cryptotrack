import 'models.dart';

// Position maths: buys and sells replayed in date order (average-cost method).
const double eps = 1e-9;

class SellInfo {
  final double real;
  final double avg;
  SellInfo(this.real, this.avg);
}

class Position {
  double qty = 0;
  double posSize = 0; // what you paid for what you still hold
  double realized = 0;
  double boughtValue = 0;
  double soldValue = 0;
  double soldQty = 0;
  double fees = 0;
  final Map<String, SellInfo> sellInfo = {};
  bool hasSells = false;

  double get avg => qty > 0 ? posSize / qty : 0;
  bool get open => qty > eps;
  bool get closed => !open && hasSells;
}

class _Ev {
  final bool isBuy;
  final String date;
  final int order;
  final Buy? buy;
  final Sell? sell;
  _Ev(this.isBuy, this.date, this.order, this.buy, this.sell);
}

Position dca(Holding h) {
  final ev = <_Ev>[];
  for (var i = 0; i < h.buys.length; i++) {
    ev.add(_Ev(true, h.buys[i].date, i, h.buys[i], null));
  }
  for (var i = 0; i < h.sells.length; i++) {
    ev.add(_Ev(false, h.sells[i].date, i, null, h.sells[i]));
  }
  ev.sort((a, b) {
    final c = a.date.compareTo(b.date);
    if (c != 0) return c;
    if (a.isBuy == b.isBuy) return a.order - b.order;
    return a.isBuy ? -1 : 1; // buys first on the same day
  });
  final p = Position();
  p.hasSells = h.sells.isNotEmpty;
  for (final e in ev) {
    if (e.isBuy) {
      final b = e.buy!;
      final fee = b.fee > 0 ? b.fee : 0.0;
      final v = b.qty * b.price + fee; // the fee is part of what you paid
      p.qty += b.qty;
      p.posSize += v;
      p.boughtValue += v;
      p.fees += fee;
    } else if (p.qty > eps) {
      final s = e.sell!;
      final q = s.qty < p.qty ? s.qty : p.qty;
      final avg = p.posSize / p.qty;
      final fee = s.fee > 0 ? s.fee : 0.0;
      final real = (s.price - avg) * q - fee;
      p.realized += real;
      p.soldValue += q * s.price - fee;
      p.soldQty += q;
      p.fees += fee;
      p.sellInfo[s.id] = SellInfo(real, avg);
      p.posSize *= (p.qty - q) / p.qty;
      p.qty -= q;
      if (p.qty <= eps) {
        p.qty = 0;
        p.posSize = 0;
      }
    }
  }
  return p;
}

class Metrics {
  final double value;
  final double? pnl;
  final double? pct;
  final double? day;
  Metrics(this.value, this.pnl, this.pct, this.day);
}

Metrics metricsOf(Holding h, Map<String, PriceInfo> prices) {
  final pi = prices[h.coinId];
  final p = pi?.usd;
  final d = dca(h);
  final double? pnl = (d.posSize > 0 && p != null && p > 0) ? p * d.qty - d.posSize : null;
  final double? pct = (d.avg > 0 && p != null && p > 0) ? (p - d.avg) / d.avg * 100 : null;
  return Metrics(d.posSize + (pnl ?? 0), pnl, pct, pi?.change24h);
}

class Totals {
  double invested = 0; // cost of what you still hold
  double value = 0;
  double pnl = 0;
  double realized = 0;
  double day = 0; // money change over the last 24h
  double get pnlPct => invested > 0 ? pnl / invested * 100 : 0;
}

Totals totalsOf(List<Holding> all, Map<String, PriceInfo> prices) {
  final t = Totals();
  for (final h in all) {
    final d = dca(h);
    t.realized += d.realized;
    if (!d.open) continue;
    final pi = prices[h.coinId];
    t.invested += d.posSize;
    if (pi == null || !(pi.usd > 0)) {
      t.value += d.posSize;
      continue;
    }
    final v = pi.usd * d.qty;
    t.value += v;
    t.pnl += v - d.posSize;
    if (pi.change24h != null) {
      final prev = v / (1 + pi.change24h! / 100);
      t.day += v - prev;
    }
  }
  return t;
}

/// The position as it was at the end of [iso] (used to check past sales).
Position stateOn(Holding h, String iso) {
  final copy = Holding(
    coinId: h.coinId,
    name: h.name,
    symbol: h.symbol,
    buys: h.buys.where((b) => b.date.compareTo(iso) <= 0).toList(),
    sells: h.sells.where((s) => s.date.compareTo(iso) <= 0).toList(),
  );
  return dca(copy);
}
