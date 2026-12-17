// Attendance pieces shared by the HRMS Dashboard and the Attendance page:
// all-employee month grid + "punch details" sheet (time, selfie, location).
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../admin_plot_services/booking_service.dart';
import 'hrms_api.dart';
import 'hrms_widgets.dart';

const _days2 = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

Color hrCodeColor(String code) => switch (code) {
  'P' => Hr.green,
  'L' => Hr.amber,
  'H' => Hr.blue,
  'A' => Hr.red,
  'LEAVE' => const Color(0xFFB4232C),
  'WO' => Hr.slate,
  'HL' => Hr.purple,
  _ => Hr.slate,
};

/// Legend row: P/L Checked-In · H Half-Day · A Not Marked · LEAVE · WO · HL
class HrLegend extends StatelessWidget {
  const HrLegend({super.key});
  @override
  Widget build(BuildContext context) {
    Widget item(String c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: (c == 'LEAVE' || c == 'P') ? hrCodeColor(c) : hrCodeColor(c).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: hrCodeColor(c).withValues(alpha: 0.35)),
        ),
        child: Text(c == 'P' ? 'P / L' : c, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: (c == 'LEAVE' || c == 'P') ? Colors.white : hrCodeColor(c))),
      ),
      const SizedBox(width: 4),
      Text(t, style: const TextStyle(fontSize: 11, color: Hr.slate, fontWeight: FontWeight.w600)),
    ]);
    return Wrap(spacing: 10, runSpacing: 6, children: [
      item('P', 'Checked-In'),
      item('H', 'Half-Day'),
      item('A', 'Not Marked'),
      item('LEAVE', 'Approved Leave'),
      item('WO', 'Week Off'),
      item('HL', 'Holiday'),
    ]);
  }
}

/// Rows = employees, columns = days of the month. Tap a badge for details.
class HrMonthGrid extends StatelessWidget {
  const HrMonthGrid({super.key, required this.year, required this.month, required this.employees, required this.records, required this.holidays});
  final int year, month;
  final List<HrEmployee> employees;
  final List<HrAttendance> records;
  final List<HrHoliday> holidays;

