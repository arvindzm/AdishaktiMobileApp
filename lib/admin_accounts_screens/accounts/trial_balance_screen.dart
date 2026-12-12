import 'package:material_ui/material_ui.dart';

import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import 'approve_payment_screen.dart' show AcUi;

/// Associate Payout List – GET /monthly-payouts/admin?status=Approved,Paid&fromDate=&toDate=
/// (route /admin/accounts/trial-balance, same as the website)
class TrialBalanceScreen extends StatefulWidget {
  const TrialBalanceScreen({super.key});

  @override
  State<TrialBalanceScreen> createState() => _TrialBalanceScreenState();
}

class _TrialBalanceScreenState extends State<TrialBalanceScreen> {
  DateTime? _from;
  DateTime? _to;
  final _search = TextEditingController();
  List<AcRow> _all = [];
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
      final l = await AccountsService.approvedPayouts(from: _from, to: _to);
      if (mounted) setState(() => _all = l);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _all.where((r) => AcUi.has(r, _search.text, ['associateCode', 'associateName', 'payoutNo', 'transactionRef', 'name'])).toList();
    final gross = AccountsService.sum(list, ['grossCommission', 'grossComm', 'grossAmount']);
    final ded = list.fold<double>(0, (a, r) => a + r.n(['tds', 'tdsAmount']) + r.n(['adminCharge', 'adminChargeAmount']));
    final net = AccountsService.sum(list, ['netPayout', 'paidAmount', 'payableAmount']);
    return AcUi.page(
      context,
      title: 'Associate Payout List',
      icon: Icons.fact_check_rounded,
      onRefresh: _load,
      children: [
        BkUi.hero(Icons.fact_check_rounded, 'Associate Payout List', 'Approved & paid monthly payouts'),
        AcUi.filterCard('Select Date Range', Icons.filter_alt_rounded, [
          BkUi.two(AcUi.date(context, 'From Date', _from, (d) => setState(() => _from = d)),
              AcUi.date(context, 'To Date', _to, (d) => setState(() => _to = d))),
          const SizedBox(height: 14),
          BkUi.primaryButton('Filter Payouts', Icons.search_rounded, _loading, _loading ? null : _load),
        ]),
        AcUi.goldHeader('Approved Associate Payouts', Icons.receipt_long_rounded, badge: 'Total Records: ${list.length}'),
        AcUi.search(_search, 'Search associate, payout no…', () => setState(() {})),
        if (_loading)
          AcUi.loading()
        else if (list.isEmpty)
          BkUi.empty(Icons.inbox_outlined, 'No payout found')
        else ...[
            for (var i = 0; i < list.length; i++) _card(i + 1, list[i]),
            AcUi.totals([
              ('Gross Comm.', BkUi.rs(gross), Colors.white),
              ('TDS + Admin', '-${BkUi.rs(ded)}', const Color(0xFFFCA5A5)),
              ('Net Payout', BkUi.rs(net), BkUi.goldLight),
            ]),
          ],
      ],
    );
  }

  Widget _card(int no, AcRow r) {
    final code = r.s(['associateCode', 'associateId', 'loginId']);
    final name = r.s(['associateName', 'name']);
    final bank = [
      r.s(['bankName', 'debitBank'])
    ].where((x) => x.isNotEmpty).join();
    return AcUi.record(
      no: no,
      title: name.isEmpty ? code : '$name ($code)',
      subtitle: [
        r.s(['payoutNo', 'payoutId', 'transactionRef']),
        'Month: ${r.s(['month', 'payoutMonth'])}',
        r.s(['paymentMode'])
      ].where((x) => x.isNotEmpty && x != 'Month: ').join(' • '),
      status: r.status,
      amount: BkUi.rs(r.n(['netPayout', 'paidAmount', 'payableAmount'])),
      rows: [
        [
          AcUi.cell('Payout Date', r.d(['payoutDate', 'transactionDate', 'paidAt', 'updatedAt'])),
          AcUi.cell('Gross Comm.', BkUi.rs(r.n(['grossCommission', 'grossComm', 'grossAmount'])))
        ],
        [
          AcUi.cell('TDS + Admin', '-${BkUi.rs(r.n(['tds', 'tdsAmount']) + r.n(['adminCharge', 'adminChargeAmount']))}', color: BkUi.red),
          AcUi.cell('Bank', bank),
        ],
      ],
    );
  }
}
