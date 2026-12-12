import 'package:material_ui/material_ui.dart';

import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import 'approve_payment_screen.dart' show AcUi;

/// Day Book – GET /accounts/day-book?fromDate=&toDate=&headType=&subHead=
class DayBookScreen extends StatefulWidget {
  const DayBookScreen({super.key});

  @override
  State<DayBookScreen> createState() => _DayBookScreenState();
}

class _DayBookScreenState extends State<DayBookScreen> {
  DateTime? _from = DateTime.now();
  DateTime? _to = DateTime.now();
  String _head = 'All';
  String _sub = 'All';
  final _search = TextEditingController();
  DayBookResult? _data;
  List<String> _heads = [];
  List<String> _subs = [];
  bool _loading = true;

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
      final d = await AccountsService.dayBook(from: _from, to: _to, headType: _head == 'All' ? '' : _head, subHead: _sub == 'All' ? '' : _sub);
      if (!mounted) return;
      setState(() {
        _data = d;
        if (d.headTypes.isNotEmpty) _heads = d.headTypes;
        if (d.subHeads.isNotEmpty) _subs = d.subHeads;
      });
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final rows = (d?.rows ?? const <AcRow>[])
        .where((r) => AcUi.has(r, _search.text, ['name', 'accountHead', 'narration', 'remarks', 'paymentMode', 'transactionRef', 'bankName']))
        .toList();
    final s = d?.summary;
    return AcUi.page(
      context,
      title: 'Day Book',
      icon: Icons.menu_book_rounded,
      onRefresh: _load,
      children: [
        BkUi.hero(Icons.menu_book_rounded, 'Daily Transaction Ledger', 'All debit & credit entries of the company'),
        AcUi.filterCard('Accounting Filters', Icons.filter_alt_rounded, [
          BkUi.two(AcUi.date(context, 'From Date', _from, (v) => setState(() => _from = v)),
              AcUi.date(context, 'To Date', _to, (v) => setState(() => _to = v))),
          BkUi.two(
            BkUi.drop('Head Type', Icons.category_rounded, _head, ['All', ..._heads], (v) => setState(() => _head = v ?? _head)),
            BkUi.drop('Sub Head', Icons.segment_rounded, _sub, ['All', ..._subs], (v) => setState(() => _sub = v ?? _sub)),
          ),
          const SizedBox(height: 14),
          BkUi.primaryButton('Get Details', Icons.search_rounded, _loading, _loading ? null : _load),
        ]),
        if (s != null)
          AcUi.stats([
            ('Opening', BkUi.rs(s.opening), Icons.login_rounded, BkUi.blue),
            ('Credit', BkUi.rs(s.credit), Icons.south_west_rounded, BkUi.green),
            ('Debit', BkUi.rs(s.debit), Icons.north_east_rounded, BkUi.red),
          ]),
        AcUi.goldHeader('Daily Records', Icons.receipt_long_rounded, badge: '${rows.length} entries'),
        AcUi.search(_search, 'Search name, narration, mode…', () => setState(() {})),
        if (_loading)
          AcUi.loading()
        else if (rows.isEmpty)
          BkUi.empty(Icons.menu_book_outlined, 'No transaction for this period')
        else ...[
            for (var i = 0; i < rows.length; i++) _row(i + 1, rows[i]),
            if (s != null)
              AcUi.totals([
                ('Total Credit', BkUi.rs(s.credit), const Color(0xFFA8D5B8)),
                ('Total Debit', BkUi.rs(s.debit), const Color(0xFFF0B4B4)),
                ('Closing', BkUi.rs(s.closing), BkUi.goldLight),
              ]),
          ],
      ],
    );
  }

  Widget _row(int no, AcRow r) {
    final cr = r.n(['credit', 'creditAmount', 'cr']);
    final dr = r.n(['debit', 'debitAmount', 'dr']);
    final type = r.s(['type', 'entryType']).toLowerCase();
    final isCr = cr > 0 || (dr == 0 && type.contains('cr'));
    final amt = cr > 0 ? cr : (dr > 0 ? dr : r.n(['amount']));
    return AcUi.record(
      no: no,
      title: r.s(['name', 'accountHead', 'accountName', 'headName']),
      subtitle: [
        r.s(['headType']),
        r.s(['subHead'])
      ].where((x) => x.isNotEmpty).join(' › '),
      amount: '${isCr ? '+' : '-'} ${BkUi.rs(amt)}',
      amountColor: isCr ? BkUi.green : BkUi.red,
      rows: [
        [
          AcUi.cell('Date', r.d(['date', 'transactionDate', 'createdAt'])),
          AcUi.cell('Payment Mode', r.s(['paymentMode', 'mode']))
        ],
        [
          AcUi.cell('Narration', r.s(['narration', 'remarks', 'description'])),
          AcUi.cell(
              'Transaction Dtl',
              [
                r.s(['transactionRef', 'refNo', 'receiptNo']),
                r.s(['bankName'])
              ].where((x) => x.isNotEmpty).join(' | ')),
        ],
      ],
    );
  }
}
