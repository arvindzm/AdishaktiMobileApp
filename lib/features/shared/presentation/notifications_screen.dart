import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/storage/session_storage.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _maroon = Color(0xFF6B0F1A);
  static const _deep = Color(0xFF380808);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFFFE08A);
  static const _ink = Color(0xFF1E293B);
  static const _slate = Color(0xFF64748B);
  static const _bg = Color(0xFFF7F4F1);

  String _activeFilter = 'All';

  static const _filters = <(String, IconData)>[
    ('All', Icons.all_inbox_rounded),
    ('Unread', Icons.mark_email_unread_outlined),
    ('Bookings', Icons.home_work_outlined),
    ('Payouts', Icons.payments_outlined),
    ('Team', Icons.groups_outlined),
  ];

  List<Map<String, dynamic>> get _notifications => NotificationStore.items;

  @override
  void initState() {
    super.initState();
    NotificationStore.load().then((_) {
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
        return n['type'] == 'payout';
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
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() {});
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
                  decoration: BoxDecoration(color: const Color(0xFFE5DED8), borderRadius: BorderRadius.circular(4)),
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
                  color: const Color(0xFFFBF8F4),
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
                      foregroundColor: const Color(0xFFDC2626),
                      minimumSize: const Size.fromHeight(48),
                      side: BorderSide(color: const Color(0xFFDC2626).withValues(alpha: 0.35)),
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
                      onTap: () => Navigator.pop(ctx),
                      child: Ink(
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_maroon, _deep]),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: Text('Got it',
                              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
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
                      Expanded(child: Container(height: 1, color: const Color(0xFFEDE4DC))),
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
                  color: const Color(0xFFEF4444),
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
          color: const Color(0xFF2563EB),
          icon: unread ? Icons.drafts_outlined : Icons.mark_email_unread_outlined,
          label: unread ? 'Mark read' : 'Mark unread',
        ),
        secondaryBackground: _swipeBg(
          alignment: Alignment.centerRight,
          color: const Color(0xFFDC2626),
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
            onTap: () => _openDetails(n),
            onLongPress: () => _toggleRead(n),
            child: Ink(
              decoration: BoxDecoration(
                color: unread ? const Color(0xFFFFFBF5) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: unread ? _gold.withValues(alpha: 0.55) : const Color(0xFFEDE4DC)),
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
                                    color: const Color(0xFFEF4444),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(color: const Color(0xFFEF4444).withValues(alpha: 0.4), blurRadius: 6),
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
      'payout': 'Payout',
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
//  Read / unread / deleted state is saved on the phone.
// ════════════════════════════════════════════════════════════════════
class NotificationStore {
  NotificationStore._();

  static const _unreadKey = 'notif_unread_ids';
  static const _deletedKey = 'notif_deleted_ids';

  static final List<Map<String, dynamic>> _items = [
    {
      'id': '1',
      'title': 'New Plot Booking Received',
      'message': 'Plot #102 in Green Valley Enclave was booked by Rajesh Kumar.',
      'time': '10 mins ago',
      'type': 'booking',
      'icon': Icons.home_work_outlined,
      'isUnread': true,
      'color': const Color(0xFF6B0F1A),
    },
    {
      'id': '2',
      'title': 'Payout Amount Disbursed',
      'message': 'Your Level Income payout of ₹ 50,000 has been credited to your bank account.',
      'time': '1 hour ago',
      'type': 'payout',
      'icon': Icons.payments_outlined,
      'isUnread': true,
      'color': const Color(0xFF16A34A),
    },
    {
      'id': '3',
      'title': 'KYC Verification Approved',
      'message': 'Your Aadhaar and PAN card documents have been verified successfully.',
      'time': '3 hours ago',
      'type': 'kyc',
      'icon': Icons.verified_user_outlined,
      'isUnread': false,
      'color': const Color(0xFF2563EB),
    },
    {
      'id': '4',
      'title': 'New Associate Registered',
      'message': 'Sunita Verma registered under your downline team (Level 1).',
      'time': 'Yesterday',
      'type': 'team',
      'icon': Icons.person_add_alt_1_outlined,
      'isUnread': false,
      'color': const Color(0xFFB8860B),
    },
    {
      'id': '5',
      'title': 'System Maintenance Alert',
      'message': 'Scheduled system updates will take place tonight between 11:00 PM - 12:00 AM.',
      'time': '2 days ago',
      'type': 'system',
      'icon': Icons.notifications_active_outlined,
      'isUnread': false,
      'color': const Color(0xFF64748B),
    },
  ];

  static final Set<String> _deleted = {};
  static bool _loaded = false;

  static List<Map<String, dynamic>> get items => _items;

  static final ValueNotifier<int> unreadCount =
      ValueNotifier<int>(_items.where((n) => n['isUnread'] == true).length);

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    final unread = prefs.getStringList(_unreadKey);
    final deleted = prefs.getStringList(_deletedKey) ?? const <String>[];
    if (unread != null) {
      for (final n in _items) {
        n['isUnread'] = unread.contains(n['id']);
      }
    }
    _deleted.addAll(deleted);
    _items.removeWhere((n) => _deleted.contains(n['id']));
    _refreshCount();
  }

  static Future<void> _save() async {
    _refreshCount();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _unreadKey,
      _items.where((n) => n['isUnread'] == true).map((n) => n['id'] as String).toList(),
    );
    await prefs.setStringList(_deletedKey, _deleted.toList());
  }

  static void _refreshCount() {
    unreadCount.value = _items.where((n) => n['isUnread'] == true).length;
  }

  static void markAllRead() {
    for (final n in _items) {
      n['isUnread'] = false;
    }
    _save();
  }

  static void setRead(Map<String, dynamic> n, bool read) {
    n['isUnread'] = !read;
    _save();
  }

  static int remove(Map<String, dynamic> n) {
    final i = _items.indexOf(n);
    if (i < 0) return -1;
    _items.removeAt(i);
    _deleted.add(n['id'] as String);
    _save();
    return i;
  }

  static void restore(Map<String, dynamic> n, int index) {
    _items.insert(index.clamp(0, _items.length), n);
    _deleted.remove(n['id']);
    _save();
  }
}
