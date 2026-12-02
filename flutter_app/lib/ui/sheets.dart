import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/app_state.dart';
import '../core/calc.dart';
import '../core/format.dart';
import '../core/models.dart';
import 'theme.dart';
import 'widgets.dart';

const _numKb = TextInputType.numberWithOptions(decimal: true);

Future<void> showAddBuy(BuildContext context, AppState s, {CoinHit? coin}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (_) => _AddBuySheet(state: s, coin: coin),
  );
}

Future<void> showSell(BuildContext context, AppState s, Holding h) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SellSheet(state: s, holding: h),
  );
}

Future<void> showSettings(BuildContext context, AppState s) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _SettingsSheet(state: s),
  );
}

Future<String?> _pickDate(BuildContext context, String current) async {
  final init = DateTime.tryParse(current) ?? DateTime.now();
  final d = await showDatePicker(context: context, initialDate: init, firstDate: DateTime(2009), lastDate: DateTime.now());
  return d == null ? null : isoOf(d);
}

class _DateField extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _DateField({required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final d = await _pickDate(context, value);
        if (d != null) onChanged(d);
      },
      child: InputDecorator(
        decoration: const InputDecoration(suffixIcon: Icon(Icons.calendar_today_rounded, size: 18)),
        child: Text(value, style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}

// ───────────────────────── Add buy ─────────────────────────
class _AddBuySheet extends StatefulWidget {
  final AppState state;
  final CoinHit? coin;
  const _AddBuySheet({required this.state, this.coin});
  @override
  State<_AddBuySheet> createState() => _AddBuySheetState();
}

class _AddBuySheetState extends State<_AddBuySheet> {
  CoinHit? coin;
  final search = TextEditingController();
  final qty = TextEditingController();
  final price = TextEditingController();
  final fee = TextEditingController();
  final note = TextEditingController();
  String date = todayIso();
  List<CoinHit> results = [];
  bool searching = false;
  bool feeTouched = false;
  String? error;
  Timer? debounce;

  @override
  void initState() {
    super.initState();
    coin = widget.coin;
    if (coin != null) _loadPrice();
    qty.addListener(_autoFee);
    price.addListener(_autoFee);
  }

  @override
  void dispose() {
    debounce?.cancel();
    for (final c in [search, qty, price, fee, note]) {
      c.dispose();
    }
    super.dispose();
  }

  void _autoFee() {
    if (feeTouched) return;
    final q = double.tryParse(qty.text) ?? 0;
    final p = double.tryParse(price.text) ?? 0;
    final pct = widget.state.defaultFeePct;
    if (q > 0 && p > 0 && pct > 0) {
      fee.text = (q * p * pct / 100).toStringAsFixed(4).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    } else {
      fee.text = '';
    }
  }

  Future<void> _loadPrice() async {
    try {
      final m = await Api.markets([coin!.id]);
      final pi = m[coin!.id];
      if (pi != null && mounted && price.text.isEmpty) price.text = '${pi.usd}';
    } catch (_) {}
  }

  void _onSearch(String q) {
    debounce?.cancel();
    if (q.trim().length < 2) {
      setState(() => results = []);
      return;
    }
    debounce = Timer(const Duration(milliseconds: 450), () async {
      setState(() => searching = true);
      try {
        final r = await Api.search(q.trim());
        if (mounted) setState(() => results = r);
      } catch (e) {
        if (mounted) setState(() => error = "Couldn't search coins: $e");
      }
      if (mounted) setState(() => searching = false);
    });
  }

  Future<void> _save() async {
    final q = double.tryParse(qty.text) ?? 0;
    final p = double.tryParse(price.text) ?? 0;
    final f = double.tryParse(fee.text) ?? 0;
    if (coin == null) return setState(() => error = 'Choose a coin');
    if (!(q > 0)) return setState(() => error = 'Enter how much you bought');
    if (!(p > 0)) return setState(() => error = 'Enter the buy price');
    final nav = Navigator.of(context);
    await widget.state.addBuy(coin!, Buy(id: widget.state.newId(), qty: q, price: p, fee: f < 0 ? 0 : f, date: date, note: note.text.trim()));
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return SheetFrame(title: 'Add buy', children: [
      if (coin == null) ...[
        Labeled(
          'Coin',
          TextField(controller: search, onChanged: _onSearch, decoration: InputDecoration(hintText: 'Search (Bitcoin, ETH…)', suffixIcon: searching ? const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))) : const Icon(Icons.search_rounded))),
        ),
        for (final r in results)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CoinAvatar(image: r.image, symbol: r.symbol, color: coinColors[0], size: 34),
            title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(r.symbol),
            onTap: () {
              setState(() {
                coin = r;
                results = [];
              });
              _loadPrice();
            },
          ),
      ] else
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: p.raised, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            CoinAvatar(image: coin!.image, symbol: coin!.symbol, color: coinColors[0], size: 34),
            const SizedBox(width: 10),
            Expanded(child: Text('${coin!.name} (${coin!.symbol.toUpperCase()})', style: const TextStyle(fontWeight: FontWeight.w700))),
            if (widget.coin == null) TextButton(onPressed: () => setState(() => coin = null), child: const Text('Change')),
          ]),
        ),
      Row(children: [
        Expanded(child: Labeled('Amount', TextField(controller: qty, keyboardType: _numKb, decoration: const InputDecoration(hintText: '0')))),
        const SizedBox(width: 12),
        Expanded(child: Labeled('Buy price (USD)', TextField(controller: price, keyboardType: _numKb, decoration: const InputDecoration(hintText: '0.00')))),
      ]),
      Row(children: [
        Expanded(
          child: Labeled('Fee (USD)', TextField(controller: fee, keyboardType: _numKb, onChanged: (_) => feeTouched = fee.text.isNotEmpty, decoration: const InputDecoration(hintText: '0'))),
        ),
        const SizedBox(width: 12),
        Expanded(child: Labeled('Date', _DateField(value: date, onChanged: (d) => setState(() => date = d)))),
      ]),
      Labeled('Note (optional)', TextField(controller: note, decoration: const InputDecoration(hintText: 'e.g. weekly DCA'))),
      if (error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(error!, style: TextStyle(color: p.loss, fontWeight: FontWeight.w600))),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: FilledButton(onPressed: _save, style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.black), child: const Text('Save buy'))),
      ]),
    ]);
  }
}

