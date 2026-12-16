// HRMS: Employee Master + Departments
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../employee/live_camera_dialog.dart';
import 'hrms_api.dart';
import 'hrms_service.dart';
import 'hrms_widgets.dart';

// ═════════════════════════ EMPLOYEES ═════════════════════════
class HrmsEmployeesScreen extends StatefulWidget {
  const HrmsEmployeesScreen({super.key});
  @override
  State<HrmsEmployeesScreen> createState() => _HrmsEmployeesScreenState();
}

class _HrmsEmployeesScreenState extends State<HrmsEmployeesScreen> {
  bool _loading = true, _demo = false;
  List<HrEmployee> _all = [];
  List<String> _depts = [], _sites = [];
  final _q = TextEditingController();
  String _dept = 'All Departments', _site = 'All Sites', _status = 'All Statuses';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await HrmsService.employees();
      final d = await HrmsService.departments(r.items);
      final s = await HrmsService.sites(r.items);
      if (!mounted) return;
      setState(() {
        _all = r.items;
        _demo = r.demo;
        _depts = d.map((e) => e.name).toList();
        _sites = s;
      });
    } catch (e) {
      if (mounted) Hr.toast(context, Hr.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<HrEmployee> get _shown {
    final q = _q.text.trim().toLowerCase();
    return _all.where((e) {
      if (_dept != 'All Departments' && e.department != _dept) return false;
      if (_site != 'All Sites' && e.site != _site) return false;
      if (_status != 'All Statuses' && e.status.toLowerCase() != _status.toLowerCase()) return false;
      if (q.isEmpty) return true;
      return '${e.code} ${e.name} ${e.phone} ${e.email}'.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) => HrmsScaffold(
    page: 'Employees',
    demo: _demo,
    loading: _loading,
    onRefresh: _load,
    children: [
      HrSection(
        title: 'Employee Master',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(alignment: Alignment.centerRight, child: HrButton('Add Employee', Icons.add_rounded, () => _edit(null))),
          const SizedBox(height: 10),
          TextField(controller: _q, onChanged: (_) => setState(() {}), decoration: Hr.deco('Code, name, phone, email…', Icons.search_rounded)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            HrDrop(value: _dept, items: ['All Departments', ..._depts], onChanged: (v) => setState(() => _dept = v)),
            HrDrop(value: _site, items: ['All Sites', ..._sites], width: 130, onChanged: (v) => setState(() => _site = v)),
            HrDrop(value: _status, items: const ['All Statuses', 'Active', 'Inactive', 'On Leave'], width: 130, onChanged: (v) => setState(() => _status = v)),
          ]),
          const SizedBox(height: 10),
          if (_shown.isEmpty) const HrEmpty('No employees match this filter.'),
          for (final e in _shown) _card(e),
        ]),
      ),
    ],
  );

  Widget _card(HrEmployee e) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: Hr.itemDeco(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      HrPersonHead(e.name, e.code, sub: e.type, size: 46, trailing: Hr.statusPill(e.status)),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Hr.bg, borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Hr.meta(Icons.apartment_outlined, '${e.department.isEmpty ? '—' : e.department}${e.designation.isEmpty ? '' : '  •  ${e.designation}'}'),
          const SizedBox(height: 5),
          Hr.meta(Icons.location_on_outlined, e.site.isEmpty ? '—' : e.site),
          if (e.userId.isNotEmpty) ...[const SizedBox(height: 5), Hr.meta(Icons.person_outline_rounded, 'Login: ${e.userId}', color: Hr.blue)],
          if (e.phone.isNotEmpty) ...[const SizedBox(height: 5), Hr.meta(Icons.call_outlined, e.phone)],
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        hrAct(e.docs > 0 ? 'Docs (${e.docs})' : 'Upload', Icons.upload_rounded, Hr.goldDark, () => _upload(e)),
        const Spacer(),
        hrAct('View', Icons.visibility_outlined, Hr.blue, () => _view(e)),
        hrAct('Edit', Icons.edit_outlined, Hr.maroon, () => _edit(e)),
        hrAct('', Icons.delete_outline_rounded, Hr.red, () => _delete(e)),
      ]),
    ]),
  );

  void _view(HrEmployee e) => hrSheet(context, e.name, (c, s) => Column(children: [
    hrKv('Code', e.code),
    hrKv('Login user', e.userId),
    hrKv('Phone', e.phone),
    hrKv('Email', e.email),
    hrKv('Department', e.department),
    hrKv('Designation', e.designation),
    hrKv('Site', e.site),
    hrKv('Type', e.type),
    hrKv('Shift', e.shift),
    hrKv('Joining date', e.joiningDate),
    hrKv('Private docs', '${e.docs}'),
    hrKv('Status', e.status, color: Hr.status(e.status)),
  ]));

  Future<void> _upload(HrEmployee e) async {
    // Ask: Live camera photo of the document, or pick a file (PDF / image)
    final src = await askPhotoSource(context, title: 'Upload Document', galleryLabel: 'Choose File (PDF / JPG / PNG)');
    if (src == null) return;
    if (!mounted) return;
    Uint8List bytes;
    String name;
    if (src == PhotoSource.camera) {
      final shot = await takeLivePhoto(context, front: false, hd: true, title: 'Capture Document', maxWidth: 1600, imageQuality: 80);
      if (shot == null) return;
      bytes = shot;
      name = 'document_${DateTime.now().millisecondsSinceEpoch}.jpg';
    } else {
      final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png']);
      final f = r.firstOrNull;
      if (f == null) return;
      bytes = await f.readAsBytes();
      name = f.name;
    }
    if (bytes.length > 5 * 1024 * 1024) {
      if (mounted) Hr.toast(context, 'File is too large. Maximum size is 5 MB.', error: true);
      return;
    }
    try {
      final m = await HrmsService.uploadDocument(e, bytes, name);
      if (!mounted) return;
      Hr.toast(context, m);
      setState(() {});
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  Future<void> _delete(HrEmployee e) async {
    if (!await Hr.confirm(context, 'Delete employee?', '${e.name} (${e.code}) will be removed.', ok: 'Delete')) return;
    try {
      final m = await HrmsService.deleteEmployee(e.id);
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  Future<void> _edit(HrEmployee? old) async {
    final isNew = old == null;
    final e = old == null
        ? HrEmployee(id: '', code: 'EMP-${DateTime.now().millisecondsSinceEpoch % 1000000}', name: '')
        : old.copy();
    final name = TextEditingController(text: e.name), code = TextEditingController(text: e.code), phone = TextEditingController(text: e.phone);
    final email = TextEditingController(text: e.email), desig = TextEditingController(text: e.designation), dept = TextEditingController(text: e.department);
    final site = TextEditingController(text: e.site), shift = TextEditingController(text: e.shift), join = TextEditingController(text: e.joiningDate);
    var type = e.type, status = e.status;
    var busy = false;
    final ok = await hrSheet(context, isNew ? 'Add Employee' : 'Edit Employee', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: name, decoration: Hr.deco('Full name *', Icons.person_outline)),
      const SizedBox(height: 10),
      TextField(controller: code, decoration: Hr.deco('Employee code *', Icons.tag_rounded)),
      const SizedBox(height: 10),
      TextField(controller: phone, keyboardType: TextInputType.phone, decoration: Hr.deco('Phone', Icons.phone_outlined)),
      const SizedBox(height: 10),
      TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: Hr.deco('Email', Icons.mail_outline)),
      const SizedBox(height: 10),
      TextField(controller: dept, decoration: Hr.deco('Department', Icons.apartment_outlined)),
      if (_depts.isNotEmpty)
        Wrap(spacing: 6, children: [for (final d in _depts) ActionChip(label: Text(d, style: const TextStyle(fontSize: 11)), onPressed: () => set(() => dept.text = d))]),
      const SizedBox(height: 10),
      TextField(controller: desig, decoration: Hr.deco('Designation', Icons.work_outline)),
      const SizedBox(height: 10),
      TextField(controller: site, decoration: Hr.deco('Site', Icons.location_on_outlined)),
      const SizedBox(height: 10),
      TextField(controller: shift, decoration: Hr.deco('Shift', Icons.av_timer_rounded)),
      const SizedBox(height: 10),
      TextField(
        controller: join,
        readOnly: true,
        decoration: Hr.deco('Joining date', Icons.event_outlined),
        onTap: () async {
          final d = await Hr.pickDate(c, DateTime.tryParse(join.text));
          if (d != null) set(() => join.text = ymd(d));
        },
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: HrDrop(value: type, items: const ['Full-Time', 'Part-Time', 'Backoffice', 'Field', 'Contract', 'Intern'], onChanged: (v) => set(() => type = v))),
        const SizedBox(width: 8),
        Expanded(child: HrDrop(value: status, items: const ['Active', 'Inactive', 'On Leave'], onChanged: (v) => set(() => status = v))),
      ]),
      const SizedBox(height: 16),
      HrButton(busy ? 'Saving…' : 'Save Employee', Icons.save_outlined, busy
          ? null
          : () async {
        if (name.text.trim().isEmpty || code.text.trim().isEmpty) {
          Hr.toast(c, 'Name and employee code are required.', error: true);
          return;
        }
        set(() => busy = true);
        e
          ..name = name.text.trim()
          ..code = code.text.trim()
          ..phone = phone.text.trim()
          ..email = email.text.trim()
          ..department = dept.text.trim()
          ..designation = desig.text.trim()
          ..site = site.text.trim()
          ..shift = shift.text.trim()
          ..joiningDate = join.text.trim()
          ..type = type
          ..status = status;
        try {
          final m = await HrmsService.saveEmployee(e, isNew: isNew);
          if (c.mounted) Navigator.pop(c, true);
          if (mounted) Hr.toast(context, m);
        } catch (x) {
          set(() => busy = false);
          if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
        }
      }),
    ]));
    if (ok == true) _load();
  }
}

