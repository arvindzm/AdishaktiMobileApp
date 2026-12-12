import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../admin_kisan_models/kisan_model.dart';
import '../../admin_kisan_services/kisan_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class KisanListScreen extends StatefulWidget {
  const KisanListScreen({super.key});

  @override
  State<KisanListScreen> createState() => _KisanListScreenState();
}

class _KisanListScreenState extends State<KisanListScreen> {
  final int _currentNavIndex = 0;

  final _searchFilterCtrl = TextEditingController();
  final _quickFilterCtrl = TextEditingController();

  bool _isLoading = false;
  List<KisanRecord> _kisanList = [];

  int _currentPage = 1;
  final int _pageSize = 5;

  @override
  void initState() {
    super.initState();
    _loadKisanDirectory();
  }

  @override
  void dispose() {
    _searchFilterCtrl.dispose();
    _quickFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadKisanDirectory() async {
    setState(() => _isLoading = true);
    final list = await KisanService.fetchKisanList(
      query: _searchFilterCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _kisanList = list;
      _currentPage = 1;
    });
  }

  void _resetFilters() {
    setState(() {
      _searchFilterCtrl.clear();
      _quickFilterCtrl.clear();
    });
    _loadKisanDirectory();
  }

  void _showKisanDetailsModal(KisanRecord item) {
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
                          Text(item.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                          Text('Code: ${item.kisanCode} • Khasra: ${item.khasraNo}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(modalContext)),
                  ],
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Icon(Icons.aspect_ratio_outlined, color: AppColors.maroon),
                  title: Text('Area: ${item.areaSqFt.toStringAsFixed(0)} Sq.ft. @ ₹ ${item.ratePerSqFt.toStringAsFixed(0)}/Sq.ft.'),
                  subtitle: Text('Address: ${item.address}'),
                ),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.maroon),
                  title: Text('Total: ₹ ${item.totalAmount.toStringAsFixed(0)} | Paid: ₹ ${item.paidAmount.toStringAsFixed(0)}'),
                  subtitle: Text('Balance: ₹ ${item.balanceAmount.toStringAsFixed(0)}'),
                ),
                ListTile(
                  leading: const Icon(Icons.receipt_outlined, color: AppColors.maroon),
                  title: Text('Payment Mode: ${item.paymentMode} (${item.transactionNo})'),
                  subtitle: Text('Narration: ${item.narration}'),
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
                    context.go('/admin/kisan/ledger?code=${item.kisanCode}');
                  },
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('View Kisan Ledger'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _quickFilterCtrl.text.toLowerCase();
    final filtered = _kisanList.where((k) =>
      k.name.toLowerCase().contains(query) ||
      k.kisanCode.toLowerCase().contains(query) ||
      k.khasraNo.toLowerCase().contains(query) ||
      k.address.toLowerCase().contains(query)
    ).toList();

    final totalItems = filtered.length;
    final totalPages = (totalItems / _pageSize).ceil();
    final startIndex = (_currentPage - 1) * _pageSize;
    final endIndex = (startIndex + _pageSize < totalItems) ? startIndex + _pageSize : totalItems;
    final paginatedItems = totalItems > 0 ? filtered.sublist(startIndex, endIndex) : <KisanRecord>[];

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
                'Kisan List',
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
              'Kisan Directory & List',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text),
            ),
            const SizedBox(height: 4),
            const Text(
              'Filter and inspect registered land acquisition records, area, rates, and balances',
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
                          'Filter Kisan Records',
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
                            labelText: 'Search Kisan Name / Code / Khasra No.',
                            hintText: 'e.g. Rameshwar / KSN-1001 / Khasra 142',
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
                                onPressed: _loadKisanDirectory,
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

            // Kisan Directory Table Card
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
                          'Kisan Directory',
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
                            hintText: 'Quick filter results by name or Khasra No...',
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
                                Icon(Icons.agriculture_outlined, size: 48, color: AppColors.muted),
                                SizedBox(height: 8),
                                Text('No Kisan records match your search criteria.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )
                        else ...[
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                              columnSpacing: 16,
                              columns: const [
                                DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Kisan Code', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Name', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Khasra No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Area (Sq.ft.)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Rate (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Total Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Paid Amount', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Balance', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Action', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: List.generate(paginatedItems.length, (idx) {
                                final item = paginatedItems[idx];
                                return DataRow(cells: [
                                  DataCell(Text('${startIndex + idx + 1}')),
                                  DataCell(Text(item.kisanCode, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text(item.khasraNo)),
                                  DataCell(Text(item.areaSqFt.toStringAsFixed(0))),
                                  DataCell(Text('₹ ${item.ratePerSqFt.toStringAsFixed(0)}')),
                                  DataCell(Text('₹ ${item.totalAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold))),
                                  DataCell(Text('₹ ${item.paidAmount.toStringAsFixed(0)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
                                  DataCell(Text('₹ ${item.balanceAmount.toStringAsFixed(0)}', style: const TextStyle(color: AppColors.maroon, fontWeight: FontWeight.bold))),
                                  DataCell(
                                    IconButton(
                                      icon: const Icon(Icons.info_outline_rounded, color: AppColors.maroon, size: 20),
                                      onPressed: () => _showKisanDetailsModal(item),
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

  Widget _buildCustomBottomNavBar(BuildContext context) {
    return AdminBottomNavBar(currentIndex: _currentNavIndex);
  }
}
