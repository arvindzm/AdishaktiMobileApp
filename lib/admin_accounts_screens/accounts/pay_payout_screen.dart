import 'package:material_ui/material_ui.dart';

import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import 'approve_payment_screen.dart' show AcUi;

/// Pay Associate Payout – GET pending-balances · POST run-closing · PUT /monthly-payouts/admin/:id/status
class PayPayoutScreen extends StatefulWidget {
  const PayPayoutScreen({super.key});

  @override
  State<PayPayoutScreen> createState() => _PayPayoutScreenState();
}

class _PayPayoutScreenState extends State<PayPayoutScreen> {
  static const _months = [
    'All Months',
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];
  String _month = 'All Months';
  String _year = 'All Years';
  String _status = 'Pending / Payable';
  final _search = TextEditingController();
  List<AcRow> _all = [];
  List<AcRow> _banks = [];
  bool _loading = true;
  bool _closing = false;

  List<String> get _years => ['All Years', for (var y = DateTime.now().year + 1; y >= 2024; y--) '$y'];

  @override
  void initState() {
    super.initState();
    _load();
    AccountsService.banks().then((b) {
      if (mounted) setState(() => _banks = b);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final m = _months.indexOf(_month);
      final l = await AccountsService.pendingBalances(month: m <= 0 ? null : m, year: int.tryParse(_year));
      if (mounted) setState(() => _all = l);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runClosing() async {
    final now = DateTime.now();
    var m = now.month;
    var y = now.year;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text('Run Payout Closing', style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.maroon)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Monthly payouts will be generated for all associates.', style: TextStyle(color: BkUi.slate, fontWeight: FontWeight.w600)),
            BkUi.two(
              BkUi.drop(
                  'Month', Icons.calendar_month_rounded, _months[m], _months.sublist(1), (v) => set(() => m = _months.indexOf(v ?? _months[m]))),
              BkUi.drop(
                  'Year', Icons.event_rounded, '$y', [for (var i = now.year + 1; i >= 2024; i--) '$i'], (v) => set(() => y = int.parse(v ?? '$y'))),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: BkUi.maroon),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Run Closing')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _closing = true);
    try {
      final msg = await AccountsService.runPayoutClosing(m, y);
      if (!mounted) return;
      BkUi.toast(context, msg);
      _load();
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  Future<void> _release(AcRow r) async {
    final payable = r.n(['payableAmount', 'netPayable', 'netPayout', 'amount']);
    final amount = TextEditingController(text: payable.toStringAsFixed(2));
    final bankName = TextEditingController();
    final branch = TextEditingController();
    final ref = TextEditingController();
    final notes = TextEditingController();
    var mode = 'Cash';
    var debit = _banks.isEmpty ? '' : _bankLabel(_banks.first);
    var date = DateTime.now();
    var status = 'Paid';
    var busy = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: BkUi.line, borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 12),
              Text('Release Payout • ${r.s(['associateName', 'name'])}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: BkUi.maroon)),
              Text('${r.s(['associateCode', 'associateId'])} • Payable ${BkUi.rs(payable)}',
                  style: const TextStyle(color: BkUi.slate, fontWeight: FontWeight.w700)),
              BkUi.two(
                BkUi.drop('Status', Icons.flag_outlined, status, const ['Paid', 'Approved', 'On Hold'], (v) => set(() => status = v ?? status)),
                BkUi.drop('Payment Mode', Icons.account_balance_rounded, mode, BkUi.paymentModes, (v) => set(() => mode = v ?? mode)),
              ),
              BkUi.two(
                AcUi.text(amount, 'Paid Amount (₹)', '0.00', Icons.currency_rupee_rounded, number: true),
                AcUi.date(ctx, 'Transaction Date', date, (d) => set(() => date = d ?? date), clearable: false),
              ),
              if (_banks.isNotEmpty)
                BkUi.drop('Debit Bank', Icons.account_balance_wallet_rounded, debit, [for (final b in _banks) _bankLabel(b)],
                        (v) => set(() => debit = v ?? debit)),
              BkUi.two(AcUi.text(bankName, 'Bank Name', 'Enter Bank Name', Icons.account_balance_outlined),
                  AcUi.text(branch, 'Bank Branch', 'Enter Branch', Icons.location_city_rounded)),
              AcUi.text(ref, 'Transaction Ref', 'UTR / Cheque No', Icons.tag_rounded),
              AcUi.text(notes, 'Status Notes', 'Released via …', Icons.notes_rounded, lines: 2),
              const SizedBox(height: 16),
              BkUi.primaryButton('Release Payout', Icons.send_rounded, busy, () async {
                set(() => busy = true);
                try {
                  final msg = await AccountsService.releasePayout(r.id, {
                    'status': status,
                    'paymentMode': mode,
                    'paidAmount': double.tryParse(amount.text.trim()) ?? payable,
                    'debitBank': debit,
                    'bankName': bankName.text.trim().isEmpty ? debit.split(' (').first : bankName.text.trim(),
                    'bankBranch': branch.text.trim(),
                    'transactionDate': AccountsService.apiDate(date),
                    'transactionRef': ref.text.trim(),
                    'statusNotes': notes.text.trim().isEmpty ? 'Released via $mode' : notes.text.trim(),
                  });
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  if (mounted) BkUi.toast(context, msg);
                  _load();
                } catch (e) {
                  set(() => busy = false);
                  if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
                }
              }, color: BkUi.green),
            ]),
          ),
        ),
      ),
    );
    for (final c in [amount, bankName, branch, ref, notes]) {
      c.dispose();
    }
  }

  static String _bankLabel(AcRow b) {
    final n = b.s(['bankName', 'name']);
    final a = b.s(['accountNumber', 'accountNo']);
    return a.isEmpty ? n : '$n ($a)';
  }

  @override
  Widget build(BuildContext context) {
    final list = _all.where((r) {
      final st = r.status.toLowerCase();
      if (_status == 'Pending / Payable' && (st.contains('paid') || st.contains('reject'))) return false;
      if (_status == 'Paid' && !st.contains('paid')) return false;
      return AcUi.has(r, _search.text, ['associateCode', 'associateId', 'associateName', 'name']);
    }).toList();
    final payable = AccountsService.sum(list, ['payableAmount', 'netPayable', 'netPayout']);
    final gross = AccountsService.sum(list, ['grossCommission', 'grossComm', 'grossAmount']);
    return AcUi.page(
      context,
      title: 'Pay Payout',
      icon: Icons.payments_rounded,
      onRefresh: _load,
      children: [
        BkUi.hero(Icons.payments_rounded, 'Pay Associate Payout', 'Associates pending payout balance',
            trailing: _closing
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: BkUi.gold))
                : IconButton(tooltip: 'Run Payout Closing', onPressed: _runClosing, icon: const Icon(Icons.sync_rounded, color: BkUi.gold))),
        const SizedBox(height: 10),
        SizedBox(
          height: 46,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: BkUi.maroon,
              side: BorderSide(color: BkUi.maroon.withValues(alpha: 0.4)),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: _closing ? null : _runClosing,
            icon: const Icon(Icons.autorenew_rounded),
            label: const Text('Run Payout Closing', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ),
        AcUi.filterCard('Associates Pending Payout Balance', Icons.account_balance_wallet_rounded, [
          BkUi.two(
            BkUi.drop('Month', Icons.calendar_month_rounded, _month, _months, (v) => setState(() => _month = v ?? _month)),
            BkUi.drop('Year', Icons.event_rounded, _year, _years, (v) => setState(() => _year = v ?? _year)),
          ),
          BkUi.drop(
              'Status', Icons.flag_outlined, _status, const ['Pending / Payable', 'Paid', 'All'], (v) => setState(() => _status = v ?? _status)),
          const SizedBox(height: 14),
          BkUi.primaryButton('Live Wallet Balances', Icons.account_balance_wallet_rounded, _loading, _loading ? null : _load),
        ]),
        AcUi.stats([
          ('Associates', '${list.length}', Icons.groups_rounded, BkUi.maroon),
          ('Gross Comm.', BkUi.rs(gross), Icons.trending_up_rounded, BkUi.blue),
          ('Payable', BkUi.rs(payable), Icons.payments_rounded, BkUi.green),
        ]),
        AcUi.search(_search, 'Associate ID / Name…', () => setState(() {})),
        if (_loading)
          AcUi.loading()
        else if (list.isEmpty)
          BkUi.empty(Icons.account_balance_wallet_outlined, 'No pending payout')
        else
          for (var i = 0; i < list.length; i++) _card(i + 1, list[i]),
      ],
    );
  }

  Widget _card(int no, AcRow r) {
    final st = r.status;
    final paid = st.toLowerCase().contains('paid');
    String pct(List<String> k) {
      final v = r.n(k);
      return v == 0 ? '' : ' (${v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1)}%)';
    }

    final month = r.s(['month', 'payoutMonth', 'monthYear']);
    final year = r.s(['year']);
    return AcUi.record(
      no: no,
      title: r.s(['associateName', 'name', 'fullName']).toUpperCase(),
      subtitle: '${r.s([
        'associateCode',
        'associateId',
        'loginId'
      ])}  •  ${month.isEmpty ? '' : (year.isEmpty || month.contains(year) ? month : '$year-$month')}',
      status: st.isEmpty ? 'Payable' : st,
      amount: BkUi.rs(r.n(['payableAmount', 'netPayable', 'netPayout'])),
      rows: [
        [
          AcUi.cell('Cust. Paid', BkUi.rs(r.n(['customerPaid', 'custPaid', 'totalCustomerPaid', 'businessAmount']))),
          AcUi.cell('Gross Comm.${pct(['commissionPercent', 'grossPercent'])}', BkUi.rs(r.n(['grossCommission', 'grossComm', 'grossAmount'])),
              color: BkUi.blue),
        ],
        [
          AcUi.cell('TDS${pct(['tdsPercent'])}', BkUi.rs(r.n(['tds', 'tdsAmount'])), color: BkUi.red),
          AcUi.cell('Admin Charge${pct(['adminChargePercent', 'adminPercent'])}', BkUi.rs(r.n(['adminCharge', 'adminChargeAmount'])),
              color: BkUi.red),
        ],
        [
          AcUi.cell('Payments', '${r.n(['paymentsCount', 'paymentCount']).round()} payment(s)'),
          AcUi.cell('Date', r.d(['payoutDate', 'createdAt']))
        ],
      ],
      actions: paid ? const [] : [AcUi.action('Release Payout', Icons.send_rounded, BkUi.green, () => _release(r))],
    );
  }
}