  @override
  Widget build(BuildContext context) {
    final last = DateTime(year, month + 1, 0).day;
    final today = DateTime.now();
    final byKey = <String, HrAttendance>{};
    for (final r in records.where((r) => r.date.year == year && r.date.month == month)) {
      for (final k in [r.employeeCode, r.employeeId, r.employeeName.toLowerCase()]) {
        if (k.isNotEmpty) byKey['$k|${r.date.day}'] = r;
      }
    }
    final hol = {for (final h in holidays.where((h) => h.date.year == year && h.date.month == month)) h.date.day: h};
    const cell = 34.0;

    Widget head(int d) {
      final dt = DateTime(year, month, d);
      final red = dt.weekday == DateTime.sunday || dt.weekday == DateTime.saturday;
      final isToday = dt.year == today.year && dt.month == today.month && dt.day == today.day;
      return Container(
        width: cell,
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          gradient: isToday ? Hr.heroGradient : null,
          color: isToday ? null : (red ? Hr.red.withValues(alpha: 0.05) : null),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$d', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: isToday ? Colors.white : (red ? Hr.red : Hr.ink))),
          Text(_days2[dt.weekday - 1], style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: isToday ? Hr.gold : Hr.slate)),
        ]),
      );
    }

    Widget badge(HrEmployee e, int d) {
      final dt = DateTime(year, month, d);
      final r = byKey['${e.code}|$d'] ?? byKey['${e.id}|$d'] ?? byKey['${e.userId}|$d'] ?? byKey['${e.name.toLowerCase()}|$d'];
      if (r != null && r.employeeName.isEmpty) r.employeeName = e.name;
      if (r != null && r.employeeCode.isEmpty) r.employeeCode = e.code;
      String code;
      if (r != null) {
        code = r.code;
      } else if (hol.containsKey(d)) {
        code = 'HL';
      } else if (dt.weekday == DateTime.sunday) {
        code = 'WO';
      } else if (dt.isAfter(today)) {
        code = '';
      } else {
        code = 'A';
      }
      final c = hrCodeColor(code);
      return SizedBox(
        width: cell,
        child: Center(
          child: code.isEmpty
              ? const SizedBox(height: 24)
              : InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => showHrAttendanceDetails(context, r ?? HrAttendance(employeeId: e.id, employeeCode: e.code, employeeName: e.name, date: dt, status: _codeName(code)), holiday: hol[d]?.name),
            child: Container(
              width: 28,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: code == 'LEAVE' || code == 'P' ? LinearGradient(colors: [c, Color.lerp(c, Colors.black, 0.2)!], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                color: code == 'LEAVE' || code == 'P' ? null : c.withValues(alpha: code == 'WO' ? 0.06 : 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.withValues(alpha: code == 'LEAVE' || code == 'P' ? 0.9 : 0.35)),
                boxShadow: code == 'LEAVE' || code == 'P' ? [BoxShadow(color: c.withValues(alpha: 0.25), blurRadius: 4, offset: const Offset(0, 2))] : null,
              ),
              child: Text(code == 'LEAVE' ? 'LV' : code, style: TextStyle(fontSize: code.length > 1 ? 8.5 : 10, fontWeight: FontWeight.w900, color: code == 'LEAVE' || code == 'P' ? Colors.white : c)),
            ),
          ),
        ),
      );
    }

    if (employees.isEmpty) return const HrEmpty('No employees found.', icon: Icons.groups_outlined);
    const rowH = 46.0;
    Color zebra(int i) => i.isOdd ? Hr.bg : Colors.white;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Hr.line)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // fixed name column
        Container(
          width: 150,
          decoration: BoxDecoration(border: const Border(right: BorderSide(color: Hr.line)), boxShadow: [BoxShadow(color: Hr.deep.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(2, 0))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              height: 40,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.centerLeft,
              color: Hr.goldSoft,
              child: const Text('EMPLOYEE', style: TextStyle(fontSize: 10, letterSpacing: 1, fontWeight: FontWeight.w900, color: Hr.goldDark)),
            ),
            for (var i = 0; i < employees.length; i++)
              Container(
                height: rowH,
                color: zebra(i),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(children: [
                  Hr.avatar(employees[i].name, size: 28),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(employees[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Hr.ink)),
                      Text(employees[i].code, maxLines: 1, style: const TextStyle(fontSize: 9, color: Hr.goldDark, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ]),
              ),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(height: 40, color: Hr.goldSoft, padding: const EdgeInsets.symmetric(horizontal: 4), child: Row(children: [for (var d = 1; d <= last; d++) head(d)])),
              for (var i = 0; i < employees.length; i++)
                Container(height: rowH, color: zebra(i), padding: const EdgeInsets.symmetric(horizontal: 4), child: Row(children: [for (var d = 1; d <= last; d++) badge(employees[i], d)])),
            ]),
          ),
        ),
      ]),
    );
  }

  static String _codeName(String c) => switch (c) {
    'WO' => 'Week Off',
    'HL' => 'Holiday',
    'LEAVE' => 'On Leave',
    'A' => 'Not Marked',
    _ => c,
  };
}

/// Full URL for a relative photo path from the server.
String hrPhotoUrl(String p) {
  if (p.isEmpty || p.startsWith('data:') || p.startsWith('http')) return p;
  return 'http://${BookingService.serverIp}:5000${p.startsWith('/') ? '' : '/'}$p';
}

/// Selfie from a URL/base64, or (when only a file id is known) fetched from the server.
Widget hrPhotoAny(String p, String id, double size) {
  if (p.isNotEmpty || id.isEmpty) return hrPhoto(p, size);
  return FutureBuilder<Uint8List?>(
    future: HrmsApi.photoBytes(id),
    builder: (c, s) {
      if (s.connectionState != ConnectionState.done) {
        return SizedBox(width: size, height: size, child: const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Hr.maroon))));
      }
      final b = s.data;
      if (b == null || b.isEmpty) return hrPhoto('', size);
      return ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: size, height: size, child: Image.memory(b, fit: BoxFit.cover, errorBuilder: (_, __, ___) => hrPhoto('', size))));
    },
  );
}

Widget hrPhoto(String p, double size) {
  final url = hrPhotoUrl(p);
  Widget img;
  if (url.isEmpty) {
    img = Container(color: const Color(0xFFF6F0E8), child: const Icon(Icons.no_photography_outlined, color: Hr.slate));
  } else if (url.startsWith('data:')) {
    img = Image.memory(base64Decode(url.split(',').last), fit: BoxFit.cover);
  } else {
    img = Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: const Color(0xFFF6F0E8), child: const Icon(Icons.broken_image_outlined, color: Hr.slate)));
  }
  return ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: size, height: size, child: img));
}

