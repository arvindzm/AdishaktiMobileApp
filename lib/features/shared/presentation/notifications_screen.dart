import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/storage/session_storage.dart';
import '../../admin/hrms/hrms_api.dart';
import '../../associate/common/associate_api.dart';
import '../../../app/app.dart' show appMessengerKey;

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _maroon = Color(0xFF6B0F1A);
  static const _deep = Color(0xFF3A0A10);
  static const _gold = Color(0xFFC9A24A);
  static const _goldLight = Color(0xFFF3E3B5);
  static const _ink = Color(0xFF2B1D1F);
  static const _slate = Color(0xFF7D6E6A);
  static const _bg = Color(0xFFFAF6F0);

  String _activeFilter = 'All';

  List<(String, IconData)> get _filters => [
    ('All', Icons.all_inbox_rounded),
    ('Unread', Icons.mark_email_unread_outlined),
    ...switch (NotificationStore.role) {
      'employee' => const [('Leaves', Icons.event_busy_outlined), ('Attendance', Icons.how_to_reg_outlined), ('Salary', Icons.payments_outlined)],
      'customer' => const [('Bookings', Icons.home_work_outlined), ('Payments', Icons.payments_outlined)],
      'associate' => const [('Bookings', Icons.home_work_outlined), ('Payouts', Icons.payments_outlined), ('Team', Icons.groups_outlined)],
      _ => const [('Leaves', Icons.event_busy_outlined), ('Attendance', Icons.how_to_reg_outlined), ('Bookings', Icons.home_work_outlined), ('Payouts', Icons.payments_outlined)],
    },
  ];

  List<Map<String, dynamic>> get _notifications => NotificationStore.items;

  @override
  void initState() {
    super.initState();
    NotificationStore.load(force: true).then((_) {
      if (mounted) setState(() {});
    });
  }

  int get _unreadCount => _notifications.where((n) => n['isUnread'] == true).length;

  bool _matches(Map<String, dynamic> n, String filter) {
    switch (filter) {
      case 'Unread':
        return n['isUnread'] == true;
      case 'Bookings':
        return n['type'] == 'booking';
      case 'Payouts':
      case 'Payments':
      case 'Salary':
        return n['type'] == 'payout';
      case 'Leaves':
        return n['type'] == 'leave';
      case 'Attendance':
        return n['type'] == 'attendance';
      case 'Team':
        return n['type'] == 'team';
      default:
        return true;
    }
  }

  String _groupOf(String time) {
    final t = time.toLowerCase();
    if (t.contains('min') || t.contains('hour') || t.contains('just') || t.contains('today')) return 'Today';
    if (t.contains('yesterday')) return 'Yesterday';
    return 'Earlier';
  }

  Future<void> _goBack() async {
    if (context.canPop()) {
      context.pop();
      return;
    }
    final role = (await SessionStorage.getRole())?.trim().toLowerCase() ?? '';
    if (!mounted) return;
    if (role == 'customer') {
      context.go('/customer');
    } else if (role == 'associate') {
      context.go('/associate');
    } else if (role == 'employee') {
      context.go('/employee');
    } else {
      context.go('/admin');
    }
  }

  void _markAllRead() {
    if (_unreadCount == 0) return;
    HapticFeedback.lightImpact();
    setState(NotificationStore.markAllRead);
    _snack('All notifications marked as read.');
  }

  void _toggleRead(Map<String, dynamic> n) {
    HapticFeedback.selectionClick();
    setState(() => NotificationStore.setRead(n, n['isUnread'] == true));
  }

  void _delete(Map<String, dynamic> n) {
    late int index;
    setState(() => index = NotificationStore.remove(n));
    if (index < 0) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Notification deleted'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _deep,
        action: SnackBarAction(
          label: 'UNDO',
          textColor: _goldLight,
          onPressed: () {
            if (!mounted) return;
            setState(() => NotificationStore.restore(n, index));
          },
        ),
      ));
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating, backgroundColor: _deep));
  }

  Future<void> _refresh() async {
    await NotificationStore.load(force: true);
    if (!mounted) return;
    setState(() {});
  }

  /// Tap: open the related page directly (e.g. Leaves with the request highlighted), else show details.
  void _tap(Map<String, dynamic> n) {
    final r = n['route'] as String?;
    if (r == null || r.isEmpty) return _openDetails(n);
    if (n['isUnread'] == true) setState(() => NotificationStore.setRead(n, true));
    context.go(r);
  }

  void _openDetails(Map<String, dynamic> n) {
    if (n['isUnread'] == true) setState(() => NotificationStore.setRead(n, true));
    final color = n['color'] as Color;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(color: const Color(0xFFECE3D8), borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(n['icon'] as IconData, color: color, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(n['title'] as String,
                        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: _ink)),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.schedule_rounded, size: 13, color: _slate),
                      const SizedBox(width: 4),
                      Text(n['time'] as String,
                          style: const TextStyle(fontSize: 12, color: _slate, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      _typeTag(n['type'] as String, color),
                    ]),
                  ]),
                ),
              ]),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6F0),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gold.withValues(alpha: 0.25)),
                ),
                child: Text(n['message'] as String,
                    style: const TextStyle(fontSize: 14, color: _ink, height: 1.45, fontWeight: FontWeight.w500)),
              ),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _delete(n);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _slate,
                      backgroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(color: Color(0xFFECE3D8)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.pop(ctx);
                        final r = n['route'] as String?;
                        if (r != null && r.isNotEmpty) context.go(r);
                      },
                      child: Ink(
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_maroon, _deep]),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(n['route'] == null ? 'Got it' : 'Open Page',
                                style: const TextStyle(color: Color(0xFFF3E3B5), fontSize: 14, fontWeight: FontWeight.w900)),
                            if (n['route'] != null) ...[const SizedBox(width: 6), const Icon(Icons.arrow_forward_rounded, size: 17, color: Color(0xFFF3E3B5))],
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  /// Approve / Reject (or cancel) right from the notification
  @override
  Widget build(BuildContext context) {
    final filtered = _notifications.where((n) => _matches(n, _activeFilter)).toList();
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final n in filtered) {
      groups.putIfAbsent(_groupOf(n['time'] as String), () => []).add(n);
    }
    final order = ['Today', 'Yesterday', 'Earlier'].where(groups.containsKey).toList();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        title: const Text('Notifications', style: TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 19)),
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _gold.withValues(alpha: 0.35)),
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: _maroon),
              onPressed: _goBack,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: _maroon,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
            children: [
              _summaryCard(),
              const SizedBox(height: 16),
              if (NotificationStore.isDemo)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFFBF3E4), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE9C98A))),
                  child: const Text('Sample notifications: the HRMS server could not be reached. Pull down to refresh.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF8A6420), fontWeight: FontWeight.w700)),
                ),
              _filterBar(),
              const SizedBox(height: 8),
              if (filtered.isEmpty)
                _emptyState()
              else
                for (final g in order) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
                    child: Row(children: [
                      Text(g.toUpperCase(),
                          style: const TextStyle(
                              color: _slate, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                      const SizedBox(width: 10),
                      Expanded(child: Container(height: 1, color: const Color(0xFFECE3D8))),
                    ]),
                  ),
                  for (final n in groups[g]!) _tile(n),
                ],
              if (filtered.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('Tip: swipe right to mark read/unread • swipe left to delete',
                      textAlign: TextAlign.center, style: TextStyle(color: _slate, fontSize: 11)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────── Summary card ─────────────
  Widget _summaryCard() {
    final unread = _unreadCount;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_maroon, _deep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Row(children: [
        Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.10),
              border: Border.all(color: _gold.withValues(alpha: 0.6)),
            ),
            child: const Icon(Icons.notifications_rounded, color: _goldLight, size: 26),
          ),
          if (unread > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFB4232C),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _deep, width: 2),
                ),
                child: Text('$unread',
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
              ),
            ),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              unread == 0 ? "You're all caught up!" : '$unread unread notification${unread == 1 ? '' : 's'}',
              style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 3),
            Text('${_notifications.length} total updates',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: unread == 0 ? 0.45 : 1,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: unread == 0 ? null : _markAllRead,
              child: Ink(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_goldLight, _gold]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.done_all_rounded, size: 15, color: _deep),
                  SizedBox(width: 4),
                  Text('Read all', style: TextStyle(color: _deep, fontSize: 11.5, fontWeight: FontWeight.w900)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // ───────────── Filter bar ─────────────
  Widget _filterBar() {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final f = _filters[i];
          final selected = _activeFilter == f.$1;
          final count = _notifications.where((n) => _matches(n, f.$1)).length;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _activeFilter = f.$1);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                gradient: selected ? const LinearGradient(colors: [_maroon, _deep]) : null,
                color: selected ? null : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: selected ? _maroon : _gold.withValues(alpha: 0.3)),
                boxShadow: selected
                    ? [BoxShadow(color: _maroon.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3))]
                    : null,
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(f.$2, size: 15, color: selected ? _goldLight : _maroon),
                const SizedBox(width: 6),
                Text(f.$1,
                    style: TextStyle(
                        color: selected ? Colors.white : _ink, fontSize: 12.5, fontWeight: FontWeight.w800)),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: selected ? Colors.white.withValues(alpha: 0.18) : _gold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('$count',
                      style: TextStyle(
                          color: selected ? _goldLight : _maroon, fontSize: 10.5, fontWeight: FontWeight.w900)),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  // ───────────── Tile ─────────────
  Widget _tile(Map<String, dynamic> n) {
    final unread = n['isUnread'] == true;
    final color = n['color'] as Color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey('notif_${n['id']}'),
        background: _swipeBg(
          alignment: Alignment.centerLeft,
          color: const Color(0xFF3F5E78),
          icon: unread ? Icons.drafts_outlined : Icons.mark_email_unread_outlined,
          label: unread ? 'Mark read' : 'Mark unread',
        ),
        secondaryBackground: _swipeBg(
          alignment: Alignment.centerRight,
          color: const Color(0xFFB4232C),
          icon: Icons.delete_outline_rounded,
          label: 'Delete',
        ),
        confirmDismiss: (dir) async {
          if (dir == DismissDirection.startToEnd) {
            _toggleRead(n);
            return false;
          }
          return true;
        },
        onDismissed: (_) => _delete(n),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _tap(n),
            onLongPress: () => _toggleRead(n),
            child: Ink(
              decoration: BoxDecoration(
                color: unread ? const Color(0xFFFDFAF5) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: unread ? _gold.withValues(alpha: 0.55) : const Color(0xFFECE3D8)),
                boxShadow: [
                  BoxShadow(
                    color: _maroon.withValues(alpha: unread ? 0.08 : 0.04),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 4,
                    margin: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: unread ? color : Colors.transparent,
                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 14, 14, 14),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: color.withValues(alpha: 0.18)),
                          ),
                          child: Icon(n['icon'] as IconData, color: color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Expanded(
                                child: Text(
                                  n['title'] as String,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: unread ? FontWeight.w900 : FontWeight.w700,
                                    color: _ink,
                                  ),
                                ),
                              ),
                              if (unread)
                                Container(
                                  margin: const EdgeInsets.only(left: 8, top: 4),
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFB4232C),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(color: const Color(0xFFB4232C).withValues(alpha: 0.4), blurRadius: 6),
                                    ],
                                  ),
                                ),
                            ]),
                            const SizedBox(height: 4),
                            Text(
                              n['message'] as String,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, color: _slate, height: 1.35),
                            ),
                            const SizedBox(height: 8),
                            Row(children: [
                              const Icon(Icons.schedule_rounded, size: 12, color: _slate),
                              const SizedBox(width: 4),
                              Text(n['time'] as String,
                                  style: const TextStyle(fontSize: 11, color: _slate, fontWeight: FontWeight.w700)),
                              const SizedBox(width: 8),
                              _typeTag(n['type'] as String, color),
                            ]),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeTag(String type, Color color) {
    const labels = {
      'booking': 'Booking',
      'payout': 'Payment',
      'leave': 'Leave',
      'attendance': 'Attendance',
      'kyc': 'KYC',
      'team': 'Team',
      'system': 'System',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(labels[type] ?? 'Update',
          style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 0.3)),
    );
  }

  Widget _swipeBg({required Alignment alignment, required Color color, required IconData icon, required String label}) {
    final left = alignment == Alignment.centerLeft;
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (!left) Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12.5)),
        if (!left) const SizedBox(width: 6),
        Icon(icon, color: color),
        if (left) const SizedBox(width: 6),
        if (left) Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12.5)),
      ]),
    );
  }

  Widget _emptyState() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _gold.withValues(alpha: 0.3)),
      ),
      child: Column(children: [
        Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [_gold.withValues(alpha: 0.28), _gold.withValues(alpha: 0.08)]),
          ),
          child: const Icon(Icons.notifications_off_outlined, size: 32, color: _maroon),
        ),
        const SizedBox(height: 14),
        Text(
          _activeFilter == 'Unread' ? 'No unread notifications' : 'No notifications here',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, color: _ink),
        ),
        const SizedBox(height: 4),
        const Text("You're all caught up. New updates will appear here.",
            textAlign: TextAlign.center, style: TextStyle(color: _slate, fontSize: 12.5)),
      ]),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  NOTIFICATION STORE – one shared list + live unread count.
