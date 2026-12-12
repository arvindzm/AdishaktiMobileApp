import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import 'approve_payment_screen.dart' show AcUi;

/// Balance Sheet & Company Transactions – GET /accounts/balance-sheet?asOfDate=
class BalanceSheetScreen extends StatefulWidget {
  const BalanceSheetScreen({super.key});

  @override
  State<BalanceSheetScreen> createState() => _BalanceSheetScreenState();
}

class _BalanceSheetScreenState extends State<BalanceSheetScreen> {
  static const _palette = [
    Color(0xFF8B1A2B),
    Color(0xFFC9A04F),
    Color(0xFF3F5E78),
    Color(0xFF2F7D52),
    Color(0xFF7A4A7E),
    Color(0xFFB7832F),
    Color(0xFF3F5E78),
    Color(0xFF7A4A7E)
  ];
  DateTime _asOf = DateTime.now();
  BalanceSheetResult? _d;
  bool _loading = true;
  DateTime? _from;
  DateTime? _to;
  String _head = 'All';
  String _sub = 'All';
  String _mode = 'All';
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await AccountsService.balanceSheet(_asOf);
      if (mounted) setState(() => _d = d);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<AcRow> get _txns {
    final d = _d;
    if (d == null) return const [];
    return d.transactions.where((r) {
      final dt = DateTime.tryParse(r.s(['date', 'transactionDate', 'createdAt']));
      if (_from != null && dt != null && dt.isBefore(DateTime(_from!.year, _from!.month, _from!.day))) return false;
      if (_to != null && dt != null && dt.isAfter(DateTime(_to!.year, _to!.month, _to!.day, 23, 59, 59))) return false;
      if (_head != 'All' && r.s(['headType']) != _head) return false;
      if (_sub != 'All' && r.s(['subHead', 'category']) != _sub) return false;
      if (_mode != 'All' && r.s(['paymentMode', 'mode']).toLowerCase() != _mode.toLowerCase()) return false;
      return AcUi.has(r, _search.text, ['name', 'accountHead', 'narration', 'remarks', 'transactionRef', 'bankName']);
    }).toList();
  }

