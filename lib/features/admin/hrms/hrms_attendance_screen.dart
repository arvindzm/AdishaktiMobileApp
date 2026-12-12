// HRMS: Attendance (Daily / Monthly View / Monthly Calendar) + Check-In/Out + Regularize
import '../../shared/presentation/notifications_screen.dart' show NotificationStore;
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../employee/employee_attendance_screen.dart' show EmployeeAttendanceService;
import '../../employee/live_camera_dialog.dart';
import 'hrms_api.dart';
import 'hrms_attendance_parts.dart';
import 'hrms_service.dart';
import 'hrms_widgets.dart';

class HrmsAttendanceScreen extends StatefulWidget {
  const HrmsAttendanceScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<HrmsAttendanceScreen> createState() => _HrmsAttendanceScreenState();
}

class _HrmsAttendanceScreenState extends State<HrmsAttendanceScreen> {
  late int _tab = widget.initialTab.clamp(0, 2);
  bool _loading = true, _demo = false, _busy = false;
  DateTime _day = DateTime.now();
  int _month = DateTime.now().month, _year = DateTime.now().year;
  List<HrEmployee> _emps = [];
  List<HrAttendance> _daily = [], _monthly = [];
  List<HrHoliday> _holidays = [];
  String _emp = 'All Employees', _status = 'All Statuses', _reg = 'All Regularizations';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final e = await HrmsService.employees();
      final m = await HrmsService.attendanceMonth(_year, _month);
      final d = (_day.year == _year && _day.month == _month) ? HrResult(m.items.where((a) => ymd(a.date) == ymd(_day)).toList(), m.demo) : await HrmsService.attendanceDay(_day);
      List<HrHoliday> h = [];
      try {
        h = (await HrmsService.holidays(_year)).items;
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _emps = e.items;
        _monthly = m.items;
        // daily tab: when the API gives the month list, show the latest days first (like the web)
        _daily = _dayFilterOn ? d.items : (m.items.where((a) => a.checkIn != null || a.code == 'LEAVE').toList()..sort((a, b) => b.date.compareTo(a.date)));
        _holidays = h;
        _demo = e.demo || m.demo;
      });
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _dayFilterOn = false;

  List<HrAttendance> _filter(List<HrAttendance> l) => l.where((a) {
    if (_emp != 'All Employees' && '${a.employeeName} (${a.employeeCode})' != _emp) return false;
    if (_status != 'All Statuses' && !a.status.toLowerCase().replaceAll('-', '').contains(_status.toLowerCase().replaceAll('-', ''))) return false;
    if (_reg != 'All Regularizations' && a.regularization.toLowerCase() != _reg.toLowerCase()) return false;
    return true;
  }).toList();

  @override
  Widget build(BuildContext context) => HrmsScaffold(
    page: 'Attendance',
    demo: _demo,
    loading: _loading,
    onRefresh: _load,
    children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: Hr.card(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          HrTabs(tabs: const ['Daily Attendance', 'Monthly View', 'Monthly Calendar'], index: _tab, onChanged: (i) => setState(() => _tab = i)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            HrButton('Check-In', Icons.login_rounded, _busy ? null : () => _selfPunch(true), color: const Color(0xFF2F7D52)),
            HrButton('Check-Out', Icons.logout_rounded, _busy ? null : () => _selfPunch(false), color: const Color(0xFFB4232C)),
            OutlinedButton.icon(onPressed: _adminPunch, icon: const Icon(Icons.how_to_reg_rounded, size: 18), label: const Text('Mark for Employee')),
            OutlinedButton.icon(onPressed: _regularize, icon: const Icon(Icons.edit_note_rounded, size: 18), label: const Text('Regularize')),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (_tab == 0)
              InkWell(
                onTap: () async {
                  final d = await Hr.pickDate(context, _day);
                  if (d == null) return;
                  _day = d;
                  _year = d.year;
                  _month = d.month;
                  _dayFilterOn = true;
                  _load();
                },
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Hr.line)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(_dayFilterOn ? Hr.nice(_day) : 'dd-mm-yyyy', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 6),
                    const Icon(Icons.calendar_today_outlined, size: 16),
                    if (_dayFilterOn)
                      InkWell(
                        onTap: () {
                          _dayFilterOn = false;
                          _load();
                        },
                        child: const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.close_rounded, size: 16)),
                      ),
                  ]),
                ),
              )
            else ...[
              HrDrop(value: hrMonths[_month - 1], items: hrMonths, width: 130, onChanged: (v) {
                _month = hrMonths.indexOf(v) + 1;
                _load();
              }),
              HrDrop(value: '$_year', items: [for (var y = DateTime.now().year - 2; y <= DateTime.now().year + 1; y++) '$y'], width: 90, onChanged: (v) {
                _year = int.parse(v);
                _load();
              }),
            ],
            HrDrop(value: _emp, items: ['All Employees', for (final e in _emps) '${e.name} (${e.code})'], width: 190, onChanged: (v) => setState(() => _emp = v)),
            if (_tab == 0) ...[
              HrDrop(value: _status, items: const ['All Statuses', 'Present', 'Late', 'Half-Day', 'Absent', 'On Leave'], width: 130, onChanged: (v) => setState(() => _status = v)),
              HrDrop(value: _reg, items: const ['All Regularizations', 'None', 'Pending', 'Approved', 'Rejected'], width: 170, onChanged: (v) => setState(() => _reg = v)),
            ],
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      if (_tab == 0) ..._dailyList(),
      if (_tab == 1) _monthlyView(),
      if (_tab == 2)
        HrSection(
          title: 'Monthly Attendance Calendar — ${hrMonths[_month - 1]} $_year',
          icon: Icons.calendar_month_outlined,
          subtitle: "Tap any employee's day badge to view punch-in/out times, location, and selfies.",
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: HrLegend()),
              IconButton(tooltip: 'API details', onPressed: () => showHrApiDetails(context, HrmsEndpoints.attendance), icon: const Icon(Icons.info_outline_rounded, size: 19, color: Hr.slate)),
            ]),
            const SizedBox(height: 10),
            HrMonthGrid(
              year: _year,
              month: _month,
              employees: _emp == 'All Employees' ? _emps : _emps.where((e) => '${e.name} (${e.code})' == _emp).toList(),
              records: _monthly,
              holidays: _holidays,
            ),
          ]),
        ),
    ],
  );

  List<Widget> _dailyList() {
    final l = _filter(_daily);
    if (l.isEmpty) return [const HrSection(title: 'Daily Attendance', child: HrEmpty('No attendance records for this filter.'))];
    return [for (final a in l) _dailyCard(a)];
  }

  Widget _punchTile(String k, String t, String place, IconData i, Color c) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(color: c.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withValues(alpha: 0.18))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(i, size: 14, color: c),
        const SizedBox(width: 4),
        Text(k, style: TextStyle(fontSize: 9.5, letterSpacing: 0.6, fontWeight: FontWeight.w900, color: c)),
      ]),
      const SizedBox(height: 3),
      Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Hr.ink)),
      const SizedBox(height: 2),
      Text(place.isEmpty ? 'No location' : place, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Hr.slate, fontWeight: FontWeight.w600)),
    ]),
  );

  Widget _dailyCard(HrAttendance a) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: Hr.card(),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      HrPersonHead(a.employeeName, a.employeeCode, sub: ymd(a.date), trailing: Hr.statusPill(a.status)),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _punchTile('PUNCH IN', hm12(a.checkIn), a.inAddress, Icons.login_rounded, Hr.green)),
        const SizedBox(width: 8),
        Expanded(child: _punchTile('PUNCH OUT', hm12(a.checkOut), a.outAddress, Icons.logout_rounded, Hr.red)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Hr.pill('${a.hours.toStringAsFixed(1)} hrs', Hr.maroon),
        const SizedBox(width: 6),
        if (a.lateMinutes > 0) Hr.pill('${a.lateMinutes}m late', Hr.amber),
        if (a.regularization.isNotEmpty && a.regularization.toLowerCase() != 'none') ...[const SizedBox(width: 6), Hr.pill('Reg: ${a.regularization}', Hr.status(a.regularization))],
        const Spacer(),
        if (a.regularization.toLowerCase() == 'pending' && a.id.isNotEmpty) ...[
          hrAct('', Icons.check_rounded, Hr.green, () => _regAction(a, true)),
          hrAct('', Icons.close_rounded, Hr.red, () => _regAction(a, false)),
        ],
        hrAct('View', Icons.visibility_outlined, Hr.maroon, () => showHrAttendanceDetails(context, a)),
      ]),
    ]),
  );

  Widget _monthlyView() {
    final list = _emp == 'All Employees' ? _emps : _emps.where((e) => '${e.name} (${e.code})' == _emp).toList();
    return HrSection(
      title: 'Monthly View — ${hrMonths[_month - 1]} $_year',
      child: list.isEmpty
          ? const HrEmpty('No employees found.')
          : Column(children: [
        for (final e in list)
          Builder(builder: (c) {
            final mine = _monthly.where((a) => a.employeeCode == e.code || (a.employeeCode.isEmpty && a.employeeId == e.id));
            int n(String code) => mine.where((a) => a.code == code).length;
            final hrs = mine.fold<double>(0, (s, a) => s + a.hours);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: Hr.itemDeco(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                HrPersonHead(e.name, e.code, sub: e.department, size: 38, trailing: Hr.pill('${hrs.toStringAsFixed(1)} hrs', Hr.maroon)),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Hr.pill('Present ${n('P')}', Hr.green),
                  Hr.pill('Late ${n('L')}', Hr.amber),
                  Hr.pill('Half-Day ${n('H')}', Hr.blue),
                  Hr.pill('Absent ${n('A')}', Hr.red),
                  Hr.pill('Leave ${n('LEAVE')}', Hr.purple),
                  Hr.pill('Week Off ${n('WO')}', Hr.slate),
                ]),
              ]),
            );
          }),
      ]),
    );
  }

  Future<void> _regAction(HrAttendance a, bool ok) async {
    try {
      final m = await HrmsService.regularizeAction(a.id, ok);
      NotificationStore.load(force: true); // update the bell
      if (!mounted) return;
      Hr.toast(context, m);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    }
  }

  Future<void> _regularize() async {
    if (_emps.isEmpty) return Hr.toast(context, 'No employees found.', error: true);
    var emp = _emps.first;
    var date = DateTime.now();
    final inT = TextEditingController(text: '10:00'), outT = TextEditingController(text: '18:00'), reason = TextEditingController();
    var busy = false;
    var reqStatus = 'Present';
    await hrSheet(context, 'Attendance Regularization', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HrDrop(value: '${emp.name} (${emp.code})', items: [for (final e in _emps) '${e.name} (${e.code})'], width: double.infinity, onChanged: (v) => set(() => emp = _emps.firstWhere((e) => '${e.name} (${e.code})' == v))),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () async {
          final d = await Hr.pickDate(c, date);
          if (d != null) set(() => date = d);
        },
        icon: const Icon(Icons.event_outlined),
        label: Text('Date: ${Hr.nice(date)}'),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: TextField(controller: inT, decoration: Hr.deco('Check-in (HH:MM)', Icons.login_rounded))),
        const SizedBox(width: 8),
        Expanded(child: TextField(controller: outT, decoration: Hr.deco('Check-out (HH:MM)', Icons.logout_rounded))),
      ]),
      const SizedBox(height: 10),
      HrDrop(value: reqStatus, items: const ['Present', 'Half Day', 'Absent'], width: double.infinity, onChanged: (v) => set(() => reqStatus = v)),
      const SizedBox(height: 10),
      TextField(controller: reason, maxLines: 2, decoration: Hr.deco('Reason *', Icons.notes_rounded)),
      const SizedBox(height: 14),
      HrButton(busy ? 'Saving…' : 'Submit Regularization', Icons.send_rounded, busy
          ? null
          : () async {
        if (reason.text.trim().isEmpty) return Hr.toast(c, 'Please enter a reason.', error: true);
        set(() => busy = true);
        try {
          final m = await HrmsService.regularize(emp: emp, date: date, inTime: inT.text.trim(), outTime: outT.text.trim(), reason: reason.text.trim(), requestedStatus: reqStatus);
          if (c.mounted) Navigator.pop(c, true);
          if (mounted) Hr.toast(context, m);
          _load();
        } catch (x) {
          set(() => busy = false);
          if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
        }
      }),
    ]));
  }

  /// Admin marks check-in / check-out for any employee → POST attendance/check-in | check-out
  Future<void> _adminPunch() async {
    if (_emps.isEmpty) return Hr.toast(context, 'No employees found.', error: true);
    var emp = _emps.first;
    var date = DateTime.now();
    final remarks = TextEditingController();
    var busy = false;
    Future<void> go(BuildContext c, void Function(void Function()) set, bool checkIn) async {
      set(() => busy = true);
      double? lat, lng;
      try {
        final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 10)));
        lat = p.latitude;
        lng = p.longitude;
      } catch (_) {
        // location is optional for admin punch
      }
      try {
        final m = await HrmsService.adminPunch(emp: emp, checkIn: checkIn, date: date, lat: lat, lng: lng, remarks: remarks.text.trim());
        if (c.mounted) Navigator.pop(c, true);
        if (mounted) Hr.toast(context, m);
        _load();
      } catch (x) {
        set(() => busy = false);
        if (c.mounted) Hr.toast(c, Hr.err(x), error: true);
      }
    }

    await hrSheet(context, 'Mark Attendance for Employee', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      HrDrop(value: '${emp.name} (${emp.code})', items: [for (final e in _emps) '${e.name} (${e.code})'], width: double.infinity, onChanged: (v) => set(() => emp = _emps.firstWhere((e) => '${e.name} (${e.code})' == v))),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () async {
          final d = await Hr.pickDate(c, date);
          if (d != null) set(() => date = d);
        },
        icon: const Icon(Icons.event_outlined),
        label: Text('Work date: ${Hr.nice(date)}'),
      ),
      const SizedBox(height: 10),
      TextField(controller: remarks, maxLines: 2, decoration: Hr.deco('Remarks (optional)', Icons.notes_rounded)),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: HrButton(busy ? 'Please wait…' : 'Check-In', Icons.login_rounded, busy ? null : () => go(c, set, true), color: const Color(0xFF2F7D52))),
        const SizedBox(width: 8),
        Expanded(child: HrButton(busy ? 'Please wait…' : 'Check-Out', Icons.logout_rounded, busy ? null : () => go(c, set, false), color: const Color(0xFFB4232C))),
      ]),
    ]));
  }

  /// Admin's own Check-In / Check-Out: live selfie + GPS → /v1/hrms/my-attendance
  Future<void> _selfPunch(bool checkIn) async {
    setState(() => _busy = true);
    try {
      Uint8List? bytes;
      if (kIsWeb) {
        bytes = await showLiveCameraDialog(context);
      } else {
        final shot = await ImagePicker().pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front, imageQuality: 55, maxWidth: 720);
        bytes = shot == null ? null : await shot.readAsBytes();
      }
      if (bytes == null) {
        if (mounted) Hr.toast(context, 'No photo was captured. A selfie is required to mark attendance.', error: true);
        return;
      }
      Position? pos;
      try {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) throw Exception('Location permission denied');
        pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)));
      } catch (_) {
        throw Exception('Location is required. Please allow location and turn on GPS.');
      }
      final place = await HrmsApi.placeName(pos.latitude, pos.longitude);
      final msg = await EmployeeAttendanceService.punch(checkIn: checkIn, photo: 'data:image/jpeg;base64,${base64Encode(bytes)}', lat: pos.latitude, lng: pos.longitude, accuracy: pos.accuracy, address: place.isNotEmpty ? place : '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}');
      if (!mounted) return;
      Hr.toast(context, msg);
      _load();
    } catch (x) {
      if (mounted) Hr.toast(context, Hr.err(x), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
