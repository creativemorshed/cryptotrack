import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/app_state.dart';
import '../core/calc.dart';
import '../core/format.dart';
import '../core/models.dart';
import 'sheets.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  final AppState state;
  const HomeScreen({super.key, required this.state});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? openCoin;
  AppState get s => widget.state;

  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    final totals = totalsOf(s.holdings, s.prices);
    final items = s.sorted();
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: s.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              _header(p),
              const SizedBox(height: 14),
              _hero(p, totals),
              const SizedBox(height: 16),
              _stats(p, totals),
              if (items.isNotEmpty) ...[
                const SizedBox(height: 16),
                _tiles(p, items),
                const SizedBox(height: 16),
                _allocation(p, items),
              ],
              const SizedBox(height: 22),
              _positionsHead(p, items.length),
              const SizedBox(height: 10),
              if (items.length > 1) _sortRow(p),
              if (items.isEmpty) _empty(p),
              for (var i = 0; i < items.length; i++) _coinCard(p, items[i], i),
              if (s.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text("Couldn't update prices: ${s.error}", style: TextStyle(color: p.loss, fontSize: 13)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(Palette p) {
    return Row(children: [
      ClipRRect(borderRadius: BorderRadius.circular(9), child: Image.asset('assets/icon.png', width: 34, height: 34)),
      const SizedBox(width: 10),
      const Text('CryptoTrack', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
      const Spacer(),
      IconButton(
        tooltip: 'Refresh prices',
        onPressed: s.refreshing ? null : s.refresh,
        icon: s.refreshing
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
            : const Icon(Icons.refresh_rounded),
      ),
      IconButton(tooltip: 'Settings', onPressed: () => showSettings(context, s), icon: const Icon(Icons.tune_rounded)),
    ]);
  }

  Widget _hero(Palette p, Totals t) {
    final up = t.pnl >= 0;
    final c = up ? p.gain : p.loss;
    final updated = s.updatedAt == null ? 'Not updated yet' : 'Updated ${TimeOfDay.fromDateTime(s.updatedAt!).format(context)}';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Portfolio value', style: TextStyle(color: p.sub, fontSize: 15)),
        const Spacer(),
        Text(updated, style: TextStyle(color: p.muted, fontSize: 12)),
      ]),
      const SizedBox(height: 6),
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          flex: 6,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(money(s, t.value), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: -1)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 4,
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: c.withValues(alpha: 0.14), shape: BoxShape.circle),
              child: Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: c, size: 26),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(money(s, t.pnl, sign: true), style: TextStyle(color: c, fontSize: 18, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 4),
                Pill(pctStr(t.pnlPct), c),
              ]),
            ),
          ]),
        ),
      ]),
      const SizedBox(height: 4),
      Text('All time', style: TextStyle(color: p.muted, fontSize: 12)),
    ]);
  }

  Widget _stats(Palette p, Totals t) {
    Widget cell(String k, String v, {Color? color}) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: TextStyle(color: p.sub, fontSize: 13)),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: color))),
          ]),
        );
    Color tone(double v) => v > 0 ? p.gain : (v < 0 ? p.loss : p.text);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: p.line))),
      child: Row(children: [
        cell('Invested', money(s, t.invested)),
        cell('Last 24 hours', money(s, t.day, sign: true), color: tone(t.day)),
        cell('Realized', money(s, t.realized, sign: true), color: tone(t.realized)),
      ]),
    );
  }

  Widget _tiles(Palette p, List<Holding> items) {
    Holding? best, worst;
    double? bp, wp;
    for (final h in items) {
      final m = metricsOf(h, s.prices);
      if (m.pct == null) continue;
      if (bp == null || m.pct! > bp) {
        bp = m.pct;
        best = h;
      }
      if (wp == null || m.pct! < wp) {
        wp = m.pct;
        worst = h;
      }
    }
    if (best == null || worst == null) return const SizedBox.shrink();
    Widget tile(String label, Holding h, Color dot) {
      final m = metricsOf(h, s.prices);
      final c = (m.pct ?? 0) >= 0 ? p.gain : p.loss;
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text(label, style: TextStyle(color: p.sub, fontSize: 13)),
            ]),
            const SizedBox(height: 8),
            Text(h.symbol.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(pctStr(m.pct ?? 0), style: TextStyle(color: c, fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(money(s, m.pnl ?? 0, sign: true), style: TextStyle(color: c, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
    }

    return Row(children: [
      tile('Best holding', best, p.gain),
      const SizedBox(width: 12),
      tile('Weakest holding', worst, p.loss),
    ]);
  }

  Widget _allocation(Palette p, List<Holding> items) {
    final total = items.fold<double>(0, (a, h) => a + metricsOf(h, s.prices).value);
    if (total <= 0) return const SizedBox.shrink();
    final byValue = items.toList()..sort((a, b) => metricsOf(b, s.prices).value.compareTo(metricsOf(a, s.prices).value));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Allocation', style: TextStyle(color: p.sub, fontSize: 15, fontWeight: FontWeight.w600)),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Row(children: [
          for (final h in byValue)
            Expanded(
              flex: (metricsOf(h, s.prices).value / total * 1000).round().clamp(1, 1000),
              child: Container(height: 10, margin: const EdgeInsets.only(right: 3), color: coinColors[items.indexOf(h) % coinColors.length]),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 14, runSpacing: 6, children: [
        for (final h in byValue)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: coinColors[items.indexOf(h) % coinColors.length], shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text('${h.symbol.toUpperCase()} ${(metricsOf(h, s.prices).value / total * 100).toStringAsFixed(1)}%', style: TextStyle(color: p.sub, fontSize: 12)),
          ]),
      ]),
    ]);
  }

  Widget _positionsHead(Palette p, int n) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Row(children: [
        const Text('Positions', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(width: 10),
        if (n > 0) Pill('$n', p.sub),
        const Spacer(),
        FilledButton.icon(
          onPressed: () => showAddBuy(context, s),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Add buy'),
          style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
      ]),
    );
  }

  Widget _sortRow(Palette p) {
    Widget btn(String label, String key) {
      final on = s.sortKey == key;
      return InkWell(
        onTap: () => s.setSort(key),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(fontSize: 13, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? p.text : p.muted)),
            const SizedBox(width: 3),
            Icon(on ? (s.sortAsc ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded) : Icons.unfold_more_rounded, size: 15, color: on ? p.text : p.muted),
          ]),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
      child: Row(children: [
        btn('Name', 'name'),
        const Spacer(),
        btn('Value', 'value'),
        const SizedBox(width: 14),
        btn('Profit %', 'pct'),
      ]),
    );
  }

  Widget _empty(Palette p) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.line)),
      child: Column(children: [
        const Text('No open positions', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('Add your first buy to start tracking. Sold coins and their profit are kept in Trades.', textAlign: TextAlign.center, style: TextStyle(color: p.sub)),
      ]),
    );
  }

  Widget _coinCard(Palette p, Holding h, int index) {
    final color = coinColors[index % coinColors.length];
    final d = dca(h);
    final m = metricsOf(h, s.prices);
    final pi = s.prices[h.coinId];
    final c = (m.pct ?? 0) >= 0 ? p.gain : p.loss;
    final open = openCoin == h.coinId;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.07), p.surface),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: open ? color : color.withValues(alpha: 0.35)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(children: [
          InkWell(
            onTap: () => setState(() => openCoin = open ? null : h.coinId),
            child: Container(
              decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 5))),
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Row(children: [
                CoinAvatar(image: h.image, symbol: h.symbol, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(h.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('${numStr(d.qty)} ${h.symbol.toUpperCase()}', style: TextStyle(color: p.sub, fontSize: 13)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(money(s, m.value), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  if (m.pct != null) Pill(pctStr(m.pct!), c) else Text('No price', style: TextStyle(color: p.muted, fontSize: 12)),
                ]),
              ]),
            ),
          ),
          if (open) _details(p, h, d, m, pi, color),
        ]),
      ),
    );
  }

  Widget _details(Palette p, Holding h, Position d, Metrics m, PriceInfo? pi, Color color) {
    Widget row(String k, String v, {Color? vc}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Text(k, style: TextStyle(color: p.sub, fontSize: 14)),
            const Spacer(),
            Text(v, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: vc)),
          ]),
        );
    final pc = (m.pnl ?? 0) >= 0 ? p.gain : p.loss;
    final buys = h.buys.toList()..sort((a, b) => b.date.compareTo(a.date));
    final sells = h.sells.toList()..sort((a, b) => b.date.compareTo(a.date));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Divider(color: p.line, height: 8),
        row('Average buy', usdPrice(d.avg)),
        row('Current price', pi == null ? '—' : priceIn(s, pi.usd)),
        row('Invested', money(s, d.posSize)),
        row('Profit', m.pnl == null ? '—' : money(s, m.pnl!, sign: true), vc: m.pnl == null ? null : pc),
        if (d.realized != 0) row('Realized', money(s, d.realized, sign: true), vc: d.realized >= 0 ? p.gain : p.loss),
        const SizedBox(height: 8),
        Text('Buys', style: TextStyle(fontWeight: FontWeight.w700, color: p.sub, fontSize: 13)),
        for (final b in buys)
          _ledgerRow(p, '${b.date}  ·  ${numStr(b.qty)} at ${usdPrice(b.price)}${b.fee > 0 ? '  ·  fee ${usdPrice(b.fee)}' : ''}', null,
              () => _confirmDelete('buy', () => s.deleteBuy(h, b.id))),
        if (sells.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Sales', style: TextStyle(fontWeight: FontWeight.w700, color: p.sub, fontSize: 13)),
          for (final sl in sells)
            _ledgerRow(p, '${sl.date}  ·  ${numStr(sl.qty)} at ${usdPrice(sl.price)}',
                d.sellInfo[sl.id] == null ? null : money(s, d.sellInfo[sl.id]!.real, sign: true),
                () => _confirmDelete('sale', () => s.deleteSell(h, sl.id)),
                color: (d.sellInfo[sl.id]?.real ?? 0) >= 0 ? p.gain : p.loss),
        ],
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => showAddBuy(context, s, coin: CoinHit(h.coinId, h.name, h.symbol, h.image)), child: const Text('Buy more'))),
          const SizedBox(width: 10),
          Expanded(child: FilledButton(onPressed: () => showSell(context, s, h), style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.black), child: const Text('Sell'))),
        ]),
      ]),
    );
  }

  Widget _ledgerRow(Palette p, String text, String? amount, VoidCallback onDelete, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(children: [
        Expanded(child: Text(text, style: TextStyle(color: p.text, fontSize: 13))),
        if (amount != null) Text(amount, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
        IconButton(visualDensity: VisualDensity.compact, onPressed: onDelete, icon: Icon(Icons.delete_outline_rounded, size: 18, color: p.muted)),
      ]),
    );
  }

  Future<void> _confirmDelete(String what, Future<void> Function() action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete this $what?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await action();
  }
}
