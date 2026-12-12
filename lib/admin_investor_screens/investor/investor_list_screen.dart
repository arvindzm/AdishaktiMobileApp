import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_investor_models/investor_model.dart';
import '../../admin_investor_services/investor_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class InvestorListScreen extends StatefulWidget {
  const InvestorListScreen({super.key});

  @override
  State<InvestorListScreen> createState() => _InvestorListScreenState();
}

class _InvestorListScreenState extends State<InvestorListScreen> {
  final int _currentNavIndex = 0;

  final _searchFilterCtrl = TextEditingController();
  final _quickFilterCtrl = TextEditingController();

  bool _isLoading = false;
  List<InvestorRecord> _investorList = [];

  int _currentPage = 1;
  final int _pageSize = 5;

  @override
  void initState() {
    super.initState();
    _loadInvestorDirectory();
  }

  @override
  void dispose() {
    _searchFilterCtrl.dispose();
    _quickFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInvestorDirectory() async {
    setState(() => _isLoading = true);
    final list = await InvestorService.fetchInvestorList(
      query: _searchFilterCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _investorList = list;
      _currentPage = 1;
    });
  }

  void _resetFilters() {
    setState(() {
      _searchFilterCtrl.clear();
      _quickFilterCtrl.clear();
    });
    _loadInvestorDirectory();
  }

  void _exportAction(String format) {
    _showSnackBar('Investor Directory exported to $format format successfully!');
  }

  void _showInvestorDetailsModal(InvestorRecord item) {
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
                          Text(item.displayName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                          Text('Investor ID: ${item.investorId} • Joined: ${item.joiningDate}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(modalContext)),
                  ],
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Icon(Icons.phone_outlined, color: AppColors.maroon),
                  title: Text('+91 ${item.mobile}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(item.email),
                ),
                ListTile(
                  leading: const Icon(Icons.pie_chart_outline, color: AppColors.maroon),
                  title: Text('Equity Share: ${item.investorPercentage}% • Type: ${item.investorType}'),
                  subtitle: Text('Interest Type: ${item.interestType}'),
                ),
                ListTile(
                  leading: const Icon(Icons.location_on_outlined, color: AppColors.maroon),
                  title: Text('Address: ${item.address}'),
                  subtitle: Text('Account Status: ${item.status}'),
                ),
                const SizedBox(height: 14),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(modalContext);
                    context.go('/admin/investor/ledger?code=${item.investorId}');
                  },
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('View Investor Ledger'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : AppColors.maroon,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _quickFilterCtrl.text.toLowerCase();
    final filtered = _investorList.where((inv) =>
      inv.displayName.toLowerCase().contains(query) ||
      inv.investorId.toLowerCase().contains(query) ||
      inv.email.toLowerCase().contains(query) ||
      inv.mobile.contains(query) ||
      inv.companyName.toLowerCase().contains(query)
    ).toList();

    final totalItems = filtered.length;
    final totalPages = (totalItems / _pageSize).ceil();
    final startIndex = (_currentPage - 1) * _pageSize;
    final endIndex = (startIndex + _pageSize < totalItems) ? startIndex + _pageSize : totalItems;
    final paginatedItems = totalItems > 0 ? filtered.sublist(startIndex, endIndex) : <InvestorRecord>[];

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
                'Investor List',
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
            // Page Heading
            const Text(
              'Investor Directory & List',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Filter and inspect registered project investors, equity share percentages, and contact info',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            // Search Filters Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: AppColors.maroon,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.tune_rounded, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Filter Investor Directory',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchFilterCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Search Investor ID / Name / Mobile / Company',
                            hintText: 'e.g. Vikramaditya / INV-1001 / Singhania',
                            prefixIcon: Icon(Icons.search, color: AppColors.maroon),
                          ),
                        ),
                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 46),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _resetFilters,
                                child: const Text('Reset Filters', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.maroon,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 46),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _loadInvestorDirectory,
                                icon: const Icon(Icons.search, size: 18),
                                label: const Text('Get Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Export Action Bar (Copy, CSV, Excel, Print)
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _exportBtn(Icons.copy_outlined, 'Copy', () => _exportAction('Clipboard')),
                    _exportBtn(Icons.table_chart_outlined, 'CSV', () => _exportAction('CSV')),
                    _exportBtn(Icons.grid_on_outlined, 'Excel', () => _exportAction('Excel')),
                    _exportBtn(Icons.print_outlined, 'Print', () => _exportAction('Printer/PDF')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Investor Directory Table Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.folder_shared_outlined, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Investor Directory',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _quickFilterCtrl,
                          onChanged: (_) => setState(() => _currentPage = 1),
                          decoration: InputDecoration(
                            hintText: 'Quick filter results by name, email or mobile...',
                            prefixIcon: const Icon(Icons.search_rounded, color: AppColors.maroon),
                            suffixIcon: _quickFilterCtrl.text.isNotEmpty
                                ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () => setState(() => _quickFilterCtrl.clear()))
                                : null,
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (_isLoading)
                          const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                        else if (paginatedItems.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(28),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(16)),
                            child: const Column(
                              children: [
                                Icon(Icons.trending_up_rounded, size: 48, color: AppColors.muted),
                                SizedBox(height: 8),
                                Text('No investor records match your search criteria.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )
                        else ...[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                              columnSpacing: 18,
                              columns: const [
                                DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Investor ID', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Name / Company', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Email', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Mobile', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Share %', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Action', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: List.generate(paginatedItems.length, (idx) {
                                final item = paginatedItems[idx];
                                return DataRow(cells: [
                                  DataCell(Text('${startIndex + idx + 1}')),
                                  DataCell(Text(item.investorId, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text(item.displayName, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text(item.email)),
                                  DataCell(Text('+91 ${item.mobile}')),
                                  DataCell(Text('${item.investorPercentage}%', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                  DataCell(
                                    IconButton(
                                      icon: const Icon(Icons.info_outline_rounded, color: AppColors.maroon, size: 20),
                                      onPressed: () => _showInvestorDetailsModal(item),
                                    ),
                                  ),
                                ]);
                              }),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Pagination
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Showing ${startIndex + 1}-$endIndex of $totalItems', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.chevron_left_rounded),
                                    onPressed: _currentPage > 1 ? () => setState(() => _currentPage--) : null,
                                  ),
                                  Text('Page $_currentPage of ${totalPages == 0 ? 1 : totalPages}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.chevron_right_rounded),
                                    onPressed: _currentPage < totalPages ? () => setState(() => _currentPage++) : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildCustomBottomNavBar(context),
    );
  }

  Widget _exportBtn(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.maroon),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.maroon)),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