// ───────────────────────── Sell ─────────────────────────
class _SellSheet extends StatefulWidget {
  final AppState state;
  final Holding holding;
  const _SellSheet({required this.state, required this.holding});
  @override
  State<_SellSheet> createState() => _SellSheetState();
}

class _SellSheetState extends State<_SellSheet> {
  final qty = TextEditingController();
  final price = TextEditingController();
  final fee = TextEditingController();
  final note = TextEditingController();
  String date = todayIso();
  bool feeTouched = false;
  String? error;

  Holding get h => widget.holding;

  @override
  void initState() {
    super.initState();
    final pi = widget.state.prices[h.coinId];
    if (pi != null) price.text = '${pi.usd}';
    qty.addListener(_changed);
    price.addListener(_changed);
    fee.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [qty, price, fee, note]) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed() {
    if (!feeTouched) {
      final q = double.tryParse(qty.text) ?? 0;
      final p = double.tryParse(price.text) ?? 0;
      final pct = widget.state.defaultFeePct;
      fee.text = (q > 0 && p > 0 && pct > 0) ? (q * p * pct / 100).toStringAsFixed(4).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '') : '';
    }
    setState(() => error = null);
  }

  Future<void> _save() async {
    final ref = stateOn(h, date);
    final q = double.tryParse(qty.text) ?? 0;
    final p = double.tryParse(price.text) ?? 0;
    final f = double.tryParse(fee.text) ?? 0;
    if (!(q > 0) || !(p > 0)) return setState(() => error = 'Enter the amount and the sell price');
    if (q > ref.qty * (1 + 1e-9)) return setState(() => error = 'You held only ${numStr(ref.qty)} ${h.symbol.toUpperCase()} on that date');
    final nav = Navigator.of(context);
    final msg = await widget.state.addSell(h, Sell(id: widget.state.newId(), qty: q > ref.qty ? ref.qty : q, price: p, fee: f < 0 ? 0 : f, date: date, note: note.text.trim()));
    if (msg != null) return setState(() => error = msg);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    final ref = stateOn(h, date);
    final q = double.tryParse(qty.text) ?? 0;
    final pr = double.tryParse(price.text) ?? 0;
    final f = double.tryParse(fee.text) ?? 0;
    final ok = q > 0 && pr > 0 && q <= ref.qty * (1 + 1e-9);
    final real = ok ? (pr - ref.avg) * q - f : 0.0;
    final pct = ok && ref.avg > 0 ? real / (ref.avg * q) * 100 : null;
    return SheetFrame(title: 'Sell ${h.name}', children: [
      Text('You hold ${numStr(ref.qty)} ${h.symbol.toUpperCase()}${date == todayIso() ? '' : ' on this date'}', style: TextStyle(color: p.sub)),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: Labeled('Amount', TextField(controller: qty, keyboardType: _numKb, decoration: const InputDecoration(hintText: '0')))),
        const SizedBox(width: 12),
        Expanded(child: Labeled('Sell price (USD)', TextField(controller: price, keyboardType: _numKb, decoration: const InputDecoration(hintText: '0.00')))),
      ]),
      Wrap(spacing: 8, children: [
        for (final pc in [25, 50, 75, 100])
          ActionChip(
            label: Text('$pc%'),
            onPressed: () => qty.text = pc == 100 ? numStr(ref.qty).replaceAll(RegExp(r'[KM]$'), '') == numStr(ref.qty) ? numStr(ref.qty) : '${ref.qty}' : '${ref.qty * pc / 100}',
          ),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: Labeled('Fee (USD)', TextField(controller: fee, keyboardType: _numKb, onChanged: (_) => feeTouched = fee.text.isNotEmpty, decoration: const InputDecoration(hintText: '0')))),
        const SizedBox(width: 12),
        Expanded(child: Labeled('Date', _DateField(value: date, onChanged: (d) => setState(() => date = d)))),
      ]),
      Labeled('Note (optional)', TextField(controller: note)),
      if (ok)
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.raised, borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            _pv(p, 'Realized profit', '${usdSigned(real)}${pct == null ? '' : ' (${pctStr(pct)})'}', real >= 0 ? p.gain : p.loss),
            _pv(p, 'You receive', usdPrice(q * pr - f), null),
            _pv(p, 'Average buy', usdPrice(ref.avg), null),
            _pv(p, 'Left after', '${numStr(ref.qty - q > 0 ? ref.qty - q : 0)} ${h.symbol.toUpperCase()}', null),
          ]),
        ),
      if (error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(error!, style: TextStyle(color: p.loss, fontWeight: FontWeight.w600))),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: FilledButton(onPressed: ok ? _save : null, style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.black), child: const Text('Record sale'))),
      ]),
    ]);
  }

  Widget _pv(Palette p, String k, String v, Color? c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text(k, style: TextStyle(color: p.sub)),
          const Spacer(),
          Text(v, style: TextStyle(fontWeight: FontWeight.w700, color: c)),
        ]),
      );
}

