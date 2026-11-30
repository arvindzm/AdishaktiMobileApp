import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../shared/presentation/notifications_screen.dart';

class PremiumDrawerItem {
  final IconData icon;
  final String title;
  final String path;
  const PremiumDrawerItem({
    required this.icon,
    required this.title,
    required this.path,
  });
}

class PremiumDrawerGroup {
  final IconData icon;
  final String title;
  final List<PremiumDrawerItem> items;
  const PremiumDrawerGroup({
    required this.icon,
    required this.title,
    required this.items,
  });
}

class DrawerIdentity {
  final String name;
  final String id;
  final String email;
  const DrawerIdentity({
    required this.name,
    required this.id,
    required this.email,
  });
}

class PremiumAppDrawer extends StatefulWidget {
  const PremiumAppDrawer({
    super.key,
    required this.roleLabel,
    required this.dashboardPath,
    required this.footerLabel,
    required this.fallbackName,
    required this.groups,
    required this.loadIdentity,
  });

  final String roleLabel;
  final String dashboardPath;
  final String footerLabel;
  final String fallbackName;
  final List<PremiumDrawerGroup> groups;
  final Future<DrawerIdentity> Function() loadIdentity;

  @override
  State<PremiumAppDrawer> createState() => _PremiumAppDrawerState();
}

