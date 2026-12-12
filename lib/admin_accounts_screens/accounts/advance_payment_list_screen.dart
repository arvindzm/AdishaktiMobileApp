import 'package:material_ui/material_ui.dart';

import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import 'approve_payment_screen.dart' show AcUi;

/// Advance Payment List – GET /associates/admin/advances · DELETE /associates/admin/advances/:id
class AdvancePaymentListScreen extends StatefulWidget {
  const AdvancePaymentListScreen({super.key});

  @override
  State<AdvancePaymentListScreen> createState() => _AdvancePaymentListScreenState();
}

class _AdvancePaymentListScreenState extends State<AdvancePaymentListScreen> {
  final _login = TextEditingController();
  final _search = TextEditingController();
  DateTime? _from;
  DateTime? _to;
  List<AcRow> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _login.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final l = await AccountsService.advances(code: _login.text.trim(), from: _from, to: _to);
      if (mounted) setState(() => _all = l);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(AcRow r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Advance?', style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.red)),
        content: Text('${r.s(['associateName', 'memberName'])} • ${BkUi.rs(r.n(['amount']))}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: BkUi.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final m = await AccountsService.deleteAdvance(r.id);
      if (!mounted) return;
      BkUi.toast(context, m);
      _load();
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    }
  }

  void _view(AcRow r) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(r.s(['associateName', 'memberName']), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: BkUi.maroon)),
        Text(r.s(['associateCode']), style: const TextStyle(color: BkUi.slate, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        BkUi.kv('Advance No', r.s(['advanceNo', 'referenceNo', 'transactionRef'])),
        BkUi.kv('Amount', BkUi.rs(r.n(['amount'])), color: BkUi.green, bold: true),
        BkUi.kv('Payment Date', r.d(['paymentDate', 'createdAt'])),
        BkUi.kv('Mode', r.s(['paymentMode'])),
        BkUi.kv('Debit Bank', r.s(['debitBank', 'bankName'])),
        BkUi.kv('Transaction Ref', r.s(['transactionRef'])),
        BkUi.kv('Branch', r.s(['bankBranch'])),
        BkUi.kv('Description', r.s(['description', 'remarks'])),
        BkUi.kv('Status', r.status),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final list = _all
        .where((r) =>
        AcUi.has(r, _search.text, ['associateName', 'associateCode', 'advanceNo', 'transactionRef', 'description', 'bankName', 'paymentMode']))
        .toList();
    final total = AccountsService.sum(list, ['amount']);
    return AcUi.page(
      context,
      title: 'Advance Payment List',
      icon: Icons.history_rounded,
      onRefresh: _load,
      children: [
        BkUi.hero(Icons.history_rounded, 'Advance Payment Directory', 'All advances given to associates'),
        AcUi.filterCard('Search & Filter Records', Icons.filter_alt_rounded, [
          AcUi.text(_login, 'Member Login ID', 'Enter Login ID', Icons.badge_outlined, upper: true, onSubmit: _load),
          BkUi.two(AcUi.date(context, 'From Date', _from, (d) => setState(() => _from = d)),
              AcUi.date(context, 'To Date', _to, (d) => setState(() => _to = d))),
          const SizedBox(height: 14),
          BkUi.primaryButton('Get Details', Icons.search_rounded, _loading, _loading ? null : _load),
        ]),
        AcUi.goldHeader('Advance Payment History', Icons.history_rounded, badge: '${list.length} entries'),
        AcUi.search(_search, 'Search member, reference, bank…', () => setState(() {})),
        if (_loading)
          AcUi.loading()
        else if (list.isEmpty)
          BkUi.empty(Icons.inbox_outlined, 'No advance payment found')
        else ...[
            for (var i = 0; i < list.length; i++)
              AcUi.record(
                no: i + 1,
                title: list[i].s(['associateName', 'memberName']),
                subtitle: list[i].s(['associateCode']),
                amount: BkUi.rs(list[i].n(['amount'])),
                status: list[i].status.isEmpty ? null : list[i].status,
                onTap: () => _view(list[i]),
                rows: [
                  [
                    AcUi.cell('Pmt Date', list[i].d(['paymentDate', 'createdAt'])),
                    AcUi.cell('Mode', list[i].s(['paymentMode']))
                  ],
                  [
                    AcUi.cell(
                        'Reference / Bank',
                        [
                          list[i].s(['advanceNo', 'transactionRef']),
                          list[i].s(['debitBank', 'bankName'])
                        ].where((x) => x.isNotEmpty).join(' | ')),
                    AcUi.cell('Description', list[i].s(['description', 'remarks'])),
                  ],
                ],
                actions: [
                  AcUi.action('View', Icons.visibility_outlined, BkUi.blue, () => _view(list[i])),
                  AcUi.action('Delete', Icons.delete_outline_rounded, BkUi.red, () => _delete(list[i])),
                ],
              ),
            AcUi.totals([('Entries', '${list.length}', Colors.white), ('Grand Total', BkUi.rs(total), BkUi.goldLight)]),
          ],
      ],
    );
  }
}
