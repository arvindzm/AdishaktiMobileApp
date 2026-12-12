import 'package:material_ui/material_ui.dart';

import '../../admin_accounts_models/accounts_model.dart';
import '../../admin_accounts_services/accounts_service.dart';
import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import 'approve_payment_screen.dart' show AcUi;

/// Credit Other Income – POST/GET /accounts/other-incomes · PATCH …/cancel
class CreditOtherIncomeScreen extends StatefulWidget {
  const CreditOtherIncomeScreen({super.key});

  @override
  State<CreditOtherIncomeScreen> createState() => _CreditOtherIncomeScreenState();
}

class _CreditOtherIncomeScreenState extends State<CreditOtherIncomeScreen> {
  final _id = TextEditingController();
  final _amount = TextEditingController();
  final _remark = TextEditingController();
  DateTime _date = DateTime.now();
  AcRow? _member;
  List<AcRow> _recent = [];
  bool _saving = false;
  bool _loading = true;
  bool _finding = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_id, _amount, _remark]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final l = await AccountsService.otherIncomes();
      if (mounted) setState(() => _recent = l);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _find() async {
    if (_id.text.trim().isEmpty) return;
    setState(() => _finding = true);
    try {
      final m = await AccountsService.findMember(_id.text);
      if (!mounted) return;
      setState(() => _member = m);
      if (m == null) BkUi.toast(context, 'No associate found with ID ${_id.text.trim()}', error: true);
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  Future<void> _save() async {
    final amt = double.tryParse(_amount.text.trim()) ?? 0;
    String? e;
    if (_id.text.trim().isEmpty) e = 'Please enter Associate ID';
    if (amt <= 0) e ??= 'Please enter Amount';
    if (e != null) return BkUi.toast(context, e, error: true);
    setState(() => _saving = true);
    try {
      final msg = await AccountsService.createOtherIncome({
        'associateCode':
        _member?.s(['associateCode', 'loginId']).isNotEmpty == true ? _member!.s(['associateCode', 'loginId']) : _id.text.trim().toUpperCase(),
        'amount': amt,
        'incomeDate': AccountsService.apiDate(_date),
        'remarks': _remark.text.trim(),
      });
      if (!mounted) return;
      BkUi.toast(context, msg);
      setState(() {
        _amount.clear();
        _remark.clear();
      });
      _load();
    } catch (err) {
      if (mounted) BkUi.toast(context, BkUi.err(err), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancel(AcRow r) async {
    final ok = await AcUi.formDialog(context, title: 'Cancel Income?', color: BkUi.red, confirm: 'Cancel Income');
    if (ok == null) return;
    try {
      final m = await AccountsService.cancelOtherIncome(r.id);
      if (!mounted) return;
      BkUi.toast(context, m);
      _load();
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _member?.s(['name', 'fullName', 'associateName']) ?? '';
    return AcUi.page(
      context,
      title: 'Credit Other Income',
      icon: Icons.savings_rounded,
      onRefresh: _load,
      children: [
        BkUi.hero(Icons.savings_rounded, 'Credit Other Income', 'Credit bonus / other income to an associate wallet'),
        AcUi.filterCard('Income Details', Icons.add_card_rounded, [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: AcUi.text(_id, 'Associate ID *', 'Enter Associate ID', Icons.badge_outlined, upper: true, onSubmit: _find)),
            const SizedBox(width: 8),
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: BkUi.maroon, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: _finding ? null : _find,
                child: _finding
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.search_rounded),
              ),
            ),
          ]),
          if (name.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: BkUi.pill('$name  •  ${_member!.s(['associateCode', 'loginId'])}', BkUi.green, icon: Icons.verified_rounded),
            ),
          BkUi.two(AcUi.text(_amount, 'Amount (₹) *', '0.00', Icons.currency_rupee_rounded, number: true),
              AcUi.date(context, 'Date *', _date, (d) => setState(() => _date = d ?? _date), clearable: false)),
          AcUi.text(_remark, 'Remark', 'Reason for income…', Icons.notes_rounded, lines: 2),
          const SizedBox(height: 14),
          BkUi.primaryButton('Credit Income Now', Icons.add_circle_rounded, _saving, _saving ? null : _save, color: BkUi.green),
        ]),
        AcUi.goldHeader('Recent Other Incomes', Icons.history_rounded, badge: '${_recent.length}'),
        if (_loading)
          AcUi.loading()
        else if (_recent.isEmpty)
          BkUi.empty(Icons.savings_outlined, 'No income credited yet')
        else ...[
            for (var i = 0; i < _recent.length; i++)
              AcUi.record(
                no: i + 1,
                title: _recent[i].s(['associateName', 'name']).isEmpty ? _recent[i].s(['associateCode']) : _recent[i].s(['associateName', 'name']),
                subtitle: [
                  _recent[i].s(['associateCode']),
                  _recent[i].s(['incomeNo', 'voucherNo'])
                ].where((x) => x.isNotEmpty).join(' • '),
                status: _recent[i].status.isEmpty ? null : _recent[i].status,
                amount: '+ ${BkUi.rs(_recent[i].n(['amount']))}',
                rows: [
                  [
                    AcUi.cell('Date', _recent[i].d(['incomeDate', 'date', 'createdAt'])),
                    AcUi.cell('Remark', _recent[i].remarks)
                  ],
                ],
                actions: _recent[i].status.toLowerCase().contains('cancel')
                    ? const []
                    : [AcUi.action('Cancel', Icons.block_rounded, BkUi.red, () => _cancel(_recent[i]))],
              ),
            AcUi.totals([
              ('Entries', '${_recent.length}', Colors.white),
              (
              'Total Credited',
              BkUi.rs(AccountsService.sum(_recent.where((r) => !r.status.toLowerCase().contains('cancel')), ['amount'])),
              BkUi.goldLight
              ),
            ]),
          ],
      ],
    );
  }
}