class _PremiumAppDrawerState extends State<PremiumAppDrawer> {
  static const _maroon = Color(0xFF6B0F1A);
  static const _deepMaroon = Color(0xFF380808);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFFFE08A);
  static const _ink = Color(0xFF261042);
  static const _slate = Color(0xFF64748B);

  final TextEditingController _searchCtrl = TextEditingController();
  String? _expandedMenu;
  DrawerIdentity? _identity;
  bool _isLoadingIdentity = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchIdentity();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _autoExpandCurrentRouteGroup();
  }

  void _autoExpandCurrentRouteGroup() {
    try {
      final location = GoRouterState.of(context).uri.toString();
      for (final g in widget.groups) {
        for (final item in g.items) {
          if (location == item.path || (item.path.length > 1 && location.startsWith(item.path))) {
            _expandedMenu = g.title;
            return;
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchIdentity() async {
    try {
      final id = await widget.loadIdentity();
      if (mounted) {
        setState(() {
          _identity = id;
          _isLoadingIdentity = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _identity = DrawerIdentity(name: widget.fallbackName, id: '', email: '');
          _isLoadingIdentity = false;
        });
      }
    }
  }

  void _navigateTo(String path) {
    HapticFeedback.selectionClick();
    Navigator.pop(context);
    context.go(path);
  }

  bool _isCurrentRoute(String path) {
    try {
      final location = GoRouterState.of(context).uri.toString();
      if (path == widget.dashboardPath) {
        return location == path || location == '$path/';
      }
      return location == path || (path.length > 1 && location.startsWith(path));
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFFCFAF9),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // 1. HEADER SECTION
          _buildHeader(context),

          // 2. SEARCH BAR
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2D8D6)),
                boxShadow: const [
                  BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2)),
                ],
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                style: const TextStyle(fontSize: 13, color: _ink, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'Search menu...',
                  hintStyle: const TextStyle(fontSize: 13, color: _slate, fontWeight: FontWeight.w500),
                  prefixIcon: const Icon(Icons.search_rounded, color: _maroon, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 16, color: _slate),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
          ),

          // 3. BODY MENU CONTENT (SEARCH RESULTS OR ACCORDION GROUPS)
          Expanded(
            child: _searchQuery.isNotEmpty ? _buildSearchResults() : _buildMenuContent(),
          ),

          // 4. FOOTER (LOGOUT + VERSION)
          _buildFooter(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final nameStr = (_identity?.name.trim().isNotEmpty ?? false) ? _identity!.name.trim() : widget.fallbackName;
    final emailStr = _identity?.email.trim() ?? '';
    final idStr = _identity?.id.trim() ?? '';
    final showEmail = emailStr.isNotEmpty && emailStr.toLowerCase() != nameStr.toLowerCase();

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4A0E12), _deepMaroon, Color(0xFF240404)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(right: -60, top: -60, child: _ring(200, 0.12)),
            Positioned(left: -40, bottom: -30, child: _ring(120, 0.10)),
            Positioned(right: 20, bottom: -40, child: _ring(150, 0.15)),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 1.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    _gold.withValues(alpha: 0),
                    _gold.withValues(alpha: 0.8),
                    _gold.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset(
                      AppAssets.logo,
                      height: 84,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(Icons.admin_panel_settings, color: _gold, size: 48),
                    ),
                    const SizedBox(height: 14),

                    if (_isLoadingIdentity)
                      const Text('...', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold))
                    else
                      Text(
                        nameStr,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.2,
                        ),
                      ),

                    if (showEmail) ...[
                      const SizedBox(height: 2),
                      Text(
                        emailStr,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],

                    const SizedBox(height: 8),

                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [_gold, _goldLight]),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2)),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_rounded, size: 12, color: _deepMaroon),
                              const SizedBox(width: 4),
                              Text(
                                widget.roleLabel,
                                style: const TextStyle(
                                  color: _deepMaroon,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (idStr.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _gold.withValues(alpha: 0.35)),
                            ),
                            child: Text(
                              'ID: $idStr',
                              style: const TextStyle(
                                color: _goldLight,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ring(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _gold.withValues(alpha: alpha), width: 1.2),
        ),
      );

  Widget _buildSearchResults() {
    final results = <Map<String, dynamic>>[];
    for (final group in widget.groups) {
      final gMatch = group.title.toLowerCase().contains(_searchQuery);
      for (final item in group.items) {
        if (gMatch || item.title.toLowerCase().contains(_searchQuery)) {
          results.add({'item': item, 'group': group.title});
        }
      }
    }

    if (results.isEmpty) {
      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 36, color: _slate),
            SizedBox(height: 8),
            Text('No menu found', style: TextStyle(color: _slate, fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      itemCount: results.length,
      itemBuilder: (context, idx) {
        final item = results[idx]['item'] as PremiumDrawerItem;
        final groupTitle = results[idx]['group'] as String;
        final isSel = _isCurrentRoute(item.path);

        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            color: isSel ? const Color(0xFFFFF2F2) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _navigateTo(item.path),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isSel ? _maroon.withValues(alpha: 0.3) : const Color(0xFFF0E9E7)),
                ),
                child: Row(
                  children: [
                    Icon(item.icon, size: 18, color: _maroon),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title, style: TextStyle(fontSize: 13, fontWeight: isSel ? FontWeight.w800 : FontWeight.w600, color: isSel ? _maroon : _ink)),
                          Text(groupTitle, style: const TextStyle(fontSize: 10, color: _slate, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 16, color: _slate),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenuContent() {
    final isDashActive = _isCurrentRoute(widget.dashboardPath);

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      children: [
        // DASHBOARD CARD
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _navigateTo(widget.dashboardPath),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: isDashActive
                    ? const LinearGradient(colors: [_maroon, _deepMaroon])
                    : null,
                color: isDashActive ? null : Colors.white,
                border: Border.all(
                  color: isDashActive ? _gold.withValues(alpha: 0.5) : const Color(0xFFF0E9E7),
                ),
                boxShadow: isDashActive
                    ? [BoxShadow(color: _maroon.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 4))]
                    : const [BoxShadow(color: Color(0x06000000), blurRadius: 4, offset: Offset(0, 2))],
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.dashboard_rounded,
                    color: isDashActive ? _goldLight : _maroon,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Dashboard',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: isDashActive ? FontWeight.w900 : FontWeight.w700,
                        color: isDashActive ? Colors.white : _ink,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: isDashActive ? _goldLight : _slate,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // MANAGEMENT SECTION LABEL
        const Padding(
          padding: EdgeInsets.only(left: 6, bottom: 8),
          child: Text(
            'MANAGEMENT',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
              color: _slate,
            ),
          ),
        ),

        // GROUPS LIST
        for (final group in widget.groups) _buildGroupTile(group),
      ],
    );
  }

  Widget _buildGroupTile(PremiumDrawerGroup group) {
    final isOpen = _expandedMenu == group.title;
    final hasActiveChild = group.items.any((it) => _isCurrentRoute(it.path));

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isOpen
                ? _maroon.withValues(alpha: 0.4)
                : (hasActiveChild ? _gold.withValues(alpha: 0.4) : const Color(0xFFF0E9E7)),
            width: isOpen ? 1.2 : 1,
          ),
          boxShadow: isOpen
              ? [BoxShadow(color: _maroon.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 3))]
              : const [BoxShadow(color: Color(0x04000000), blurRadius: 4, offset: Offset(0, 1))],
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _expandedMenu = isOpen ? null : group.title;
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        gradient: LinearGradient(
                          colors: isOpen
                              ? [_maroon, _deepMaroon]
                              : [_maroon.withValues(alpha: 0.12), _gold.withValues(alpha: 0.12)],
                        ),
                      ),
                      child: Icon(
                        group.icon,
                        size: 18,
                        color: isOpen ? _goldLight : _maroon,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        group.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isOpen || hasActiveChild ? FontWeight.w800 : FontWeight.w700,
                          color: isOpen ? _maroon : _ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: isOpen ? _maroon : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${group.items.length}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isOpen ? Colors.white : _slate,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: isOpen ? 0.25 : 0.0,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: isOpen ? _maroon : _slate,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              child: isOpen
                  ? Container(
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: _gold.withValues(alpha: 0.4), width: 1.5),
                        ),
                      ),
                      margin: const EdgeInsets.only(left: 18, right: 6, bottom: 8),
                      child: Column(
                        children: group.items.map((item) => _buildSubItem(item)).toList(),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubItem(PremiumDrawerItem item) {
    final active = _isCurrentRoute(item.path);

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _navigateTo(item.path),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: active ? const Color(0xFFFFF2F2) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 17,
                  color: active ? _maroon : _maroon.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      color: active ? _maroon : _ink,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: active ? _maroon : _slate,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFEDE4E2), width: 1)),
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final ok = await showPremiumLogoutDialog(context);
                if (!ok || !context.mounted) return;
                final router = GoRouter.of(context);
                Navigator.of(context).maybePop(); // close the drawer
                await SessionStorage.clear();
                router.go('/');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_maroon, _deepMaroon]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(color: _maroon.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3)),
                  ],
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.logout_rounded, color: _goldLight, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'Logout',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.footerLabel,
            style: const TextStyle(fontSize: 10, color: _slate, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// Helper function to load Admin identity
Future<DrawerIdentity> _loadAdminIdentity() async {
  String name = (await SessionStorage.getUserName() ?? '').trim();
  String email = (await SessionStorage.getUserEmail() ?? '').trim();
  String code = (await SessionStorage.getUserCode() ?? '').trim();

  if (name.isEmpty) {
    try {
      final token = await SessionStorage.getToken();
      if (token != null && token.isNotEmpty) {
        final dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 5),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        ));

        final baseUrls = ['http://10.0.2.2:5000/api', 'http://192.168.1.15:5000/api'];
        final profileEndpoints = ['/auth/me', '/auth/profile', '/admin/profile', '/users/me'];

        for (final baseUrl in baseUrls) {
          dio.options.baseUrl = baseUrl;
          bool success = false;
          for (final ep in profileEndpoints) {
            try {
              final response = await dio.get(ep);
              if (response.statusCode == 200 && response.data != null) {
                final data = response.data;
                Map<String, dynamic>? userObj;
                if (data is Map) {
                  if (data['user'] is Map) {
                    userObj = Map<String, dynamic>.from(data['user']);
                  } else if (data['admin'] is Map) {
                    userObj = Map<String, dynamic>.from(data['admin']);
                  } else if (data['data'] is Map && data['data']['user'] is Map) {
                    userObj = Map<String, dynamic>.from(data['data']['user']);
                  } else if (data['data'] is Map) {
                    userObj = Map<String, dynamic>.from(data['data']);
                  } else {
                    userObj = Map<String, dynamic>.from(data);
                  }
                }
                if (userObj != null) {
                  final fName = (userObj['firstName'] ?? userObj['first_name'] ?? '').toString().trim();
                  final lName = (userObj['lastName'] ?? userObj['last_name'] ?? '').toString().trim();
                  final combined = '$fName $lName'.trim();
                  name = (userObj['name'] ?? userObj['fullName'] ?? userObj['full_name'] ?? userObj['username'] ?? (combined.isNotEmpty ? combined : null) ?? '').toString().trim();
                  email = (userObj['email'] ?? userObj['emailId'] ?? '').toString().trim();
                  code = (userObj['associateCode'] ?? userObj['adminCode'] ?? userObj['code'] ?? userObj['userCode'] ?? userObj['employeeId'] ?? userObj['loginId'] ?? userObj['_id'] ?? '').toString().trim();
                  if (name.isNotEmpty) await SessionStorage.saveUserName(name);
                  if (email.isNotEmpty) await SessionStorage.saveUserEmail(email);
                  if (code.isNotEmpty) await SessionStorage.saveUserCode(code);
                  success = true;
                  break;
                }
              }
            } catch (_) {}
          }
          if (success) break;
        }
      }
    } catch (_) {}
  }

  if (name.isEmpty) {
    final fallbackId = await SessionStorage.getUserId();
    name = (fallbackId != null && fallbackId.trim().isNotEmpty) ? fallbackId.trim() : 'Admin';
  }
  if (email.isEmpty) {
    final fallbackEmail = await SessionStorage.getUserId();
    if (fallbackEmail != null && fallbackEmail.contains('@')) {
      email = fallbackEmail.trim();
    }
  }

  return DrawerIdentity(name: name, id: code, email: email);
}