  Widget _sheetCard(String title, IconData icon, Color color, List<AcLine> lines, String totalLabel, double total) => Container(
    margin: const EdgeInsets.only(top: 14),
    decoration: BkUi.card(),
    clipBehavior: Clip.antiAlias,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        color: color.withValues(alpha: 0.08),
        child: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color)),
        ]),
      ),
      if (lines.isEmpty)
        const Padding(padding: EdgeInsets.all(14), child: Text('No data', style: TextStyle(color: BkUi.slate)))
      else
        for (final l in lines)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: BkUi.line))),
            child: Row(children: [
              Expanded(child: Text(l.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: BkUi.ink))),
              Text(BkUi.rs(l.amount), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: l.amount < 0 ? BkUi.red : BkUi.ink)),
            ]),
          ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.82)])),
        child: Row(children: [
          Expanded(child: Text(totalLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900))),
          Text(BkUi.rs(total), style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
        ]),
      ),
    ]),
  );

  Widget _barChart(List<AcLine> m) {
    final maxV = m.fold<double>(1, (a, l) => math.max(a, math.max(l.amount, l.amount2)));
    return BkUi.section(Icons.bar_chart_rounded, 'Monthly Cash Inflow vs Outflow', [
      const SizedBox(height: 6),
      Row(children: [_legend(BkUi.green, 'Inflow'), const SizedBox(width: 14), _legend(BkUi.red, 'Outflow')]),
      const SizedBox(height: 12),
      if (m.isEmpty)
        const Padding(padding: EdgeInsets.all(16), child: Center(child: Text('No monthly data', style: TextStyle(color: BkUi.slate))))
      else
        SizedBox(
          height: 170,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final l in m)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 7),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      _bar(l.amount / maxV, BkUi.green),
                      const SizedBox(width: 3),
                      _bar(l.amount2 / maxV, BkUi.red),
                    ]),
                    const SizedBox(height: 6),
                    Text(l.label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: BkUi.slate)),
                  ]),
                ),
            ]),
          ),
        ),
    ]);
  }

  Widget _bar(double f, Color c) => Container(
    width: 14,
    height: math.max(3, 130 * f),
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [c, c.withValues(alpha: 0.6)]),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
    ),
  );

  Widget _legend(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 5),
    Text(t, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: BkUi.slate)),
  ]);

  Widget _donut(List<AcLine> cats) {
    final list = cats.where((l) => l.amount.abs() > 0).toList();
    final total = list.fold<double>(0, (a, l) => a + l.amount.abs());
    return BkUi.section(Icons.donut_large_rounded, 'Payment Breakdown by Category', [
      const SizedBox(height: 10),
      if (list.isEmpty)
        const Padding(padding: EdgeInsets.all(16), child: Center(child: Text('No category data', style: TextStyle(color: BkUi.slate))))
      else
        Row(children: [
          SizedBox(
            width: 130,
            height: 130,
            child: CustomPaint(
              painter: _DonutPainter([for (final l in list) l.amount.abs()], _palette),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Total', style: TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
                  FittedBox(child: Text(BkUi.rs(total), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: BkUi.ink))),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < list.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: _palette[i % _palette.length], shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(list[i].label,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700))),
                    Text('${(list[i].amount.abs() / total * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: BkUi.maroon)),
                  ]),
                ),
            ]),
          ),
        ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final tx = _txns;
    final net = tx.fold<double>(0, (a, r) => a + r.n(['credit', 'creditAmount']) - r.n(['debit', 'debitAmount']));
    return AcUi.page(
      context,
      title: 'Balance Sheet',
      icon: Icons.account_balance_rounded,
      onRefresh: _load,
      children: [
        BkUi.hero(Icons.account_balance_rounded, 'Balance Sheet & Company Transactions', 'As of ${BkUi.uiDate(_asOf)}',
            trailing: IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh_rounded, color: BkUi.gold))),
        AcUi.filterCard('Report Date', Icons.event_rounded, [
          AcUi.date(context, 'As of Date', _asOf, (v) {
            setState(() => _asOf = v ?? _asOf);
            _load();
          }, clearable: false),
        ]),
        if (_loading && d == null)
          AcUi.loading()
        else if (d != null) ...[
          _sheetCard('Assets', Icons.trending_up_rounded, BkUi.green, d.assets, 'Total Assets', d.totalAssets),
          _sheetCard('Liabilities & Equity', Icons.balance_rounded, BkUi.maroon, [...d.liabilities, ...d.equity], 'Total Liabilities & Equity',
              d.totalLiabEquity),
          _barChart(d.monthlyTrend),
          _donut(d.byCategory),
          AcUi.filterCard('All Company Transactions (${d.transactions.length})', Icons.swap_vert_rounded, [
            BkUi.two(
                AcUi.date(context, 'From', _from, (v) => setState(() => _from = v)), AcUi.date(context, 'To', _to, (v) => setState(() => _to = v))),
            BkUi.two(
              BkUi.drop('Head Type', Icons.category_rounded, _head, ['All', ...d.headTypes], (v) => setState(() => _head = v ?? _head)),
              BkUi.drop('Category / Sub Head', Icons.segment_rounded, _sub, ['All', ...d.subHeads], (v) => setState(() => _sub = v ?? _sub)),
            ),
            BkUi.drop('Payment Mode', Icons.account_balance_wallet_rounded, _mode,
                ['All', ...(d.paymentModes.isEmpty ? BkUi.paymentModes : d.paymentModes)], (v) => setState(() => _mode = v ?? _mode)),
          ]),
          AcUi.search(_search, 'Search name, narration, reference…', () => setState(() {})),
          if (tx.isEmpty)
            BkUi.empty(Icons.swap_vert_rounded, 'No transaction matches the filter')
          else ...[
            for (var i = 0; i < tx.length; i++) _txCard(i + 1, tx[i]),
            AcUi.totals([
              ('Transactions', '${tx.length}', Colors.white),
              ('Filtered Total (Net)', BkUi.rs(net), net < 0 ? const Color(0xFFF0B4B4) : BkUi.goldLight)
            ]),
          ],
        ],
      ],
    );
  }

  Widget _txCard(int no, AcRow r) {
    final cr = r.n(['credit', 'creditAmount']);
    final dr = r.n(['debit', 'debitAmount']);
    final amt = cr > 0 ? cr : (dr > 0 ? dr : r.n(['amount']));
    final isCr = cr > 0 || r.s(['type']).toLowerCase().contains('cr');
    return AcUi.record(
      no: no,
      title: r.s(['name', 'accountHead', 'headName']),
      subtitle: [
        r.s(['headType']),
        r.s(['subHead', 'category'])
      ].where((x) => x.isNotEmpty).join(' › '),
      amount: '${isCr ? '+' : '-'} ${BkUi.rs(amt)}',
      amountColor: isCr ? BkUi.green : BkUi.red,
      rows: [
        [
          AcUi.cell('Date', r.d(['date', 'transactionDate', 'createdAt'])),
          AcUi.cell('Mode', r.s(['paymentMode', 'mode']))
        ],
        [
          AcUi.cell('Narration', r.s(['narration', 'remarks', 'description'])),
          AcUi.cell(
              'Ref / Bank',
              [
                r.s(['transactionRef', 'refNo']),
                r.s(['bankName'])
              ].where((x) => x.isNotEmpty).join(' | ')),
        ],
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  _DonutPainter(this.values, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, v) => a + v);
    if (total <= 0) return;
    final rect = Offset.zero & size;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;
      p.color = colors[i % colors.length];
      canvas.drawArc(rect.deflate(10), start, sweep, false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.values != values;
}
