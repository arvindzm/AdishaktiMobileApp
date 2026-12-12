import 'package:material_ui/material_ui.dart';

import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import 'approve_payment_screen.dart' show AcUi;

/// Expense Entry – GET /account-heads · POST/GET /accounts/expenses · PATCH …/cancel
class ExpenseEntryScreen extends StatefulWidget {
  const ExpenseEntryScreen({super.key});

  @override
  State<ExpenseEntryScreen> createState() => _ExpenseEntryScreenState();
}

class _ExpenseEntryScreenState extends State<ExpenseEntryScreen> {
  final _login = TextEditingController();
  final _paidTo = TextEditingController();
  final _amount = TextEditingController();
  final _narration = TextEditingController();
  DateTime _date = DateTime.now();
  String? _mode;
  AcRow? _head;
  List<AcRow> _heads = [];
  List<AcRow> _recent = [];
  bool _saving = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_login, _paidTo, _amount, _narration]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await Future.wait([AccountsService.accountHeads(), AccountsService.expenses()]);
      if (!mounted) return;
      setState(() {
        _heads = r[0];
        _recent = r[1];
      });
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _headName(AcRow h) {
    final n = h.s(['name', 'headName', 'accountHead', 'title']);
    final t = h.s(['headType', 'type']);
    return t.isEmpty ? n : '$n ($t)';
  }

  Future<void> _pickHead() async {
    final h = await BkUi.pick<AcRow>(context,
        title: 'Select Account Head',
        load: () async => _heads.isEmpty ? await AccountsService.accountHeads() : _heads,
        titleOf: (h) => h.s(['name', 'headName', 'accountHead', 'title']),
        subOf: (h) => [
          h.s(['headType', 'type']),
          h.s(['subHead', 'category'])
        ].where((x) => x.isNotEmpty).join(' › '),
        icon: Icons.account_tree_rounded);
    if (h != null) setState(() => _head = h);
  }

  Future<void> _save() async {
    final amt = double.tryParse(_amount.text.trim()) ?? 0;
    String? e;
    if (_head == null) e = 'Please select Account Head';
    if (amt <= 0) e ??= 'Please enter Amount';
    if (_mode == null) e ??= 'Please select Payment Mode';
    if (e != null) return BkUi.toast(context, e, error: true);
    setState(() => _saving = true);
    try {
      final msg = await AccountsService.createExpense({
        'loginId': _login.text.trim(),
        'paidTo': _paidTo.text.trim(),
        'accountHeadId': _head!.id,
        'expenseDate': AccountsService.apiDate(_date),
        'amount': amt,
        'paymentMode': _mode,
        'remarks': _narration.text.trim(),
      });
      if (!mounted) return;
      BkUi.toast(context, msg);
      setState(() {
        _amount.clear();
        _narration.clear();
        _paidTo.clear();
      });
      _load();
    } catch (err) {
      if (mounted) BkUi.toast(context, BkUi.err(err), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancel(AcRow r) async {
    final ok = await AcUi.formDialog(context, title: 'Cancel Expense?', color: BkUi.red, confirm: 'Cancel Expense');
    if (ok == null) return;
    try {
      final m = await AccountsService.cancelExpense(r.id);
      if (!mounted) return;
      BkUi.toast(context, m);
      _load();
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AcUi.page(
      context,
      title: 'Expense Entry',
      icon: Icons.receipt_rounded,
      onRefresh: _load,
      children: [
        BkUi.hero(Icons.receipt_rounded, 'Expense Entry', 'Record company expenses against an account head'),
        AcUi.filterCard('Record Expense', Icons.edit_note_rounded, [
          BkUi.two(AcUi.text(_login, 'Login ID', 'Associate / Staff ID', Icons.badge_outlined, upper: true),
              AcUi.text(_paidTo, 'Paid To', 'Vendor / Person', Icons.person_outline_rounded)),
          BkUi.selector('Account Head *', Icons.account_tree_rounded, _head == null ? '' : _headName(_head!), 'Select Account Head', _pickHead),
          BkUi.two(AcUi.date(context, 'Transaction Date *', _date, (d) => setState(() => _date = d ?? _date), clearable: false),
              AcUi.text(_amount, 'Amount (₹) *', '0.00', Icons.currency_rupee_rounded, number: true)),
          BkUi.drop('Payment Mode *', Icons.account_balance_rounded, _mode, BkUi.paymentModes, (v) => setState(() => _mode = v)),
          AcUi.text(_narration, 'Narration', 'Enter expense details…', Icons.notes_rounded, lines: 2),
          const SizedBox(height: 14),
          BkUi.primaryButton('Save Expense Record', Icons.save_rounded, _saving, _saving ? null : _save, color: BkUi.green),
        ]),
        AcUi.goldHeader('Recent Expenses', Icons.history_rounded, badge: '${_recent.length}'),
        if (_loading)
          AcUi.loading()
        else if (_recent.isEmpty)
          BkUi.empty(Icons.receipt_long_outlined, 'No expense recorded yet')
        else ...[
            for (var i = 0; i < _recent.length; i++) _card(i + 1, _recent[i]),
            AcUi.totals([
              ('Entries', '${_recent.length}', Colors.white),
              (
              'Total Expense',
              BkUi.rs(AccountsService.sum(_recent.where((r) => !r.status.toLowerCase().contains('cancel')), ['amount'])),
              BkUi.goldLight
              ),
            ]),
          ],
      ],
    );
  }

  Widget _card(int no, AcRow r) {
    final cancelled = r.status.toLowerCase().contains('cancel');
    final head = r.raw['accountHead'] ?? r.raw['accountHeadId'];
    final headName =
    head is Map ? AcRow(Map<String, dynamic>.from(head)).s(['name', 'headName']) : r.s(['accountHeadName', 'headName', 'accountHead']);
    return AcUi.record(
      no: no,
      title: headName.isEmpty ? 'Expense' : headName,
      subtitle: [
        r.s(['expenseNo', 'voucherNo']),
        r.s(['paidTo']),
        r.s(['loginId'])
      ].where((x) => x.isNotEmpty).join(' • '),
      status: r.status.isEmpty ? null : r.status,
      amount: BkUi.rs(r.n(['amount'])),
      amountColor: BkUi.red,
      rows: [
        [
          AcUi.cell('Date', r.d(['expenseDate', 'date', 'createdAt'])),
          AcUi.cell('Mode', r.s(['paymentMode']))
        ],
        if (r.remarks.isNotEmpty) [AcUi.cell('Narration', r.remarks)],
      ],
      actions: cancelled ? const [] : [AcUi.action('Cancel', Icons.block_rounded, BkUi.red, () => _cancel(r))],
    );
  }
}