// ═════════════════════════ DEPARTMENTS ═════════════════════════
class HrmsDepartmentsScreen extends StatefulWidget {
  const HrmsDepartmentsScreen({super.key});
  @override
  State<HrmsDepartmentsScreen> createState() => _HrmsDepartmentsScreenState();
}

class _HrmsDepartmentsScreenState extends State<HrmsDepartmentsScreen> {
  bool _loading = true, _demo = false;
  List<HrEmployee> _emps = [];
  List<HrDepartment> _depts = [];
  final _q = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await HrmsService.employees();
      final d = await HrmsService.departments(r.items);
      if (!mounted) return;
      setState(() {
        _emps = r.items;
        _depts = d;
        _demo = r.demo;
      });
    } catch (e) {
      if (mounted) Hr.toast(context, Hr.err(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _onLeave(HrEmployee e) => e.status.toLowerCase().contains('leave');

  Future<void> _editDept(HrDepartment? old) async {
    final d = old ?? HrDepartment(name: '');
    final name = TextEditingController(text: d.name), code = TextEditingController(text: d.code), desc = TextEditingController(text: d.description);
    var active = d.isActive, busy = false;
    final ok = await hrSheet(context, old == null ? 'Add Department' : 'Edit Department', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: name, decoration: Hr.deco('Department name *', Icons.business_rounded)),
      const SizedBox(height: 10),
      TextField(controller: code, textCapitalization: TextCapitalization.characters, decoration: Hr.deco('Code * (e.g. SALES)', Icons.tag_rounded)),
      const SizedBox(height: 10),
      TextField(controller: desc, maxLines: 2, decoration: Hr.deco('Description', Icons.notes_rounded)),
      SwitchListTile(value: active, onChanged: (v) => set(() => active = v), title: const Text('Active'), contentPadding: EdgeInsets.zero),
      const SizedBox(height: 8),
      HrButton(busy ? 'Saving…' : 'Save Department', Icons.save_outlined, busy
          ? null
          : () async {
        if (name.text.trim().isEmpty || code.text.trim().isEmpty) return Hr.toast(c, 'Name and code are required.', error: true);
        set(() => busy = true);
        try {
          final m = await HrmsService.saveDepartment(HrDepartment(id: d.id, name: name.text.trim(), code: code.text.trim().toUpperCase(), description: desc.text.trim(), isActive: active));
          if (c.mounted) Navigator.pop(c, true);
          if (mounted) Hr.toast(context, m);
        } catch (x) {
          set(() => busy = false);
          if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
        }
      }),
    ]));
    if (ok == true) _load();
  }

  Future<void> _deleteDept(HrDepartment d) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete department?'),
        content: Text('"${d.name}" will be deleted from the server.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete'))],
      ),
    );
    if (yes != true) return;
    try {
      final m = await HrmsService.deleteDepartment(d);
      if (mounted) Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final shown = _depts.where((d) => q.isEmpty || d.name.toLowerCase().contains(q) || d.staff.any((e) => e.name.toLowerCase().contains(q))).toList();
    return HrmsScaffold(
      page: 'Departments',
      demo: _demo,
      loading: _loading,
      onRefresh: _load,
      children: [
        HrStatGrid([
          HrStat('Departments', '${_depts.length}', '', Icons.corporate_fare_rounded, tone: Hr.slate),
          HrStat('Total Staff', '${_emps.length}', '', Icons.groups_outlined, tone: Hr.slate),
          HrStat('Active', '${_emps.where((e) => e.active).length}', '', Icons.person_add_alt_outlined, tone: Hr.green),
          HrStat('On Leave', '${_emps.where(_onLeave).length}', '', Icons.event_busy_outlined, tone: Hr.amber),
          HrStat('Inactive', '${_emps.where((e) => e.status.toLowerCase() == 'inactive').length}', '', Icons.person_off_outlined, tone: Hr.red),
        ]),
        const SizedBox(height: 12),
        HrSection(
          title: 'Departments (User Type)',
          subtitle: 'Departments from the HRMS server. Tap any department to view its employees and live status.',
          action: '+ Add Department',
          onAction: () => _editDept(null),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: _q, onChanged: (_) => setState(() {}), decoration: Hr.deco('Search department or employee', Icons.search_rounded)),
            const SizedBox(height: 8),
            if (shown.isEmpty) const HrEmpty('No departments found.'),
            for (final d in shown)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: Hr.itemDeco(),
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(gradient: Hr.heroGradient, borderRadius: BorderRadius.circular(12), border: Border.all(color: Hr.gold.withValues(alpha: 0.6))),
                      child: const Icon(Icons.apartment_rounded, color: Hr.goldLight, size: 20),
                    ),
                    iconColor: Hr.maroon,
                    collapsedIconColor: Hr.maroon,
                    title: Text(d.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: Hr.ink)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(spacing: 6, runSpacing: 4, children: [
                        Hr.pill('Total: ${d.staff.length}', Hr.slate),
                        Hr.pill('Active: ${d.staff.where((e) => e.active).length}', Hr.green),
                        Hr.pill('On Leave: ${d.staff.where(_onLeave).length}', Hr.amber),
                        Hr.pill('Inactive: ${d.staff.where((e) => e.status.toLowerCase() == 'inactive').length}', Hr.red),
                      ]),
                    ),
                    children: [
                      if (d.id.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(children: [
                            if (d.code.isNotEmpty) Hr.pill('Code: ${d.code}', Hr.purple),
                            if (!d.isActive) ...[const SizedBox(width: 6), Hr.pill('Inactive', Hr.red)],
                            const Spacer(),
                            TextButton.icon(onPressed: () => _editDept(d), icon: const Icon(Icons.edit_outlined, size: 16), label: const Text('Edit')),
                            TextButton.icon(onPressed: () => _deleteDept(d), icon: const Icon(Icons.delete_outline, size: 16, color: Hr.red), label: const Text('Delete', style: TextStyle(color: Hr.red))),
                          ]),
                        ),
                      if (d.staff.isEmpty) const Padding(padding: EdgeInsets.all(12), child: HrEmpty('No employees in this department.')),
                      for (final e in d.staff)
                        ListTile(
                          dense: true,
                          title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text('${e.code} • ${e.designation.isEmpty ? e.type : e.designation}'),
                          trailing: Hr.statusPill(e.status),
                        ),
                    ],
                  ),
                ),
              ),
          ]),
        ),
      ],
    );
  }
}
