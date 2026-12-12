import 'dart:convert';
import '../shared/presentation/notifications_screen.dart' show NotificationStore;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../admin_plot_screens/plot/booking_screen.dart' show BkUi;
import '../../core/storage/session_storage.dart';
import 'package:file_picker/file_picker.dart';

import '../admin/common/widgets/admin_drawer.dart';
import '../admin/hrms/hrms_api.dart';

// ═══════════════════════════════════════════════════════════════════
//  EMPLOYEE  →  MY LEAVES   (apply · history · cancel)
//  Backend first; until the leave API exists requests stay on this phone.
// ═══════════════════════════════════════════════════════════════════
class LeaveRequest {
  final String id;
  final String type;
  final DateTime from;
  final DateTime to;
  final bool halfDay;
  final String reason;
  String status; // Pending / Approved / Rejected / Cancelled
  final DateTime appliedOn;
  final String remark;
  LeaveRequest(this.id, this.type, this.from, this.to, this.halfDay, this.reason, this.status, this.appliedOn, [this.remark = '']);

  double get days => halfDay ? 0.5 : to.difference(from).inDays + 1.0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'leaveType': type,
    'fromDate': _ymd(from),
    'toDate': _ymd(to),
    'halfDay': halfDay,
    'reason': reason,
    'status': status,
    'appliedOn': appliedOn.toIso8601String(),
    'remark': remark,
  };

  static LeaveRequest? fromJson(Map m) {
    String s(List<String> k) {
      for (final x in k) {
        final v = m[x];
        if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') return '$v'.trim();
      }
      return '';
    }

    final f = DateTime.tryParse(s(['fromDate', 'from', 'startDate']));
    if (f == null) return null;
    final t = DateTime.tryParse(s(['toDate', 'to', 'endDate'])) ?? f;
    final st = hp(m, ['status'], 'Pending');
    return LeaveRequest(
      s(['_id', 'id']),
      hp(m, ['leaveType.name', 'leaveTypeId.name', 'leaveTypeName', 'leaveType', 'type'], 'Leave'),
      f.toLocal(),
      t.toLocal(),
      s(['halfDay', 'isHalfDay']) == 'true',
      s(['reason', 'description', 'remarks']),
      st == st.toUpperCase() ? '${st[0]}${st.substring(1).toLowerCase().replaceAll('_', ' ')}' : st,
      DateTime.tryParse(s(['appliedOn', 'createdAt']))?.toLocal() ?? f,
      hp(m, ['adminRemark', 'remark', 'remarks', 'reviewRemarks', 'statusNotes']),
    );
  }
}

