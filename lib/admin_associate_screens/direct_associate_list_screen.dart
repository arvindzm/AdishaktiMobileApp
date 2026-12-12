import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../admin_associate_models/associate_model.dart';
import '../admin_associate_services/associate_service.dart';
import '../core/constants/app_assets.dart';
import '../core/theme/app_theme.dart';
import '../features/admin/common/widgets/admin_drawer.dart';

class DirectAssociateListScreen extends StatefulWidget {
  const DirectAssociateListScreen({super.key, this.hidePassword = false});

  /// true = password is not shown anywhere on this page (used by Admin > Team > Direct)
  final bool hidePassword;

  @override
  State<DirectAssociateListScreen> createState() => _DirectAssociateListScreenState();
}

class _DirectAssociateListScreenState extends State<DirectAssociateListScreen> {
  final int _currentNavIndex = 2; // Associates tab is active (index 2)

  // Filter Controllers
  final _loginIdCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _sponsorIdCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _fromDateCtrl = TextEditingController();
  final _toDateCtrl = TextEditingController();

  // Instant Table Search Controller
  final _tableSearchCtrl = TextEditingController();

  DateTime? _fromDate;
  DateTime? _toDate;

  String? _selectedDesignationFilter = 'All Designations';
  List<String> _designationOptions = ['All Designations'];

  bool _isLoading = false;
  List<AssociateRecord> _associates = [];

  // Table Pagination State
  int _currentPage = 1;
  final int _rowsPerPage = 10;

  @override
  void initState() {
    super.initState();
    _loadDesignationOptions();
    _loadAssociates();
  }