/// Bottom sheet with punch-in / punch-out time, selfie and location.
void showHrAttendanceDetails(BuildContext context, HrAttendance r, {String? holiday}) {
  Widget punch(String label, DateTime? t, String photo, String photoId, String addr, double? lat, double? lng) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFFFAF6F0), borderRadius: BorderRadius.circular(14), border: Border.all(color: Hr.line)),
      child: Column(children: [
        GestureDetector(
          onTap: photo.isEmpty && photoId.isEmpty
              ? null
              : () => showDialog<void>(
            context: context,
            builder: (c) => Dialog(child: Padding(padding: const EdgeInsets.all(10), child: hrPhotoAny(photo, photoId, 300))),
          ),
          child: hrPhotoAny(photo, photoId, 90),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 11, color: Hr.slate, fontWeight: FontWeight.w800)),
        Text(hm12(t), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Hr.ink)),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.location_on_rounded, size: 13, color: addr.isNotEmpty || lat != null ? Hr.green : Hr.slate),
          const SizedBox(width: 2),
          Flexible(
            child: FutureBuilder<String>(
              // no place name from the server → find it from the GPS point
              future: (addr.isEmpty || HrmsApi.isCoords(addr)) && lat != null && lng != null ? HrmsApi.placeName(lat, lng) : Future.value(HrmsApi.isCoords(addr) ? '' : addr),
              builder: (c, snap) => Text(
                [if ((snap.data ?? '').isNotEmpty) snap.data!, if (lat != null && lng != null) '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}'].join('\n').ifEmpty(addr.isEmpty ? 'No location' : addr),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10.5, color: Hr.slate, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ]),
      ]),
    ),
  );

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.employeeName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Hr.ink)),
                Text('${r.employeeCode} • ${r.date.day} ${hrMonths[r.date.month - 1]} ${r.date.year}', style: const TextStyle(fontSize: 12, color: Hr.slate, fontWeight: FontWeight.w600)),
              ]),
            ),
            Hr.statusPill(holiday ?? r.status),
          ]),
          const SizedBox(height: 14),
          if (r.note.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Hr.purple.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(14), border: Border.all(color: Hr.purple.withValues(alpha: 0.3))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.event_available_rounded, color: Hr.purple, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(r.note, style: const TextStyle(fontSize: 12.5, color: Hr.ink, fontWeight: FontWeight.w600, height: 1.35))),
              ]),
            ),
          if (r.checkIn == null && r.checkOut == null && r.note.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(holiday != null ? 'Holiday: $holiday' : 'No punch recorded for this day', textAlign: TextAlign.center, style: const TextStyle(color: Hr.slate, fontWeight: FontWeight.w700)),
            )
          else ...[
            Row(children: [
              punch('Punch In', r.checkIn, r.inPhoto, r.inPhotoId, r.inAddress, r.inLat, r.inLng),
              const SizedBox(width: 10),
              punch('Punch Out', r.checkOut, r.outPhoto, r.outPhotoId, r.outAddress, r.outLat, r.outLng),
            ]),
            const SizedBox(height: 12),
            Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 6, children: [
              Hr.pill('Hours: ${r.hours.toStringAsFixed(1)}h', Hr.blue),
              Hr.pill('Late: ${r.lateMinutes}m', r.lateMinutes > 0 ? Hr.amber : Hr.green),
              Hr.pill('Regularization: ${r.regularization}', Hr.slate),
            ]),
          ],
        ]),
      ),
    ),
  );
}

extension on String {
  String ifEmpty(String v) => isEmpty ? v : this;
}

/// Shows what the server last answered for a route (helps match field names).
void showHrApiDetails(BuildContext context, String path) {
  final r = HrmsApi.lastResponse[path];
  hrSheet(context, 'API details', (c, set) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    if (r == null)
      const HrEmpty('No answer from the server for this list yet (demo data or server not reachable).')
    else ...[
      SelectableText('GET ${r.$1}', style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace', fontWeight: FontWeight.w700, color: Hr.blue)),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFFAF6F0), borderRadius: BorderRadius.circular(10), border: Border.all(color: Hr.line)),
        child: SelectableText(r.$2, style: const TextStyle(fontSize: 10.5, fontFamily: 'monospace')),
      ),
      const SizedBox(height: 6),
      const Text('Long-press to select and copy this text, then send it to the developer.', style: TextStyle(fontSize: 11, color: Hr.slate)),
    ],
  ]));
}