class AdminDrawer extends StatelessWidget {
  const AdminDrawer({super.key});

  static const _groups = [
    PremiumDrawerGroup(
      icon: Icons.store_outlined,
      title: 'Masters',
      items: [
        PremiumDrawerItem(icon: Icons.domain, title: 'Project Masters', path: '/admin/masters?step=0'),
        PremiumDrawerItem(icon: Icons.map_outlined, title: 'Sector Master', path: '/admin/masters?step=1'),
        PremiumDrawerItem(icon: Icons.grid_on, title: 'Block Master', path: '/admin/masters?step=2'),
        PremiumDrawerItem(icon: Icons.aspect_ratio, title: 'Plot Size Master', path: '/admin/masters?step=3'),
        PremiumDrawerItem(icon: Icons.grade_outlined, title: 'PLC Master', path: '/admin/masters?step=4'),
        PremiumDrawerItem(icon: Icons.home_work_outlined, title: 'Plot Master', path: '/admin/masters?step=5'),
        PremiumDrawerItem(icon: Icons.account_balance, title: 'Add Bank', path: '/admin/masters?step=6'),
        PremiumDrawerItem(icon: Icons.percent_rounded, title: 'Set Charges', path: '/admin/masters?step=7'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.admin_panel_settings_outlined,
      title: 'Permission',
      items: [
        PremiumDrawerItem(icon: Icons.person_add_outlined, title: 'Add Users', path: '/admin/permissions?tab=0'),
        PremiumDrawerItem(icon: Icons.format_list_bulleted, title: 'User List', path: '/admin/permissions?tab=1'),
        PremiumDrawerItem(icon: Icons.security_outlined, title: 'Set Permission', path: '/admin/permissions?tab=2'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.groups_outlined,
      title: 'Team',
      items: [
        PremiumDrawerItem(icon: Icons.account_tree_outlined, title: 'Tree', path: '/admin/team/tree'),
        PremiumDrawerItem(icon: Icons.person_outline, title: 'Direct', path: '/admin/team/direct'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.badge_outlined,
      title: 'Associate',
      items: [
        PremiumDrawerItem(icon: Icons.app_registration, title: 'Level Registration', path: '/admin/associate/level-registration'),
        PremiumDrawerItem(icon: Icons.recent_actors_outlined, title: 'Level Associate List', path: '/admin/associate/level-associate-list'),
        PremiumDrawerItem(icon: Icons.person_add_alt_1_outlined, title: 'Direct Registration', path: '/admin/associate/direct-registration'),
        PremiumDrawerItem(icon: Icons.format_list_numbered, title: 'Direct Associate List', path: '/admin/associate/direct-associate-list'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.people_outline_rounded,
      title: 'Customer',
      items: [
        PremiumDrawerItem(icon: Icons.person_add_outlined, title: 'Registration', path: '/admin/customer/registration'),
        PremiumDrawerItem(icon: Icons.format_list_bulleted, title: 'List', path: '/admin/customers'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.work_outline_rounded,
      title: 'HR Management',
      items: [
        PremiumDrawerItem(icon: Icons.payments_outlined, title: 'Employee Salary', path: '/admin/hr/salary'),
        PremiumDrawerItem(icon: Icons.receipt_long_outlined, title: 'Employee Salary Slip', path: '/admin/hr/salary-slip'),
        PremiumDrawerItem(icon: Icons.how_to_reg_outlined, title: 'Apply Attendance', path: '/admin/hr/apply-attendance'),
        PremiumDrawerItem(icon: Icons.event_note_outlined, title: 'Attendance Report', path: '/admin/hr/attendance-report'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.agriculture_outlined,
      title: 'Kisan Management',
      items: [
        PremiumDrawerItem(icon: Icons.person_add_alt_outlined, title: 'Registration', path: '/admin/kisan/registration'),
        PremiumDrawerItem(icon: Icons.format_list_bulleted, title: 'Kisan List', path: '/admin/kisan/list'),
        PremiumDrawerItem(icon: Icons.receipt_long_outlined, title: 'Kisan Ledger', path: '/admin/kisan/ledger'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.trending_up_rounded,
      title: 'Investor',
      items: [
        PremiumDrawerItem(icon: Icons.person_add_alt_1_outlined, title: 'Registration', path: '/admin/investor/registration'),
        PremiumDrawerItem(icon: Icons.format_list_bulleted, title: 'List', path: '/admin/investor/list'),
        PremiumDrawerItem(icon: Icons.receipt_long_outlined, title: 'Investor Ledger', path: '/admin/investor/ledger'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.location_city_outlined,
      title: 'Plot',
      items: [
        PremiumDrawerItem(icon: Icons.book_online_outlined, title: 'Booking', path: '/admin/plot/booking'),
        PremiumDrawerItem(icon: Icons.format_list_bulleted, title: 'List', path: '/admin/plot/booking-list'),
        PremiumDrawerItem(icon: Icons.payments_outlined, title: 'Pay Plot Amount', path: '/admin/plot/pay-amount'),
        PremiumDrawerItem(icon: Icons.price_check_outlined, title: 'Pay EMI', path: '/admin/plot/pay-emi'),
        PremiumDrawerItem(icon: Icons.cancel_outlined, title: 'Cancel Plot', path: '/admin/plot/cancel'),
        PremiumDrawerItem(icon: Icons.event_busy_outlined, title: 'Cancel Plot List', path: '/admin/plot/cancel-list'),
        PremiumDrawerItem(icon: Icons.front_hand_outlined, title: 'Hold Plot', path: '/admin/plot/hold'),
        PremiumDrawerItem(icon: Icons.list_alt, title: 'Plot Hold List', path: '/admin/plot/hold-list'),
        PremiumDrawerItem(icon: Icons.draw_outlined, title: 'Plot Registry', path: '/admin/plot/registry'),
        PremiumDrawerItem(icon: Icons.description_outlined, title: 'Plot Registry List', path: '/admin/plot/registry-list'),
        PremiumDrawerItem(icon: Icons.receipt_outlined, title: 'Print Receipt', path: '/admin/plot/print-receipt'),
        PremiumDrawerItem(icon: Icons.grid_view_outlined, title: 'Plot Status', path: '/admin/plot/status'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Accounts',
      items: [
        PremiumDrawerItem(icon: Icons.rule_folder_outlined, title: 'Approve Payment', path: '/admin/accounts/approve-payment'),
        PremiumDrawerItem(icon: Icons.payments_outlined, title: 'Pay Payout', path: '/admin/accounts/pay-payout'),
        PremiumDrawerItem(icon: Icons.account_balance_outlined, title: 'Trial Balance', path: '/admin/accounts/trial-balance'),
        PremiumDrawerItem(icon: Icons.payment_outlined, title: 'Advance Payment', path: '/admin/accounts/advance-payment'),
        PremiumDrawerItem(icon: Icons.format_list_bulleted_outlined, title: 'Advance Payment List', path: '/admin/accounts/advance-payment-list'),
        PremiumDrawerItem(icon: Icons.book_outlined, title: 'Day Book', path: '/admin/accounts/day-book'),
        PremiumDrawerItem(icon: Icons.receipt_long_outlined, title: 'Expense Entry', path: '/admin/accounts/expense-entry'),
        PremiumDrawerItem(icon: Icons.add_card_outlined, title: 'Credit Other Income', path: '/admin/accounts/credit-other-income'),
        PremiumDrawerItem(icon: Icons.balance_outlined, title: 'Balance Sheet', path: '/admin/accounts/balance-sheet'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.bar_chart_rounded,
      title: 'Reports',
      items: [
        PremiumDrawerItem(icon: Icons.summarize_outlined, title: 'Payout Report', path: '/admin/reports/payout'),
        PremiumDrawerItem(icon: Icons.handshake_outlined, title: 'Direct Payout Report', path: '/admin/reports/direct-payout'),
        PremiumDrawerItem(icon: Icons.card_membership_outlined, title: 'Club Income', path: '/admin/reports/club-income'),
        PremiumDrawerItem(icon: Icons.collections_bookmark_outlined, title: 'Collection Report', path: '/admin/reports/collection'),
        PremiumDrawerItem(icon: Icons.event_repeat_outlined, title: 'Due Installment Report', path: '/admin/reports/due-installment'),
        PremiumDrawerItem(icon: Icons.history_toggle_off_outlined, title: 'Cheque Bounce Report', path: '/admin/reports/cheque-bounce'),
        PremiumDrawerItem(icon: Icons.account_balance_outlined, title: 'Bank Transactions', path: '/admin/reports/bank-transactions'),
        PremiumDrawerItem(icon: Icons.groups_outlined, title: 'Self & Team Business Report', path: '/admin/reports/self-team-business'),
        PremiumDrawerItem(icon: Icons.pie_chart_outline, title: 'Plot Count Report', path: '/admin/reports/plot-count'),
        PremiumDrawerItem(icon: Icons.calendar_month_outlined, title: 'Monthly Payout Report', path: '/admin/reports/monthly-payout'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.menu_book_outlined,
      title: 'Ledger',
      items: [
        PremiumDrawerItem(icon: Icons.badge_outlined, title: 'Associate Ledger', path: '/admin/ledger/associate'),
        PremiumDrawerItem(icon: Icons.work_outline, title: 'Employee Ledger', path: '/admin/ledger/employee'),
        PremiumDrawerItem(icon: Icons.people_outline, title: 'Customer Ledger', path: '/admin/ledger/customer'),
      ],
    ),
    PremiumDrawerGroup(
      icon: Icons.settings_outlined,
      title: 'Settings',
      items: [
        PremiumDrawerItem(icon: Icons.manage_accounts_outlined, title: 'Account Settings', path: '/settings'),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return const PremiumAppDrawer(
      roleLabel: 'ADMINISTRATOR',
      dashboardPath: '/admin',
      footerLabel: 'Ādi Shakti Admin • v1.0.0',
      fallbackName: 'Admin',
      groups: _groups,
      loadIdentity: _loadAdminIdentity,
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM PROFILE SHEET (opens when top-bar avatar / name is tapped)
//  Shared by Admin, Associate and Customer dashboards.
// ════════════════════════════════════════════════════════════════════

class PremiumProfileAction {
  final IconData icon;
  final String title;
  final String subtitle;
  final String path;
  const PremiumProfileAction(this.icon, this.title, this.subtitle, this.path);
}

Future<void> showPremiumProfileSheet(
  BuildContext context, {
  required String roleLabel,
  required List<PremiumProfileAction> actions,
  String fallbackName = '',
  String fallbackId = '',
  String extraInfo = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _PremiumProfileSheet(
      parentContext: context,
      roleLabel: roleLabel,
      actions: actions,
      fallbackName: fallbackName,
      fallbackId: fallbackId,
      extraInfo: extraInfo,
    ),
  );
}

class _PremiumProfileSheet extends StatefulWidget {
  const _PremiumProfileSheet({
    required this.parentContext,
    required this.roleLabel,
    required this.actions,
    required this.fallbackName,
    required this.fallbackId,
    required this.extraInfo,
  });

  final BuildContext parentContext;
  final String roleLabel;
  final List<PremiumProfileAction> actions;
  final String fallbackName;
  final String fallbackId;
  final String extraInfo;

  @override
  State<_PremiumProfileSheet> createState() => _PremiumProfileSheetState();
}

class _PremiumProfileSheetState extends State<_PremiumProfileSheet> {
  static const _maroon = Color(0xFF6B0F1A);
  static const _deep = Color(0xFF380808);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFFFE08A);
  static const _ink = Color(0xFF1E293B);
  static const _slate = Color(0xFF64748B);
  static const _red = Color(0xFFDC2626);

  late final Future<List<String?>> _info = Future.wait([
    SessionStorage.getUserName(),
    SessionStorage.getUserEmail(),
    SessionStorage.getUserCode(),
    SessionStorage.getUserId(),
  ]);

  void _go(String path) {
    HapticFeedback.selectionClick();
    Navigator.pop(context);
    if (widget.parentContext.mounted) widget.parentContext.go(path);
  }

  Future<void> _logout() async {
    final ok = await showPremiumLogoutDialog(context);
    if (!ok || !mounted) return;
    Navigator.pop(context);
    await SessionStorage.clear();
    if (widget.parentContext.mounted) widget.parentContext.go('/');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF7F4F1),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _gold.withValues(alpha: 0.28)),
                  boxShadow: [BoxShadow(color: _maroon.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: Column(children: [
                  for (var i = 0; i < widget.actions.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 66, endIndent: 16, color: Color(0xFFF1EAE4)),
                    _actionRow(widget.actions[i]),
                  ],
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _logout,
                  child: Ink(
                    height: 52,
                    decoration: BoxDecoration(
                      color: _red.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _red.withValues(alpha: 0.35)),
                    ),
                    child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.logout_rounded, color: _red, size: 19),
                      SizedBox(width: 8),
                      Text('Logout', style: TextStyle(color: _red, fontSize: 15, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('Adi Shakti Coloniser & Homebuilders',
                  textAlign: TextAlign.center, style: TextStyle(color: _slate, fontSize: 10.5, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return FutureBuilder<List<String?>>(
      future: _info,
      builder: (context, snap) {
        String v(int i) => (snap.data != null && snap.data!.length > i) ? (snap.data![i] ?? '').trim() : '';
        final userId = v(3);
        final name = v(0).isNotEmpty
            ? v(0)
            : widget.fallbackName.trim().isNotEmpty
                ? widget.fallbackName.trim()
                : (userId.isNotEmpty ? userId : 'My Account');
        final email = v(1);
        final id = v(2).isNotEmpty ? v(2) : (widget.fallbackId.isNotEmpty ? widget.fallbackId : userId);
        final showEmail = email.isNotEmpty && email != name;
        final initials = name
            .split(RegExp(r'[\s@._-]+'))
            .where((p) => p.isNotEmpty)
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join();

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [_maroon, _deep], begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: Stack(children: [
            Positioned(
              right: -50,
              top: -60,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _gold.withValues(alpha: 0.16), width: 1.2),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 1.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    _gold.withValues(alpha: 0),
                    _gold.withValues(alpha: 0.8),
                    _gold.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 10, 20),
              child: Column(children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const SweepGradient(colors: [_gold, _goldLight, _gold, Color(0xFF8B6914), _gold]),
                          boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.4), blurRadius: 14)],
                        ),
                        child: Container(
                          width: 62,
                          height: 62,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [Color(0xFFFFF9EE), Color(0xFFF6E7C8)]),
                          ),
                          child: Text(initials.isEmpty ? 'U' : initials,
                              style: const TextStyle(color: _maroon, fontSize: 22, fontWeight: FontWeight.w900)),
                        ),
                      ),
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          width: 15,
                          height: 15,
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E),
                            shape: BoxShape.circle,
                            border: Border.all(color: _deep, width: 2.5),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                        if (showEmail) ...[
                          const SizedBox(height: 2),
                          Text(email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                        ],
                        const SizedBox(height: 9),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          _chip(widget.roleLabel.toUpperCase(), gold: true, icon: Icons.verified_rounded),
                          if (id.isNotEmpty && id != name) _chip('ID: $id'),
                          if (widget.extraInfo.isNotEmpty) _chip(widget.extraInfo),
                        ]),
                        const SizedBox(height: 8),
                        Row(children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Text('Active session',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                      ]),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ]),
              ]),
            ),
          ]),
        );
      },
    );
  }

  Widget _chip(String text, {bool gold = false, IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        gradient: gold ? const LinearGradient(colors: [_goldLight, _gold]) : null,
        color: gold ? null : Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: gold ? null : Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: _deep),
          const SizedBox(width: 4),
        ],
        Text(text,
            style: TextStyle(
              color: gold ? _deep : _goldLight,
              fontSize: gold ? 9.5 : 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: gold ? 0.6 : 0,
            )),
      ]),
    );
  }

  Widget _actionRow(PremiumProfileAction a) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _go(a.path),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [_gold.withValues(alpha: 0.22), _gold.withValues(alpha: 0.08)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(a.icon, color: _maroon, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.title, style: const TextStyle(color: _ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(a.subtitle, style: const TextStyle(color: _slate, fontSize: 11.5)),
              ]),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _maroon.withValues(alpha: 0.06),
              ),
              child: const Icon(Icons.chevron_right_rounded, color: _maroon, size: 20),
            ),
          ]),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  PREMIUM ADMIN BOTTOM NAV BAR (same look & feel as Associate/Customer)
//  Used by every Admin screen: AdminBottomNavBar(currentIndex: _currentNavIndex)
// ════════════════════════════════════════════════════════════════════
class AdminBottomNavBar extends StatelessWidget {
  const AdminBottomNavBar({super.key, required this.currentIndex});

  final int currentIndex;

  static int? _slideFrom;
  static const _routes = ['/admin', '/admin/plots', '/admin/associate/level-associate-list', '/admin/customers'];
  static const _labels = ['Dashboard', 'Properties', 'Associates', 'Clients'];
  static const _icons = [Icons.dashboard_outlined, Icons.home_work_outlined, Icons.groups_outlined, Icons.people_outline_rounded];
  static const _activeIcons = [Icons.dashboard_rounded, Icons.home_work_rounded, Icons.groups_rounded, Icons.people_rounded];

  static const _deepMaroon = Color(0xFF380808);
  static const _maroon = Color(0xFF6B0F1A);
  static const _gold = Color(0xFFD4AF37);
  static const _goldLight = Color(0xFFFFE08A);

  void _onTap(BuildContext context, int i) {
    HapticFeedback.selectionClick();
    String? here;
    try {
      here = GoRouterState.of(context).uri.path;
    } catch (_) {}
    if (here == _routes[i]) return; // already on this tab
    _slideFrom = currentIndex.clamp(0, _routes.length - 1);
    context.go(_routes[i]);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final sel = currentIndex.clamp(0, _routes.length - 1);
    final from = (_slideFrom ?? sel).toDouble();
    _slideFrom = null;

    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.only(bottom: bottomPadding > 0 ? bottomPadding * 0.4 : 6),
      child: Container(
        height: 72,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            colors: [Color(0xFF4A0E12), _deepMaroon, Color(0xFF240404)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: _gold.withValues(alpha: 0.28), width: 1),
          boxShadow: [
            BoxShadow(color: _deepMaroon.withValues(alpha: 0.45), blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth / _routes.length;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 1.2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        _gold.withValues(alpha: 0),
                        _gold.withValues(alpha: 0.7),
                        _gold.withValues(alpha: 0),
                      ]),
                    ),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: from, end: sel.toDouble()),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  builder: (context, v, _) => Stack(children: [
                    Positioned(
                      left: w * v + 6,
                      top: 7,
                      bottom: 7,
                      width: w - 12,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF8B1A24), _maroon],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          border: Border.all(color: _gold.withValues(alpha: 0.45)),
                          boxShadow: [
                            BoxShadow(color: _maroon.withValues(alpha: 0.6), blurRadius: 12, offset: const Offset(0, 3)),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: w * v + w / 2 - 9,
                      top: 3,
                      child: Container(
                        width: 18,
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_gold, _goldLight]),
                          borderRadius: BorderRadius.circular(3),
                          boxShadow: [BoxShadow(color: _gold.withValues(alpha: 0.8), blurRadius: 6)],
                        ),
                      ),
                    ),
                  ]),
                ),
                Row(
                  children: List.generate(_routes.length, (i) {
                    final active = i == sel;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        splashColor: _gold.withValues(alpha: 0.15),
                        highlightColor: Colors.transparent,
                        onTap: () => _onTap(context, i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: active ? 1.12 : 1,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutBack,
                              child: active
                                  ? ShaderMask(
                                      shaderCallback: (r) => const LinearGradient(
                                        colors: [_goldLight, _gold],
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                      ).createShader(r),
                                      child: Icon(_activeIcons[i], color: Colors.white, size: 23),
                                    )
                                  : Icon(_icons[i], color: Colors.white.withValues(alpha: 0.6), size: 22),
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _labels[i],
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                                  color: active ? _goldLight : Colors.white.withValues(alpha: 0.6),
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class AdminPremiumAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AdminPremiumAppBar({
    super.key,
    required this.title,
    this.icon = Icons.dashboard_rounded,
    this.portalLabel = 'ADMIN',
  });

  final String title;
  final IconData icon;
  final String portalLabel;

  static const _pMaroon = Color(0xFF6B0F1A);
  static const _pDeep = Color(0xFF380808);
  static const _pGold = Color(0xFFD4AF37);
  static const _pGoldDark = Color(0xFFB8860B);
  static const _pGoldLight = Color(0xFFFFE08A);
  static const _pCream = Color(0xFFFBF5F2);

  @override
  Size get preferredSize => const Size.fromHeight(72);

  void _openProfile(BuildContext context) {
    showPremiumProfileSheet(
      context,
      roleLabel: 'Administrator',
      fallbackName: 'Admin',
      actions: const [
        PremiumProfileAction(Icons.manage_accounts_outlined, 'Account Settings', 'Edit profile photo & change password', '/settings'),
        PremiumProfileAction(Icons.notifications_none_rounded, 'Notifications', 'Bookings, payouts & team updates', '/notifications'),
      ],
    );
  }

  Widget _square({required Widget child, required VoidCallback onTap}) => Material(
        color: _pCream,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _pGold.withValues(alpha: 0.25)),
            ),
            child: child,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: _pMaroon.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 72,
          child: Stack(children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Builder(
                    builder: (ctx) => _square(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Scaffold.of(ctx).openDrawer();
                      },
                      child: const Icon(Icons.menu_rounded, color: _pMaroon, size: 24),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Image.asset(
                    AppAssets.logo,
                    height: 42,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, color: _pMaroon, size: 30),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(icon, size: 14, color: _pGoldDark),
                        const SizedBox(width: 5),
                        ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (r) => const LinearGradient(colors: [_pGoldDark, _pGold]).createShader(r),
                          child: Text(title,
                              maxLines: 1,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 0.1)),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [_pMaroon, _pDeep]),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _pGold.withValues(alpha: 0.6), width: 0.8),
                          ),
                          child: Text(portalLabel,
                              style: const TextStyle(
                                  fontSize: 9, fontWeight: FontWeight.w900, color: _pGoldLight, letterSpacing: 0.7)),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<int>(
                    valueListenable: NotificationStore.unreadCount,
                    builder: (context, count, _) => Stack(clipBehavior: Clip.none, children: [
                      _square(
                        onTap: () => context.go('/notifications'),
                        child: const Icon(Icons.notifications_rounded, color: _pMaroon, size: 23),
                      ),
                      if (count > 0)
                        Positioned(
                          right: -5,
                          top: -5,
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Text(count > 9 ? '9+' : '$count',
                                style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900)),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _openProfile(context);
                    },
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        padding: const EdgeInsets.all(2.2),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(colors: [_pGold, _pMaroon, _pGold, _pGoldLight, _pGold]),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: CircleAvatar(
                            radius: 17,
                            backgroundColor: _pDeep,
                            child: FutureBuilder<String?>(
                              future: SessionStorage.getUserId(),
                              builder: (context, snap) {
                                final id = (snap.data ?? '').trim();
                                final t = id.isNotEmpty ? id.substring(0, id.length >= 2 ? 2 : 1).toUpperCase() : 'AD';
                                return Text(t,
                                    style: const TextStyle(color: _pGoldLight, fontWeight: FontWeight.w900, fontSize: 12));
                              },
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 1,
                        bottom: 1,
                        child: Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 1.2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    _pGold.withValues(alpha: 0),
                    _pGold.withValues(alpha: 0.55),
                    _pGold.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

const _lgRed = Color(0xFFDC2626);
const _lgInk = Color(0xFF1E293B);
const _lgSlate = Color(0xFF64748B);

Future<bool> showPremiumLogoutDialog(BuildContext context) async {
  HapticFeedback.mediumImpact();
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(shape: BoxShape.circle, color: _lgRed.withValues(alpha: 0.10)),
          child: const Icon(Icons.logout_rounded, color: _lgRed, size: 28),
        ),
        const SizedBox(height: 14),
        const Text('Logout?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _lgInk)),
        const SizedBox(height: 6),
        const Text('Are you sure you want to logout from your account?',
            textAlign: TextAlign.center, style: TextStyle(color: _lgSlate, fontSize: 13, height: 1.4)),
      ]),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      actions: [
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(d, false),
              style: OutlinedButton.styleFrom(
                foregroundColor: _lgInk,
                minimumSize: const Size.fromHeight(46),
                side: const BorderSide(color: Color(0xFFE5DED8)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop(d, true),
              style: FilledButton.styleFrom(
                backgroundColor: _lgRed,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      ],
    ),
  );
  return ok == true;
}