  @override
  void dispose() {
    _loginIdCtrl.dispose();
    _mobileCtrl.dispose();
    _sponsorIdCtrl.dispose();
    _cityCtrl.dispose();
    _fromDateCtrl.dispose();
    _toDateCtrl.dispose();
    _tableSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDesignationOptions() async {
    try {
      final list = await AssociateService.fetchDesignations();
      if (!mounted) return;
      setState(() {
        _designationOptions = ['All Designations', ...list];
      });
    } catch (_) {}
  }

  Future<void> _loadAssociates({bool forceRefresh = false}) async {
    if (_fromDate != null && _toDate != null && _fromDate!.isAfter(_toDate!)) {
      _showSnackBar('To Date cannot be earlier than From Date.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final list = await AssociateService.fetchDirectAssociates(
        loginId: _loginIdCtrl.text.trim(),
        mobile: _mobileCtrl.text.trim(),
        sponsorId: _sponsorIdCtrl.text.trim(),
        fromDate: _fromDate,
        toDate: _toDate,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _associates = list;
        _currentPage = 1;
      });
    } catch (e) {
      if (!mounted) return;
      final errorMsg = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _isLoading = false;
        _associates = [];
        _currentPage = 1;
      });
      _showSnackBar(errorMsg, isError: true);
    }
  }

  Future<void> _refreshAssociates() => _loadAssociates(forceRefresh: true);

  Future<void> _pickDate(bool isFromDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: (isFromDate ? _fromDate : _toDate) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.maroon,
              onPrimary: Colors.white,
              onSurface: AppColors.text,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        final formatted = "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
        if (isFromDate) {
          _fromDate = picked;
          _fromDateCtrl.text = formatted;
        } else {
          _toDate = picked;
          _toDateCtrl.text = formatted;
        }
      });
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFB4232C) : AppColors.maroon,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _copyTableToClipboard(List<AssociateRecord> items) {
    if (items.isEmpty) {
      _showSnackBar('No data available to copy.', isError: true);
      return;
    }
    final buffer = StringBuffer();
    buffer.writeln("LOGINID\tNAME\tMOBILE\tCITY\tDESIGNATION\tSPONSOR DETAILS\tJOINED DATE\tNETWORK BUSINESS\tSTATUS");
    for (final a in items) {
      buffer.writeln("${a.loginId}\t${a.fullName}\t${a.mobile}\t${a.city}\t${a.designation}\t${a.sponsorName} (${a.sponsorId})\t${a.joiningDate}\t${a.networkBusiness}\t${a.status}");
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    _showSnackBar('Table data copied to clipboard!');
  }

  void _exportCSV(List<AssociateRecord> items) {
    if (items.isEmpty) {
      _showSnackBar('No data available to export.', isError: true);
      return;
    }
    final buffer = StringBuffer();
    buffer.writeln("LOGINID,NAME,MOBILE,CITY,DESIGNATION,SPONSOR_NAME,SPONSOR_ID,JOINED_DATE,NETWORK_BUSINESS,STATUS");
    for (final a in items) {
      buffer.writeln('"${a.loginId}","${a.fullName}","${a.mobile}","${a.city}","${a.designation}","${a.sponsorName}","${a.sponsorId}","${a.joiningDate}","${a.networkBusiness}","${a.status}"');
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    _showSnackBar('CSV export copied to clipboard!');
  }

  void _exportExcel(List<AssociateRecord> items) {
    if (items.isEmpty) {
      _showSnackBar('No data available to export.', isError: true);
      return;
    }
    final buffer = StringBuffer();
    buffer.writeln("LOGINID\tNAME\tMOBILE\tCITY\tDESIGNATION\tSPONSOR NAME\tSPONSOR ID\tJOINED DATE\tNETWORK BUSINESS\tSTATUS");
    for (final a in items) {
      buffer.writeln("${a.loginId}\t${a.fullName}\t${a.mobile}\t${a.city}\t${a.designation}\t${a.sponsorName}\t${a.sponsorId}\t${a.joiningDate}\t${a.networkBusiness}\t${a.status}");
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    _showSnackBar('Excel TSV format copied to clipboard!');
  }

  void _showPrintDialog(List<AssociateRecord> items) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.print_outlined, color: AppColors.maroon),
              SizedBox(width: 8),
              Text('Print Report - Direct Associates', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: 650,
            height: 400,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Adi Shakti Business App - Direct Associates Directory', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.maroon)),
                  Text('Generated on: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                  const SizedBox(height: 12),
                  Table(
                    border: TableBorder.all(color: Colors.grey.shade300),
                    children: [
                      const TableRow(
                        decoration: BoxDecoration(color: Color(0xFFF1E4C4)),
                        children: [
                          Padding(padding: EdgeInsets.all(6), child: Text('LoginID', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                          Padding(padding: EdgeInsets.all(6), child: Text('Name & City', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                          Padding(padding: EdgeInsets.all(6), child: Text('Designation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                          Padding(padding: EdgeInsets.all(6), child: Text('Sponsor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                          Padding(padding: EdgeInsets.all(6), child: Text('Joined', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                          Padding(padding: EdgeInsets.all(6), child: Text('Business', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                        ],
                      ),
                      ...items.map((item) => TableRow(
                        children: [
                          Padding(padding: const EdgeInsets.all(6), child: Text(item.loginId, style: const TextStyle(fontSize: 10.5))),
                          Padding(padding: const EdgeInsets.all(6), child: Text('${item.fullName}\n(${item.city})', style: const TextStyle(fontSize: 10.5))),
                          Padding(padding: const EdgeInsets.all(6), child: Text(item.designation, style: const TextStyle(fontSize: 10.5))),
                          Padding(padding: const EdgeInsets.all(6), child: Text('${item.sponsorName.isNotEmpty ? item.sponsorName : "Adi Shakti"} (${item.sponsorId.isNotEmpty ? item.sponsorId : "ROOT"})', style: const TextStyle(fontSize: 10.5))),
                          Padding(padding: const EdgeInsets.all(6), child: Text(item.joiningDate, style: const TextStyle(fontSize: 10.5))),
                          Padding(padding: const EdgeInsets.all(6), child: Text(item.networkBusiness, style: const TextStyle(fontSize: 10.5))),
                        ],
                      )),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.maroon, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(ctx);
                _showSnackBar('Print command sent successfully.');
              },
              icon: const Icon(Icons.print, size: 16),
              label: const Text('Print'),
            ),
          ],
        );
      },
    );
  }

  void _showAssociateDetailsModal(AssociateRecord item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                          Text('Login ID: ${item.loginId} • ${item.designation}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(modalContext)),
                  ],
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Icon(Icons.location_city_outlined, color: AppColors.maroon),
                  title: Text('City: ${item.city}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Full Address: ${item.address}'),
                ),
                ListTile(
                  leading: const Icon(Icons.phone_outlined, color: AppColors.maroon),
                  title: Text('+91 ${item.mobile}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Joined Date: ${item.joiningDate}'),
                ),
                ListTile(
                  leading: const Icon(Icons.badge_outlined, color: AppColors.maroon),
                  title: Text('Sponsor: ${item.sponsorName.isNotEmpty ? item.sponsorName : "Adi Shakti"} (${item.sponsorId.isNotEmpty ? item.sponsorId : "ROOT"})'),
                  subtitle: Text('Network Business: ${item.networkBusiness}'),
                ),
                if (!widget.hidePassword)
                  ListTile(
                    leading: const Icon(Icons.vpn_key_outlined, color: AppColors.maroon),
                    title: Text(
                      item.temporaryPassword.isNotEmpty ? item.temporaryPassword : 'Hidden by Backend Security',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: item.temporaryPassword.isNotEmpty ? const Color(0xFFB7832F) : AppColors.text,
                      ),
                    ),
                    subtitle: Text(
                      item.temporaryPassword.isNotEmpty
                          ? 'Temporary Password returned by registration API'
                          : 'Salted bcrypt password hashes are protected by backend security rules.',
                    ),
                    trailing: item.temporaryPassword.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.copy_rounded, color: AppColors.maroon),
                            tooltip: 'Copy Password',
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: item.temporaryPassword));
                              _showSnackBar('Password copied to clipboard!');
                            },
                          )
                        : null,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ═══════════════════════ PREMIUM UI PIECES ═══════════════════════
  bool _filtersOpen = false;

  int get _activeFilterCount {
    var n = 0;
    if (_loginIdCtrl.text.trim().isNotEmpty) n++;
    if (_cityCtrl.text.trim().isNotEmpty) n++;
    if (_selectedDesignationFilter != null && _selectedDesignationFilter != 'All Designations') n++;
    if (_fromDate != null) n++;
    if (_toDate != null) n++;
    return n;
  }

  void _resetAssociateFilters() {
    setState(() {
      _loginIdCtrl.clear();
      _cityCtrl.clear();
      _fromDate = null;
      _toDate = null;
      _fromDateCtrl.clear();
      _toDateCtrl.clear();
      _selectedDesignationFilter = 'All Designations';
      _tableSearchCtrl.clear();
      _currentPage = 1;
    });
    _loadAssociates();
  }

  Widget _laHero({required int total, required int active, required int inactive}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_laMaroon, _laDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _laMaroon.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          right: -60,
          top: -70,
          child: Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _laGold.withValues(alpha: 0.16), width: 1.2)),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [_laGoldLight, _laGold]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.groups_rounded, color: _laDeep, size: 20),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Direct Associates',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                SizedBox(height: 2),
                Text('Frontline team records from server',
                    style: TextStyle(color: Color(0xCCFFFFFF), fontSize: 11.5, fontWeight: FontWeight.w500)),
              ]),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _isLoading ? null : _refreshAssociates,
                child: Ink(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.12),
                    border: Border.all(color: _laGold.withValues(alpha: 0.5)),
                  ),
                  child: _isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(10),
                          child: CircularProgressIndicator(strokeWidth: 2, color: _laGoldLight),
                        )
                      : const Icon(Icons.refresh_rounded, color: _laGoldLight, size: 20),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _laStat('$total', 'Total', Icons.people_alt_rounded)),
            const SizedBox(width: 8),
            Expanded(child: _laStat('$active', 'Active', Icons.verified_rounded)),
            const SizedBox(width: 8),
            Expanded(child: _laStat('$inactive', 'Inactive', Icons.pause_circle_outline_rounded)),
          ]),
        ]),
      ]),
    );
  }

  Widget _laStat(String value, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(children: [
        Icon(icon, size: 16, color: _laGoldLight),
        const SizedBox(width: 6),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
            ),
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10.5, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  Widget _laSearchBar() {
    return TextField(
      controller: _tableSearchCtrl,
      onChanged: (_) => setState(() => _currentPage = 1),
      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: _laInk),
      decoration: InputDecoration(
        hintText: 'Search name, ID, city, mobile...',
        hintStyle: const TextStyle(color: _laSlate, fontWeight: FontWeight.w500, fontSize: 13.5),
        prefixIcon: const Icon(Icons.search_rounded, color: _laMaroon),
        suffixIcon: _tableSearchCtrl.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18, color: _laSlate),
                onPressed: () => setState(() {
                  _tableSearchCtrl.clear();
                  _currentPage = 1;
                }),
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: _laGold.withValues(alpha: 0.35)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _laMaroon, width: 1.5),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  InputDecoration _laField(String hint, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _laSlate, fontSize: 13),
      prefixIcon: Icon(icon, color: _laMaroon, size: 19),
      suffixIcon: suffix,
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFFAF6F0),
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: _laGold.withValues(alpha: 0.28)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _laMaroon, width: 1.4),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  Widget _laDateField(bool isFrom) {
    final ctrl = isFrom ? _fromDateCtrl : _toDateCtrl;
    final has = isFrom ? _fromDate != null : _toDate != null;
    return TextField(
      controller: ctrl,
      readOnly: true,
      onTap: () => _pickDate(isFrom),
      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
      decoration: _laField(
        isFrom ? 'From Date' : 'To Date',
        isFrom ? Icons.event_rounded : Icons.event_available_rounded,
        suffix: has
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 16, color: _laSlate),
                onPressed: () => setState(() {
                  if (isFrom) {
                    _fromDate = null;
                  } else {
                    _toDate = null;
                  }
                  ctrl.clear();
                }),
              )
            : null,
      ),
    );
  }

  Widget _laFilterCard() {
    final count = _activeFilterCount;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _laGold.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: _laMaroon.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(children: [
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _filtersOpen = !_filtersOpen),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_laMaroon, _laDeep]),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.tune_rounded, color: _laGoldLight, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text('Advanced Filters', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: _laInk)),
              ),
              if (count > 0)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: _laGold.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                  child: Text('$count active',
                      style: const TextStyle(color: _laMaroon, fontSize: 10.5, fontWeight: FontWeight.w900)),
                ),
              AnimatedRotation(
                turns: _filtersOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 220),
                child: const Icon(Icons.keyboard_arrow_down_rounded, color: _laMaroon),
              ),
            ]),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !_filtersOpen
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Column(children: [
                    Container(height: 1, color: const Color(0xFFECE3D8)),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: _loginIdCtrl,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                          decoration: _laField('Associate ID', Icons.badge_outlined),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _cityCtrl,
                          onChanged: (_) => setState(() => _currentPage = 1),
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                          decoration: _laField('City', Icons.location_city_rounded),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDesignationFilter,
                      isExpanded: true,
                      decoration: _laField('Designation', Icons.workspace_premium_outlined),
                      borderRadius: BorderRadius.circular(14),
                      items: _designationOptions
                          .map((d) => DropdownMenuItem(value: d, child: Text(d, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5))))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedDesignationFilter = val;
                            _currentPage = 1;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: _laDateField(true)),
                      const SizedBox(width: 10),
                      Expanded(child: _laDateField(false)),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _resetAssociateFilters,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _laMaroon,
                            minimumSize: const Size.fromHeight(48),
                            side: BorderSide(color: _laMaroon.withValues(alpha: 0.35)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.restart_alt_rounded, size: 18),
                          label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _loadAssociates,
                            child: Ink(
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [_laMaroon, _laDeep]),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [BoxShadow(color: _laMaroon.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
                              ),
                              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Icon(Icons.search_rounded, color: _laGoldLight, size: 19),
                                SizedBox(width: 8),
                                Text('Get Details', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ]),
                ),
        ),
      ]),
    );
  }

  Widget _laSkeleton() {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: const Color(0xFFECE3D8), borderRadius: BorderRadius.circular(8)),
        );
    return Column(
      children: List.generate(
        3,
        (_) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFECE3D8)),
          ),
          child: Row(children: [
            Container(width: 48, height: 48, decoration: const BoxDecoration(color: Color(0xFFECE3D8), shape: BoxShape.circle)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                bar(140, 12),
                const SizedBox(height: 8),
                bar(90, 10),
                const SizedBox(height: 8),
                bar(double.infinity, 10),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _laInfoTile(IconData icon, String label, String value, {Color? valueColor}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _laGold.withValues(alpha: 0.18)),
      ),
      child: Row(children: [
        Icon(icon, size: 15, color: _laMaroon),
        const SizedBox(width: 7),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 9.5, color: _laSlate, fontWeight: FontWeight.w700)),
            const SizedBox(height: 1),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: valueColor ?? _laInk)),
          ]),
        ),
      ]),
    );
  }

  Widget _laAssociateCard(AssociateRecord item) {
    final active = item.status.toLowerCase() == 'active';
    final sc = active ? const Color(0xFF2F7D52) : const Color(0xFFB4232C);
    final name = item.fullName.trim().isEmpty ? 'Associate' : item.fullName.trim();
    final initials = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2).map((p) => p[0].toUpperCase()).join();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _laGold.withValues(alpha: 0.28)),
        boxShadow: [BoxShadow(color: _laMaroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 7))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _showAssociateDetailsModal(item),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(colors: [_laGold, _laGoldLight, _laGold, Color(0xFF9C7A2E), _laGold]),
                  ),
                  child: Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [_laMaroon, _laDeep]),
                    ),
                    child: Text(initials.isEmpty ? 'A' : initials,
                        style: const TextStyle(color: _laGoldLight, fontSize: 16, fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: _laInk)),
                    const SizedBox(height: 4),
                    Row(children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: item.loginId.isEmpty
                            ? null
                            : () {
                                Clipboard.setData(ClipboardData(text: item.loginId));
                                _showSnackBar('Associate ID copied!');
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: _laMaroon.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(8)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(item.loginId.isNotEmpty ? item.loginId : 'N/A',
                                style: const TextStyle(fontSize: 11, color: _laMaroon, fontWeight: FontWeight.w900)),
                            if (item.loginId.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.copy_rounded, size: 11, color: _laMaroon),
                            ],
                          ]),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.location_on_rounded, size: 13, color: _laSlate),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(item.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: _laSlate, fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: sc.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 6, height: 6, decoration: BoxDecoration(color: sc, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text(item.status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: sc)),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _laInfoTile(Icons.workspace_premium_rounded, 'Designation', item.designation)),
                const SizedBox(width: 8),
                Expanded(
                  child: _laInfoTile(Icons.account_tree_outlined, 'Sponsor',
                      '${item.sponsorName.isNotEmpty ? item.sponsorName : "Adi Shakti"} (${item.sponsorId.isNotEmpty ? item.sponsorId : "ROOT"})'),
                ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _laInfoTile(Icons.event_rounded, 'Joined', item.joiningDate.isNotEmpty ? item.joiningDate : '—')),
                const SizedBox(width: 8),
                Expanded(child: _laInfoTile(Icons.currency_rupee_rounded, 'Business', item.networkBusiness, valueColor: _laMaroon)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                if (!widget.hidePassword) ...[
                  const Icon(Icons.key_rounded, size: 14, color: _laSlate),
                  const SizedBox(width: 5),
                  if (item.temporaryPassword.isNotEmpty) ...[
                    Text(item.temporaryPassword,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFFB7832F))),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: item.temporaryPassword));
                        _showSnackBar('Password copied to clipboard!');
                      },
                      child: const Icon(Icons.copy_rounded, size: 14, color: Color(0xFFB7832F)),
                    ),
                  ] else
                    const Text('Password hidden', style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: _laSlate)),
                ],
                const Spacer(),
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_laMaroon, _laDeep]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Details', style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, color: _laGoldLight, size: 16),
                  ]),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _laPager({required int totalEntries, required int totalPages, required int startIndex, required int endIndex}) {
    if (totalPages <= 1) {
      return Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text('Showing $totalEntries associate${totalEntries == 1 ? '' : 's'}',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: _laSlate, fontWeight: FontWeight.w600)),
      );
    }
    Widget btn(IconData icon, VoidCallback? onTap) => Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Ink(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: onTap == null ? const Color(0xFFECE3D8) : Colors.white,
                border: Border.all(color: _laGold.withValues(alpha: 0.35)),
              ),
              child: Icon(icon, color: onTap == null ? _laSlate : _laMaroon, size: 20),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Row(children: [
        btn(Icons.chevron_left_rounded, _currentPage > 1 ? () => setState(() => _currentPage--) : null),
        Expanded(
          child: Column(children: [
            Text('Page $_currentPage of $totalPages',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _laInk)),
            Text('${startIndex + 1}–$endIndex of $totalEntries',
                style: const TextStyle(fontSize: 11, color: _laSlate, fontWeight: FontWeight.w600)),
          ]),
        ),
        btn(Icons.chevron_right_rounded, _currentPage < totalPages ? () => setState(() => _currentPage++) : null),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Search Filter by Associate ID, Name, City, or Mobile
    final query = _tableSearchCtrl.text.trim().toLowerCase();
    final citySearch = _cityCtrl.text.trim().toLowerCase();

    final searchFiltered = _associates.where((a) {
      final matchesQuery = query.isEmpty ||
          a.fullName.toLowerCase().contains(query) ||
          a.loginId.toLowerCase().contains(query) ||
          a.city.toLowerCase().contains(query) ||
          a.mobile.contains(query) ||
          a.sponsorId.toLowerCase().contains(query) ||
          a.sponsorName.toLowerCase().contains(query) ||
          a.designation.toLowerCase().contains(query);

      final matchesCity = citySearch.isEmpty || a.city.toLowerCase().contains(citySearch);

      final matchesDesignation = _selectedDesignationFilter == null ||
          _selectedDesignationFilter == 'All Designations' ||
          a.designation.toLowerCase() == _selectedDesignationFilter!.toLowerCase();

      return matchesQuery && matchesCity && matchesDesignation;
    }).toList();

    // Pagination calculations
    final totalEntries = searchFiltered.length;
    final totalPages = (totalEntries / _rowsPerPage).ceil();
    final startIndex = totalEntries == 0 ? 0 : (_currentPage - 1) * _rowsPerPage;
    final endIndex = (startIndex + _rowsPerPage > totalEntries) ? totalEntries : startIndex + _rowsPerPage;
    final currentPageItems = (startIndex < totalEntries) ? searchFiltered.sublist(startIndex, endIndex) : <AssociateRecord>[];

    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: Builder(
          builder: (builderContext) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28),
            onPressed: () => Scaffold.of(builderContext).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Image.asset(
              AppAssets.logo,
              height: 40,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.home_work_rounded,
                color: AppColors.maroon,
                size: 28,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Direct Associate Directory',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.text, size: 24),
            tooltip: 'Refresh Directory',
            onPressed: _refreshAssociates,
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26),
            onPressed: () => context.go('/notifications'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Premium summary + search + filters
            _laHero(
              total: _associates.length,
              active: _associates.where((a) => a.status.toLowerCase() == 'active').length,
              inactive: _associates.where((a) => a.status.toLowerCase() != 'active').length,
            ),
            const SizedBox(height: 14),
            _laSearchBar(),
            const SizedBox(height: 12),
            _laFilterCard(),
            const SizedBox(height: 16),

            // 2. Data Results Section (Responsive: Mobile Cards vs Desktop Table)
            LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth <= 650;

                if (_isLoading && _associates.isEmpty) {
                  return _laSkeleton();
                }

                if (searchFiltered.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: _laGold.withValues(alpha: 0.3)),
                    ),
                    child: Column(children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [_laGold.withValues(alpha: 0.28), _laGold.withValues(alpha: 0.08)]),
                        ),
                        child: const Icon(Icons.person_search_rounded, size: 30, color: _laMaroon),
                      ),
                      const SizedBox(height: 12),
                      const Text('No direct associates found',
                          style: TextStyle(color: _laInk, fontWeight: FontWeight.w900, fontSize: 15)),
                      const SizedBox(height: 4),
                      const Text('Try another search or reset the filters.',
                          textAlign: TextAlign.center, style: TextStyle(color: _laSlate, fontSize: 12.5)),
                      const SizedBox(height: 14),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        OutlinedButton.icon(
                          onPressed: _resetAssociateFilters,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _laMaroon,
                            side: BorderSide(color: _laMaroon.withValues(alpha: 0.35)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.restart_alt_rounded, size: 18),
                          label: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.icon(
                          onPressed: _refreshAssociates,
                          style: FilledButton.styleFrom(
                            backgroundColor: _laMaroon,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Refresh', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    ]),
                  );
                }

                if (isMobile) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...currentPageItems.map(_laAssociateCard),
                      _laPager(totalEntries: totalEntries, totalPages: totalPages, startIndex: startIndex, endIndex: endIndex),
                    ],
                  );
                }

                // Desktop/Tablet Responsive Table View
                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: Color(0xFFECE3D8)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Export Toolbar + Table Search
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _copyTableToClipboard(searchFiltered),
                                  icon: const Icon(Icons.copy_rounded, size: 16, color: AppColors.maroon),
                                  label: const Text('Copy', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _exportCSV(searchFiltered),
                                  icon: const Icon(Icons.table_chart_outlined, size: 16, color: AppColors.maroon),
                                  label: const Text('CSV', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _exportExcel(searchFiltered),
                                  icon: const Icon(Icons.description_outlined, size: 16, color: AppColors.maroon),
                                  label: const Text('Excel', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _showPrintDialog(searchFiltered),
                                  icon: const Icon(Icons.print_outlined, size: 16, color: AppColors.maroon),
                                  label: const Text('Print', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                                ),
                              ],
                            ),
                            SizedBox(
                              width: 220,
                              child: TextField(
                                controller: _tableSearchCtrl,
                                onChanged: (_) => setState(() => _currentPage = 1),
                                decoration: InputDecoration(
                                  hintText: 'Search ID, Name, City...',
                                  prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.maroon),
                                  suffixIcon: _tableSearchCtrl.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear, size: 16),
                                          onPressed: () => setState(() {
                                            _tableSearchCtrl.clear();
                                            _currentPage = 1;
                                          }),
                                        )
                                      : null,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  filled: true,
                                  fillColor: const Color(0xFFFAF6F0),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFECE3D8))),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(const Color(0xFF6B1717)),
                            headingTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                            dataRowMinHeight: 52,
                            dataRowMaxHeight: 64,
                            columns: [
                              const DataColumn(label: Text('ASSOCIATE NAME, MOBILE & CITY')),
                              const DataColumn(label: Text('LOGIN ID')),
                              if (!widget.hidePassword) const DataColumn(label: Text('PASSWORD')),
                              const DataColumn(label: Text('SPONSOR INFO')),
                              const DataColumn(label: Text('DESIGNATION')),
                              const DataColumn(label: Text('JOINED DATE')),
                              const DataColumn(label: Text('NETWORK BUSINESS')),
                              const DataColumn(label: Text('STATUS')),
                              const DataColumn(label: Text('ACTION')),
                            ],
                            rows: currentPageItems.map((item) {
                              final statusBg = item.status == 'Active' ? const Color(0xFFE6F2EA) : const Color(0xFFFBEFEF);
                              final statusTextColor = item.status == 'Active' ? const Color(0xFF2F7D52) : const Color(0xFFB4232C);

                              return DataRow(
                                cells: [
                                  DataCell(
                                    Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text)),
                                        const SizedBox(height: 2),
                                        Text('+91 ${item.mobile} • ${item.city}', style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      item.loginId,
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon, fontSize: 13),
                                    ),
                                  ),
                                  if (!widget.hidePassword)
                                    DataCell(
                                      item.temporaryPassword.isNotEmpty
                                          ? Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  item.temporaryPassword,
                                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFFB7832F)),
                                                ),
                                                const SizedBox(width: 4),
                                                IconButton(
                                                  icon: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFFB7832F)),
                                                  tooltip: 'Copy Password',
                                                  onPressed: () {
                                                    Clipboard.setData(ClipboardData(text: item.temporaryPassword));
                                                    _showSnackBar('Password copied to clipboard!');
                                                  },
                                                ),
                                              ],
                                            )
                                          : const Tooltip(
                                              message: 'Salted bcrypt password hashes are protected by backend security rules.',
                                              child: Text(
                                                'Hidden (Backend Security)',
                                                style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: AppColors.muted),
                                              ),
                                            ),
                                    ),
                                  DataCell(
                                    Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item.sponsorName.isNotEmpty ? item.sponsorName : 'Adi Shakti', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                                        Text('(${item.sponsorId.isNotEmpty ? item.sponsorId : "ROOT"})', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                                      ],
                                    ),
                                  ),
                                  DataCell(Text(item.designation, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                                  DataCell(Text(item.joiningDate, style: const TextStyle(fontSize: 12))),
                                  DataCell(Text(item.networkBusiness, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(6)),
                                      child: Text(item.status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusTextColor)),
                                    ),
                                  ),
                                  DataCell(
                                    IconButton(
                                      icon: const Icon(Icons.info_outline_rounded, color: AppColors.maroon, size: 20),
                                      tooltip: 'View Details',
                                      onPressed: () => _showAssociateDetailsModal(item),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Pagination Footer
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              totalEntries == 0
                                  ? 'Showing 0 to 0 of 0 entries'
                                  : 'Showing ${startIndex + 1} to $endIndex of $totalEntries entries',
                              style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    minimumSize: const Size(0, 32),
                                  ),
                                  onPressed: _currentPage > 1 ? () => setState(() => _currentPage--) : null,
                                  child: const Text('Previous', style: TextStyle(fontSize: 11.5)),
                                ),
                                const SizedBox(width: 6),
                                for (int p = 1; p <= (totalPages == 0 ? 1 : totalPages); p++)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: InkWell(
                                      onTap: () => setState(() => _currentPage = p),
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: _currentPage == p ? AppColors.maroon : Colors.transparent,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(
                                            color: _currentPage == p ? AppColors.maroon : const Color(0xFFD9CEC6),
                                          ),
                                        ),
                                        child: Text(
                                          '$p',
                                          style: TextStyle(
                                            color: _currentPage == p ? Colors.white : AppColors.text,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 6),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    minimumSize: const Size(0, 32),
                                  ),
                                  onPressed: _currentPage < totalPages ? () => setState(() => _currentPage++) : null,
                                  child: const Text('Next', style: TextStyle(fontSize: 11.5)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}

const _laMaroon = Color(0xFF6B0F1A);
const _laDeep = Color(0xFF3A0A10);
const _laGold = Color(0xFFC9A24A);
const _laGoldLight = Color(0xFFF3E3B5);
const _laInk = Color(0xFF2B1D1F);
const _laSlate = Color(0xFF7D6E6A);