String usdSigned(double v) => '${v > 0 ? '+' : ''}${usdPrice(v)}';

// ───────────────────────── Settings ─────────────────────────
class _SettingsSheet extends StatefulWidget {
  final AppState state;
  const _SettingsSheet({required this.state});
  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late final TextEditingController fee;
  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    fee = TextEditingController(text: s.defaultFeePct > 0 ? '${s.defaultFeePct}' : '');
  }

  @override
  void dispose() {
    fee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => SheetFrame(title: 'Settings', children: [
        Labeled(
          'Theme',
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
            ],
            selected: {s.themeMode},
            onSelectionChanged: (v) => s.setTheme(v.first),
          ),
        ),
        Labeled(
          'Currency',
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'USD', label: Text('USD (\$)')), ButtonSegment(value: 'BDT', label: Text('BDT (৳)'))],
            selected: {s.currency},
            onSelectionChanged: (v) => s.setCurrency(v.first),
          ),
        ),
        if (s.currency == 'BDT')
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(s.showBdt ? 'Live market rate: ৳${s.bdtRate!.toStringAsFixed(2)} per \$1' : 'Loading the live market rate…', style: TextStyle(color: p.sub, fontSize: 13)),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.line)),
          child: Row(children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(8)),
              child: const Text('%', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 8),
            const Expanded(child: Text('Default trading fee', style: TextStyle(fontWeight: FontWeight.w600))),
            SizedBox(
              width: 90,
              child: TextField(
                controller: fee,
                keyboardType: _numKb,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(hintText: 'Custom', suffixText: '%', isDense: true),
                onChanged: (v) => s.setFee(double.tryParse(v) ?? 0),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        FilledButton(onPressed: () => Navigator.pop(context), style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.black), child: const Text('Done')),
      ]),
    );
  }
}