String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class EmployeeLeaveService {
  static bool lastWasLocal = false;

  static Future<String> _key() async => 'emp_leaves_${((await SessionStorage.getUserId()) ?? 'me').trim().toUpperCase()}';

  static Future<List<LeaveRequest>> _local() async {
    final p = await SharedPreferences.getInstance();
    try {
      return (jsonDecode(p.getString(await _key()) ?? '[]') as List).whereType<Map>().map(LeaveRequest.fromJson).whereType<LeaveRequest>().toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveLocal(List<LeaveRequest> l) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(await _key(), jsonEncode(l.map((e) => e.toJson()).toList()));
  }


  /// Balances returned by GET my-leaves (shown above the list)
  static List<HrLeaveBalance> balances = [];

  /// Leave types sent inside the my-leaves response (if any)
  static List<HrLeaveType> embeddedTypes = [];

  /// GET my-leaves → { leaves, balances }
  static Future<List<LeaveRequest>> mine({bool markRead = true}) async {
    try {
      final d = await HrmsApi.get(HrmsEndpoints.myLeaves);
      final o = HrmsApi.obj(d);
      final leaves = o['leaves'] ?? o['applications'] ?? o['leaveApplications'] ?? o['items'] ?? d;
      final bal = o['balances'] ?? o['leaveBalances'] ?? const [];
      balances = HrmsApi.list(bal).map(HrLeaveBalance.fromJson).toList();
      embeddedTypes = HrmsApi.list(o['leaveTypes'] ?? o['types'] ?? const []).map(HrLeaveType.fromJson).where((t) => t.id.isNotEmpty).toList();
      lastWasLocal = false;
      if (markRead) HrmsApi.patch(HrmsEndpoints.myLeaveNotificationsRead).ignore(); // mark leave notifications as read
      return HrmsApi.list(leaves).map(LeaveRequest.fromJson).whereType<LeaveRequest>().toList()..sort((a, b) => b.appliedOn.compareTo(a.appliedOn));
    } on HrmsOffline {
      lastWasLocal = true;
      balances = [];
      return (await _local())..sort((a, b) => b.appliedOn.compareTo(a.appliedOn));
    }
  }

  /// Leave types for the Apply form (server list, else names from balances, else defaults)
  /// Every type has the real leaveTypeId (needed by POST my-leaves).
  static Future<List<HrLeaveType>> types() async {
    try {
      final t = HrmsApi.list(await HrmsApi.get(HrmsEndpoints.leaveTypes)).map(HrLeaveType.fromJson).where((t) => t.name.isNotEmpty && t.id.isNotEmpty).toList();
      if (t.isNotEmpty) return t;
    } catch (_) {}
    if (embeddedTypes.isNotEmpty) return embeddedTypes;
    // ids from my-leaves balances
    final seen = <String>{};
    final fromBal = <HrLeaveType>[
      for (final b in balances)
        if (b.leaveTypeId.isNotEmpty && seen.add(b.leaveTypeId)) HrLeaveType(id: b.leaveTypeId, name: b.leaveType.isEmpty ? b.leaveTypeCode : b.leaveType, code: b.leaveTypeCode),
    ];
    if (fromBal.isNotEmpty) return fromBal;
    if (!lastWasLocal) return []; // server is online but sent no leave types → screen shows a clear message
    return [for (final n in ['Casual Leave', 'Sick Leave', 'Earned Leave', 'Unpaid Leave']) HrLeaveType(name: n)];
  }

  /// (optional document upload) + POST my-leaves
  static Future<String> apply(LeaveRequest l, {String typeId = '', Uint8List? doc, String docName = '', String halfDaySession = 'First Half'}) async {
    try {
      String docId = '';
      if (doc != null) {
        final up = await HrmsApi.post(HrmsEndpoints.myLeaveDocument, FormData.fromMap({'file': MultipartFile.fromBytes(doc, filename: docName.isEmpty ? 'leave_document' : docName)}));
        final o = HrmsApi.obj(up);
        docId = hp(o, ['id', '_id', 'fileId', 'photoFileId']);
      }
      if (typeId.isEmpty && !lastWasLocal) throw Exception('Leave type ID not found. Please pull down to refresh and select the leave type again.');
      // MyLeaveApplicationRequest {leaveTypeId, fromDate, toDate, isHalfDay, halfDaySession?, reason, attachmentFileId?}
      final r = await HrmsApi.post(HrmsEndpoints.myLeaves, {
        'leaveTypeId': typeId,
        'fromDate': _ymd(l.from),
        'toDate': _ymd(l.to),
        'isHalfDay': l.halfDay,
        if (l.halfDay) 'halfDaySession': halfDaySession,
        'reason': l.reason,
        if (docId.isNotEmpty) 'attachmentFileId': docId,
      });
      lastWasLocal = false;
      return HrmsApi.message(r, 'Leave request submitted');
    } on HrmsOffline {
      lastWasLocal = true;
      final all = await _local();
      all.add(l);
      await _saveLocal(all);
      return 'Leave request saved on this phone';
    }
  }

  /// PUT my-leaves/{id}/cancel {reason}
  static Future<String> cancel(LeaveRequest l, {String reason = 'Cancelled by employee'}) async {
    if (!lastWasLocal && l.id.isNotEmpty) {
      try {
        return HrmsApi.message(await HrmsApi.put(HrmsEndpoints.myLeaveCancel(l.id), {'reason': reason}), 'Leave cancelled');
      } on HrmsOffline {
        // fall through to this phone
      }
    }
    final all = await _local();
    for (final x in all) {
      if (x.id == l.id) x.status = 'Cancelled';
    }
    await _saveLocal(all);
    return 'Leave cancelled';
  }
}

// ═══════════════════════ SCREEN ═══════════════════════
class EmployeeLeavesScreen extends StatefulWidget {
  const EmployeeLeavesScreen({super.key});

  @override
  State<EmployeeLeavesScreen> createState() => _EmployeeLeavesScreenState();
}

class _EmployeeLeavesScreenState extends State<EmployeeLeavesScreen> {
  static const _maroon = BkUi.maroon;
  List<HrLeaveType> _types = [];
  static const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  List<LeaveRequest> _list = [];
  bool _loading = true;
  bool _local = false;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final l = await EmployeeLeaveService.mine();
      final t = await EmployeeLeaveService.types();
      if (!mounted) return;
      setState(() {
        _list = l;
        _types = t;
        _local = EmployeeLeaveService.lastWasLocal;
      });
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _d(DateTime d) => '${d.day.toString().padLeft(2, '0')} ${_mon[d.month - 1]} ${d.year}';

  Color _statusColor(String s) {
    final l = s.toLowerCase();
    if (l.contains('approv')) return BkUi.green;
    if (l.contains('reject')) return BkUi.red;
    if (l.contains('cancel')) return BkUi.slate;
    return BkUi.goldDark;
  }

  Future<void> _applySheet() async {
    if (_types.isEmpty) _types = await EmployeeLeaveService.types();
    if (!mounted) return;
    if (_types.isEmpty) {
      BkUi.toast(context, 'No leave types found on the server. Please ask HR/Admin to add leave types first.', error: true);
      return;
    }
    var type = _types.first;
    Uint8List? doc;
    var docName = '';
    DateTime? from = DateTime.now();
    DateTime? to = DateTime.now();
    var half = false;
    var session = 'First Half';
    var busy = false;
    var error = '';
    final reason = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final days = half ? 0.5 : (from != null && to != null ? to!.difference(from!).inDays + 1 : 0);
          Widget dateBox(String label, DateTime? v, ValueChanged<DateTime> onPick) => Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              BkUi.label(label),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  final p = await BkUi.date(ctx, v ?? DateTime.now());
                  if (p != null) set(() => onPick(p));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                  decoration: BoxDecoration(color: const Color(0xFFFAF6F0), borderRadius: BorderRadius.circular(14), border: Border.all(color: BkUi.line)),
                  child: Row(children: [
                    const Icon(Icons.event_rounded, size: 18, color: BkUi.goldDark),
                    const SizedBox(width: 8),
                    Text(v == null ? 'Select' : _d(v), style: const TextStyle(fontWeight: FontWeight.w800, color: BkUi.ink)),
                  ]),
                ),
              ),
            ]),
          );
          return Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: BkUi.line, borderRadius: BorderRadius.circular(4)))),
                const SizedBox(height: 12),
                const Text('Apply for Leave', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: _maroon)),
                const SizedBox(height: 4),
                const Text('Your request goes to Admin for approval', style: TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w600)),
                BkUi.drop('Leave Type', Icons.category_rounded, type.name, [for (final t in _types) t.name], (v) => set(() => type = _types.firstWhere((t) => t.name == v, orElse: () => type))),
                Row(children: [
                  dateBox('From Date', from, (p) {
                    from = p;
                    if (to == null || to!.isBefore(p)) to = p;
                  }),
                  const SizedBox(width: 10),
                  dateBox('To Date', to, (p) => to = p.isBefore(from ?? p) ? from : p),
                ]),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: _maroon,
                  value: half,
                  onChanged: (v) => set(() {
                    half = v;
                    if (v) to = from;
                  }),
                  title: const Text('Half-day leave', style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('Total: ${days == 0.5 ? '0.5' : days.toStringAsFixed(0)} day(s)', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                if (half)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Wrap(spacing: 8, children: [
                      for (final x in const ['First Half', 'Second Half'])
                        ChoiceChip(label: Text(x), selected: session == x, selectedColor: BkUi.goldLight, onSelected: (_) => set(() => session = x)),
                    ]),
                  ),
                BkUi.label('Reason'),
                TextField(
                  controller: reason,
                  maxLines: 3,
                  decoration: BkUi.deco('Write the reason for leave…', Icons.edit_note_rounded),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png']);
                    final f = r.firstOrNull;
                    if (f == null) return;
                    final b = await f.readAsBytes();
                    if (b.length > 5 * 1024 * 1024) {
                      if (ctx.mounted) BkUi.toast(ctx, 'File is too large. Maximum size is 5 MB.', error: true);
                      return;
                    }
                    set(() {
                      doc = b;
                      docName = f.name;
                    });
                  },
                  icon: Icon(doc == null ? Icons.attach_file_rounded : Icons.check_circle_rounded, size: 18),
                  label: Text(doc == null ? 'Attach document (optional)' : docName, overflow: TextOverflow.ellipsis),
                ),
                if (error.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFFBEFEF), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFF0B4B4))),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.error_outline_rounded, color: BkUi.red, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: SelectableText(error, style: const TextStyle(color: Color(0xFF8E1B22), fontWeight: FontWeight.w700, fontSize: 12.5))),
                    ]),
                  ),
                const SizedBox(height: 16),
                BkUi.primaryButton('Submit Leave Request', Icons.send_rounded, busy, () async {
                  if (from == null || to == null) return set(() => error = 'Please select dates.');
                  if (reason.text.trim().isEmpty) return set(() => error = 'Please write a reason.');
                  set(() {
                    busy = true;
                    error = '';
                  });
                  try {
                    final msg = await EmployeeLeaveService.apply(LeaveRequest(
                      DateTime.now().millisecondsSinceEpoch.toString(),
                      type.name,
                      from!,
                      to!,
                      half,
                      reason.text.trim(),
                      'Pending',
                      DateTime.now(),
                    ), typeId: type.id, doc: doc, docName: docName, halfDaySession: session);
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    if (mounted) BkUi.toast(context, msg);
                    _load();
                  } catch (e) {
                    set(() {
                      busy = false;
                      error = BkUi.err(e);
                    });
                  }
                }),
              ]),
            ),
          );
        },
      ),
    );
    reason.dispose();
  }

  Future<void> _cancel(LeaveRequest l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancel leave request?', style: TextStyle(fontWeight: FontWeight.w900, color: _maroon)),
        content: Text('${l.type} • ${_d(l.from)} – ${_d(l.to)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: BkUi.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, cancel')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final m = await EmployeeLeaveService.cancel(l);
      NotificationStore.load(force: true);
      if (!mounted) return;
      BkUi.toast(context, m);
      _load();
    } catch (e) {
      if (mounted) BkUi.toast(context, BkUi.err(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    double sum(String s) => _list.where((l) => l.status.toLowerCase().contains(s)).fold<double>(0, (a, l) => a + l.days);
    final shown = _filter == 'All' ? _list : _list.where((l) => l.status.toLowerCase().contains(_filter.toLowerCase())).toList();
    return Scaffold(
      backgroundColor: BkUi.cream,
      drawer: const AdminDrawer(),
      appBar: const AdminPremiumAppBar(title: 'My Leaves', icon: Icons.beach_access_rounded, portalLabel: 'EMPLOYEE'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _maroon,
        foregroundColor: Colors.white,
        onPressed: _applySheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Apply Leave', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: RefreshIndicator(
        color: _maroon,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 100),
          children: [
            BkUi.hero(Icons.beach_access_rounded, 'My Leaves', 'Apply for leave and track approval status'),
            if (_local)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFFBF3E4), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF3E3B5))),
                child: const Row(children: [
                  Icon(Icons.info_outline_rounded, color: Color(0xFFB7832F), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Leave API is not available on the server yet – requests are being saved on this device.',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF8A6420), fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            const SizedBox(height: 12),
            Row(children: [
              _sumTile('Pending', sum('pending'), BkUi.goldDark, Icons.hourglass_top_rounded),
              const SizedBox(width: 8),
              _sumTile('Approved', sum('approv'), BkUi.green, Icons.verified_rounded),
              const SizedBox(width: 8),
              _sumTile('Rejected', sum('reject'), BkUi.red, Icons.cancel_rounded),
            ]),
            if (EmployeeLeaveService.balances.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('My Leave Balance', style: TextStyle(fontWeight: FontWeight.w900, color: BkUi.ink)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final b in EmployeeLeaveService.balances)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: BkUi.line)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(b.leaveType.isEmpty ? 'Leave' : b.leaveType, style: const TextStyle(fontSize: 11.5, color: BkUi.slate, fontWeight: FontWeight.w700)),
                      Text('${b.left % 1 == 0 ? b.left.toInt() : b.left} left', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: BkUi.green)),
                    ]),
                  ),
              ]),
            ],
            const SizedBox(height: 14),
            SizedBox(
              height: 36,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final f in const ['All', 'Pending', 'Approved', 'Rejected', 'Cancelled'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f),
                      selected: _filter == f,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _filter = f),
                      selectedColor: _maroon,
                      backgroundColor: Colors.white,
                      side: BorderSide(color: _filter == f ? _maroon : BkUi.line),
                      labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _filter == f ? Colors.white : BkUi.ink),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 6),
            if (_loading)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: _maroon)))
            else if (shown.isEmpty)
              BkUi.empty(Icons.event_busy_rounded, 'No leave requests yet.\nTap "Apply Leave" to request one.')
            else
              for (final l in shown) _leaveCard(l),
          ],
        ),
      ),
    );
  }

  Widget _sumTile(String k, double v, Color c, IconData i) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: c, width: 4)),
        boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(i, size: 17, color: c),
        const SizedBox(height: 6),
        Text(v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: c)),
        Text('$k days', style: const TextStyle(fontSize: 10.5, color: BkUi.slate, fontWeight: FontWeight.w800)),
      ]),
    ),
  );

  Widget _leaveCard(LeaveRequest l) {
    final c = _statusColor(l.status);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BkUi.card().copyWith(border: Border(left: BorderSide(color: c, width: 4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: _maroon.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.event_note_rounded, color: _maroon, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.type, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: BkUi.ink)),
              Text(
                l.halfDay ? '${_d(l.from)} • Half-day' : '${_d(l.from)} – ${_d(l.to)} • ${l.days.toStringAsFixed(0)} day(s)',
                style: const TextStyle(fontSize: 12, color: BkUi.slate, fontWeight: FontWeight.w700),
              ),
            ]),
          ),
          BkUi.pill(l.status, c),
        ]),
        if (l.reason.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(l.reason, style: const TextStyle(fontSize: 13, color: BkUi.ink, fontWeight: FontWeight.w600)),
        ],
        if (l.remark.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('Admin: ${l.remark}', style: TextStyle(fontSize: 12, color: c, fontWeight: FontWeight.w800)),
        ],
        const SizedBox(height: 8),
        Row(children: [
          Text('Applied ${_d(l.appliedOn)}', style: const TextStyle(fontSize: 11, color: BkUi.slate, fontWeight: FontWeight.w600)),
          const Spacer(),
          if (l.status.toLowerCase().contains('pending') || l.status.toLowerCase().contains('approv'))
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: BkUi.red, visualDensity: VisualDensity.compact),
              onPressed: () => _cancel(l),
              icon: const Icon(Icons.close_rounded, size: 16),
              label: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
        ]),
      ]),
    );
  }
}
