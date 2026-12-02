// Data model. Same shape as the web app, so cloud data can be shared later.
class Buy {
  final String id;
  final double qty;
  final double price;
  final double fee;
  final String date; // yyyy-MM-dd
  final String note;
  Buy({required this.id, required this.qty, required this.price, this.fee = 0, required this.date, this.note = ''});

  factory Buy.fromJson(Map<String, dynamic> j) => Buy(
        id: '${j['id']}',
        qty: _d(j['qty']),
        price: _d(j['price']),
        fee: _d(j['fee']),
        date: '${j['date'] ?? ''}',
        note: '${j['note'] ?? ''}',
      );
  Map<String, dynamic> toJson() => {'id': id, 'qty': qty, 'price': price, 'fee': fee, 'date': date, 'note': note, 'leverage': 1};
}

class Sell {
  final String id;
  final double qty;
  final double price;
  final double fee;
  final String date;
  final String note;
  Sell({required this.id, required this.qty, required this.price, this.fee = 0, required this.date, this.note = ''});

  factory Sell.fromJson(Map<String, dynamic> j) => Sell(
        id: '${j['id']}',
        qty: _d(j['qty']),
        price: _d(j['price']),
        fee: _d(j['fee']),
        date: '${j['date'] ?? ''}',
        note: '${j['note'] ?? ''}',
      );
  Map<String, dynamic> toJson() => {'id': id, 'qty': qty, 'price': price, 'fee': fee, 'date': date, 'note': note};
}

class Holding {
  final String coinId;
  String name;
  String symbol;
  String image;
  List<Buy> buys;
  List<Sell> sells;
  double? sl;
  double? tp;
  Map<String, dynamic> extra; // fields this app does not use (kept so nothing is lost)

  Holding({
    required this.coinId,
    required this.name,
    required this.symbol,
    this.image = '',
    List<Buy>? buys,
    List<Sell>? sells,
    this.sl,
    this.tp,
    Map<String, dynamic>? extra,
  })  : buys = buys ?? [],
        sells = sells ?? [],
        extra = extra ?? {};

  factory Holding.fromJson(Map<String, dynamic> j) {
    const known = {'coinId', 'name', 'symbol', 'image', 'buys', 'sells', 'sl', 'tp', 'posType'};
    final extra = <String, dynamic>{};
    j.forEach((k, v) {
      if (!known.contains(k)) extra[k] = v;
    });
    final slv = _d(j['sl']);
    final tpv = _d(j['tp']);
    return Holding(
      coinId: '${j['coinId']}',
      name: '${j['name'] ?? j['coinId']}',
      symbol: '${j['symbol'] ?? ''}',
      image: '${j['image'] ?? ''}',
      buys: ((j['buys'] as List?) ?? []).map((e) => Buy.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      sells: ((j['sells'] as List?) ?? []).map((e) => Sell.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      sl: slv > 0 ? slv : null,
      tp: tpv > 0 ? tpv : null,
      extra: extra,
    );
  }

  Map<String, dynamic> toJson() => {
        ...extra,
        'coinId': coinId,
        'name': name,
        'symbol': symbol,
        'image': image,
        'posType': 'spot',
        'buys': buys.map((e) => e.toJson()).toList(),
        'sells': sells.map((e) => e.toJson()).toList(),
        'sl': sl ?? 0,
        'tp': tp ?? 0,
      };
}

class PriceInfo {
  final double usd;
  final double? change24h;
  final List<double> spark;
  PriceInfo(this.usd, this.change24h, this.spark);
}

double _d(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse('${v ?? ''}') ?? 0;
}