//  Dashboards' bell badge listens to NotificationStore.unreadCount.
//  1) Backend notifications API (GET notifications) for every role.
//  2) If that route is not ready: live updates built from real data
//     (leave decisions for employees, pending leave requests for admin).
//  3) Otherwise demo items for that role (isDemo = true → banner).
// ════════════════════════════════════════════════════════════════════
class NotificationStore {
  NotificationStore._();

  /// Notification routes (relative to the HRMS/API base, see HrmsApi.prefixes).
  static const listPath = '/notifications'; // GET ?page&limit
  static String readPath(String id) => '/notifications/$id/read'; // PATCH
  static const readAllPath = '/notifications/read-all'; // PATCH
  static String deletePath(String id) => '/notifications/$id'; // DELETE

  static final List<Map<String, dynamic>> _items = [];
  static final Set<String> _deleted = {};
  static final Set<String> _readLocal = {};
  static String _owner = '';
  static String role = '';
  static bool isDemo = false;
  static bool fromServer = false;
  static DateTime? _loadedAt;

  static List<Map<String, dynamic>> get items => _items;
  static final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);

  static String get _prefsKey => 'notif_state_$_owner';

  /// Loads (or reloads) notifications for the logged-in user.
  static Future<void> load({bool force = false}) async {
    role = (await SessionStorage.getRole())?.trim().toLowerCase() ?? '';
    final owner = '$role:${(await SessionStorage.getUserId()) ?? ''}';
    if (!force && owner == _owner && _loadedAt != null && DateTime.now().difference(_loadedAt!).inSeconds < 30) return;
    if (owner != _owner) {
      _owner = owner;
      _deleted.clear();
      _readLocal.clear();
      final p = await SharedPreferences.getInstance();
      final saved = p.getStringList(_prefsKey) ?? const [];
      for (final x in saved) {
        if (x.startsWith('d:')) _deleted.add(x.substring(2));
        if (x.startsWith('r:')) _readLocal.add(x.substring(2));
      }
    }
    _loadedAt = DateTime.now();
    List<Map<String, dynamic>> list;
    fromServer = false;
    isDemo = false;
    // Leave notifications come from the real HRMS routes (my-leaves for employees, leaves for admin).
    final live = await _derived();
    if (live != null) {
      list = live;
    } else {
      list = _demo(role);
      isDemo = true;
    }
    list.removeWhere((n) => _deleted.contains(n['id']));
    for (final n in list) {
      if (_readLocal.contains(n['id'])) n['isUnread'] = false;
    }
    list.sort((a, b) => (b['at'] as DateTime).compareTo(a['at'] as DateTime));
    final before = {for (final n in _items) n['id']};
    final firstLoad = _items.isEmpty && !_seenOnce;
    _items
      ..clear()
      ..addAll(list);
    _refreshCount();
    _seenOnce = true;
    // pop-up for anything new that arrived since the last check
    if (!firstLoad && !isDemo) {
      final fresh = list.where((n) => n['isUnread'] == true && !before.contains(n['id'])).toList();
      if (fresh.isNotEmpty) _popup(fresh.first, fresh.length);
    }
    _startPolling();
  }

  static bool _seenOnce = false;
  static Timer? _poll;

  /// Checks for new notifications every 45 seconds while the app is open.
  static void _startPolling() {
    _poll ??= Timer.periodic(const Duration(seconds: 45), (_) async {
      if (((await SessionStorage.getToken()) ?? '').isEmpty) return; // logged out
      await load(force: true);
    });
  }

  static void _popup(Map<String, dynamic> n, int count) {
    final m = appMessengerKey.currentState;
    if (m == null) return;
    m.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF6B0F1A),
      duration: const Duration(seconds: 5),
      content: Row(children: [
        const Icon(Icons.notifications_active_rounded, color: Color(0xFFF3E3B5)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(count > 1 ? '${n['title']} (+${count - 1} more)' : '${n['title']}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        ),
      ]),
    ));
  }

  // ── mapping ──
  static String _type(String raw) {
    final t = raw.toLowerCase();
    if (t.contains('leave')) return 'leave';
    if (t.contains('attend') || t.contains('punch') || t.contains('check')) return 'attendance';
    if (t.contains('book') || t.contains('plot')) return 'booking';
    if (t.contains('payout') || t.contains('payment') || t.contains('emi') || t.contains('salary') || t.contains('payroll')) return 'payout';
    if (t.contains('team') || t.contains('associate') || t.contains('downline')) return 'team';
    if (t.contains('kyc')) return 'kyc';
    return 'system';
  }

  static const _style = <String, (IconData, Color)>{
    'leave': (Icons.event_busy_outlined, Color(0xFF6B0F1A)),
    'attendance': (Icons.how_to_reg_outlined, Color(0xFF9C7A2E)),
    'booking': (Icons.home_work_outlined, Color(0xFF8B1A2B)),
    'payout': (Icons.payments_outlined, Color(0xFF2F7D52)),
    'team': (Icons.person_add_alt_1_outlined, Color(0xFF9C7A2E)),
    'kyc': (Icons.verified_user_outlined, Color(0xFF3F5E78)),
    'system': (Icons.notifications_active_outlined, Color(0xFF7D6E6A)),
  };

  static Map<String, dynamic> _make(String id, String title, String msg, String type, DateTime at, bool unread) {
    final st = _style[type] ?? _style['system']!;
    return {'id': id, 'title': title, 'message': msg, 'type': type, 'at': at, 'time': ago(at), 'icon': st.$1, 'color': st.$2, 'isUnread': unread};
  }

  static Map<String, dynamic> _fromApi(Map<String, dynamic> j) {
    final at = hd(j, ['createdAt', 'created_at', 'date', 'time', 'sentAt']) ?? DateTime.now();
    final read = hp(j, ['isRead', 'read', 'seen'], 'false').toLowerCase() == 'true' || hp(j, ['readAt']).isNotEmpty || hp(j, ['status']).toLowerCase() == 'read';
    return _make(
      hp(j, ['_id', 'id'], '${at.millisecondsSinceEpoch}'),
      hp(j, ['title', 'subject', 'heading'], 'Notification'),
      hp(j, ['message', 'body', 'description', 'text']),
      _type(hp(j, ['type', 'category', 'module', 'event', 'title'])),
      at,
      !read,
    );
  }

  /// "10 mins ago", "Yesterday", "12 Dec 2026"
  static String ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min${d.inMinutes == 1 ? '' : 's'} ago';
    final now = DateTime.now();
    if (t.year == now.year && t.month == now.month && t.day == now.day) return '${d.inHours} hour${d.inHours == 1 ? '' : 's'} ago';
    final y = now.subtract(const Duration(days: 1));
    if (t.year == y.year && t.month == y.month && t.day == y.day) return 'Yesterday';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${t.day} ${m[t.month - 1]} ${t.year}';
  }

  /// Live updates from real HRMS data when there is no notifications route.
  /// null = no live source reachable (→ demo).
  static Future<List<Map<String, dynamic>>?> _derived() async {
    if (role.contains('associate')) return _associateNotifications();
    final isAdmin = role.contains('admin') || role == 'hr' || role.contains('super');
    if (role != 'employee' && !isAdmin) return null;
    final out = <Map<String, dynamic>>[];
    String ds(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    String nice(String s) => s.isEmpty ? s : s.split(RegExp(r'[_\s]+')).map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}').join(' ');
    final week = DateTime.now().subtract(const Duration(days: 7));
    try {
      if (role == 'employee') {
        // GET my-leaves → leaves (+ server notifications if sent)
        final o = HrmsApi.obj(await HrmsApi.get(HrmsEndpoints.myLeaves));
        final server = HrmsApi.list(o['notifications'] ?? o['leaveNotifications'] ?? const []);
        for (final j in server) {
          out.add(_fromApi(j)..['route'] = '/employee/leaves');
        }
        if (server.isEmpty) {
          for (final l in HrmsApi.list(o['leaves'] ?? o['applications'] ?? o['leaveApplications'] ?? o['items'] ?? o).map(HrLeave.fromJson)) {
            final st = l.status.toLowerCase();
            if (st.contains('pending')) continue;
            final at = l.reviewedOn ?? l.appliedOn ?? l.from;
            final title = st.contains('approv')
                ? 'Leave Approved'
                : st.contains('reject')
                ? 'Leave Rejected'
                : st.contains('cancel')
                ? (st.contains('request') ? 'Leave Cancellation Requested' : 'Leave Cancelled')
                : 'Leave ${nice(l.status)}';
            out.add(_make('leave-${l.id}-$st', title,
                'Your ${l.leaveType} (${ds(l.from)} – ${ds(l.to)}) is ${nice(l.status).toLowerCase()}.${l.remarks.isEmpty ? '' : '\nRemarks: ${l.remarks}'}${l.reviewedBy.isEmpty ? '' : '\nBy: ${l.reviewedBy}'}',
                'leave', at, at.isAfter(week))
              ..['route'] = '/employee/leaves');
          }
        }
      } else {
        // GET leaves → new requests and cancellation requests from employees
        final d = await HrmsApi.get(HrmsEndpoints.leaves, {'page': 1, 'limit': 100});
        for (final l in HrmsApi.list(d).map(HrLeave.fromJson)) {
          final st = l.status.toLowerCase();
          final at = l.appliedOn ?? l.from;
          if (st.contains('pending')) {
            out.add(_make('leave-req-${l.id}', 'New Leave Request: ${l.employeeName.isEmpty ? 'Employee' : l.employeeName}',
                '${l.leaveType} • ${ds(l.from)} – ${ds(l.to)} (${l.days} day(s))${l.reason.isEmpty ? '' : '\nReason: ${l.reason}'}', 'leave', at, true)
              ..['leave'] = l
              ..['action'] = 'leave'
              ..['route'] = '/admin/hrms/leaves?id=${l.id}');
          } else if (st.contains('cancel') && st.contains('request')) {
            final at2 = l.reviewedOn ?? at;
            out.add(_make('leave-cancel-${l.id}', 'Leave Cancellation Request: ${l.employeeName.isEmpty ? 'Employee' : l.employeeName}',
                '${l.leaveType} • ${ds(l.from)} – ${ds(l.to)}', 'leave', at2, true)
              ..['leave'] = l
              ..['action'] = 'leave-cancel'
              ..['route'] = '/admin/hrms/leaves?id=${l.id}');
          }
        }
        // pending attendance regularizations
        try {
          final r = await HrmsApi.get(HrmsEndpoints.attendance, {'regularizationStatus': 'Pending', 'page': 1, 'limit': 50});
          for (final a in HrmsApi.list(r).map(HrAttendance.fromJson).where((a) => a.regularization.toLowerCase().contains('pend'))) {
            out.add(_make('reg-${a.id}', 'Regularization Request: ${a.employeeName.isEmpty ? 'Employee' : a.employeeName}',
                'Attendance correction for ${ds(a.date)}.', 'attendance', a.date, true)
              ..['regId'] = a.id
              ..['action'] = 'regularize'
              ..['route'] = '/admin/hrms/attendance');
          }
        } catch (_) {}
        // associates who submitted / updated KYC and wait for verification
        out.addAll(await _adminKycNotifications());
      }
    } catch (_) {
      return null;
    }
    return out;
  }

  /// Admin: KYC submitted by associates (from the existing /associates + /level-associates lists,
  /// each row carries kycDocuments). Shows every KYC that is filled but not yet verified/rejected.
  /// The id includes the KYC update time, so an updated KYC comes as a new notification.
  static Future<List<Map<String, dynamic>>> _adminKycNotifications() async {
    final out = <Map<String, dynamic>>[];
    final seen = <String>{};
    for (final src in [
      ('/associates', '/admin/associate/direct-associate-list'),
      ('/level-associates', '/admin/associate/level-associate-list'),
    ]) {
      try {
        final rows = AssociateApi.listOf(await AssociateApi.get(src.$1, query: {'page': 1, 'limit': 1000}));
        for (final j in rows) {
          final kyc = j['kycDocuments'] ?? j['kycDetails'] ?? j['kyc'];
          final k = kyc is Map ? kyc : const {};
          String g(List<String> keys) => hp(k, keys).isNotEmpty ? hp(k, keys) : hp(j, keys);
          final aadhaar = g(['aadharNumber', 'aadhaarNumber', 'aadharNo', 'aadhaarNo']);
          final pan = g(['panNumber', 'panNo']);
          if (aadhaar.isEmpty || pan.isEmpty) continue; // KYC not filled yet
          final st = g(['kycStatus', 'verificationStatus', 'status']).toLowerCase();
          final verifiedFlag = g(['isVerified', 'kycVerified', 'verified']).toLowerCase() == 'true';
          final done = verifiedFlag ||
              (st.contains('verified') && !st.contains('not') && !st.contains('unverified')) ||
              st.contains('approved') ||
              st.contains('reject');
          if (done) continue;
          final loginId = hp(j, ['loginId', 'associateCode', 'associateId', 'userId']);
          if (loginId.isEmpty || !seen.add(loginId.toUpperCase())) continue;
          final name = '${hp(j, ['firstName', 'name'])} ${hp(j, ['lastName'])}'.trim();
          final when = (kyc is Map ? hd(k, ['updatedAt', 'submittedAt', 'uploadedAt', 'createdAt']) : null) ??
              hd(j, ['kycUpdatedAt', 'kycSubmittedAt', 'updatedAt']);
          final at = when ?? DateTime.now();
          // stable id when the server gives no time (so "read" sticks and no repeat pop-ups)
          out.add(_make(when == null ? 'kyc-$loginId' : 'kyc-$loginId-${when.millisecondsSinceEpoch}', 'KYC Submitted: ${name.isEmpty ? loginId : name}',
              'Associate $loginId has submitted / updated KYC details. Verification pending.', 'kyc', at, true)
            ..['route'] = src.$2);
        }
      } catch (_) {}
    }
    return out;
  }

  /// Associate: GET /associates/me/notifications. Error = empty list (never demo data for associates).
  static Future<List<Map<String, dynamic>>> _associateNotifications() async {
    try {
      final rows = AssociateApi.listOf(await AssociateApi.get(AssociateEndpoints.notifications));
      return [
        for (final j in rows)
          _fromApi(j)
            ..['route'] = switch (_type(hp(j, ['type', 'category', 'module', 'event', 'title']))) {
              'booking' => '/associate/bookings',
              'payout' => '/associate',
              'kyc' => '/associate/profile/kyc',
              _ => '/associate',
            },
      ];
    } catch (_) {
      return [];
    }
  }

  static bool get _isAssociate => role.contains('associate');

  static List<Map<String, dynamic>> _demo(String role) {
    final n = DateTime.now();
    DateTime ago0(int mins) => n.subtract(Duration(minutes: mins));
    return switch (role) {
      'employee' => [
        _make('demo-e1', 'Leave Approved', 'Your Paid Leave for tomorrow has been approved by HR.', 'leave', ago0(25), true),
        _make('demo-e2', 'Punch Out Reminder', 'You have not punched out yet today.', 'attendance', ago0(180), false),
      ],
      'customer' => [
        _make('demo-c1', 'EMI Due Soon', 'Your next EMI is due in 5 days.', 'payout', ago0(60), true),
        _make('demo-c2', 'Booking Confirmed', 'Your plot booking has been confirmed.', 'booking', ago0(1600), false),
      ],
      'associate' => [
        _make('demo-a1', 'New Plot Booking Received', 'A plot was booked by your customer.', 'booking', ago0(10), true),
        _make('demo-a2', 'Payout Amount Disbursed', 'Your payout has been credited to your bank account.', 'payout', ago0(60), true),
        _make('demo-a3', 'New Associate Registered', 'A new associate joined your downline team.', 'team', ago0(1500), false),
      ],
      _ => [
        _make('demo-ad1', 'Leave Request', 'An employee has applied for leave. Review it in HR Management → Leaves.', 'leave', ago0(15), true),
        _make('demo-ad2', 'New Plot Booking', 'A new plot booking was created.', 'booking', ago0(120), true),
        _make('demo-ad3', 'System Update', 'The app was updated with the new HR Management module.', 'system', ago0(1500), false),
      ],
    };
  }

  // ── actions ──
  static Future<void> _save() async {
    _refreshCount();
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_prefsKey, [..._deleted.map((x) => 'd:$x'), ..._readLocal.map((x) => 'r:$x')]);
  }

  static void _refreshCount() => unreadCount.value = _items.where((n) => n['isUnread'] == true).length;

  static void markAllRead() {
    for (final n in _items) {
      n['isUnread'] = false;
      _readLocal.add(n['id'] as String);
    }
    _save();
    if (_isAssociate) AssociateApi.patch(AssociateEndpoints.notificationsReadAll).catchError((_) => null).ignore();
    if (role == 'employee') HrmsApi.patch(HrmsEndpoints.myLeaveNotificationsRead).ignore();
  }

  static void setRead(Map<String, dynamic> n, bool read) {
    n['isUnread'] = !read;
    read ? _readLocal.add(n['id'] as String) : _readLocal.remove(n['id']);
    _save();
    if (_isAssociate && read) {
      AssociateApi.patch(AssociateEndpoints.notificationRead(n['id'] as String)).catchError((_) => null).ignore();
    } else if (fromServer && read) {
      HrmsApi.patch(readPath(n['id'] as String)).ignore();
    }
  }

  static int remove(Map<String, dynamic> n) {
    final i = _items.indexOf(n);
    if (i < 0) return -1;
    _items.removeAt(i);
    _deleted.add(n['id'] as String);
    _save();
    if (fromServer) HrmsApi.delete(deletePath(n['id'] as String)).ignore();
    return i;
  }

  static void restore(Map<String, dynamic> n, int index) {
    _items.insert(index.clamp(0, _items.length), n);
    _deleted.remove(n['id']);
    _save();
  }
}
