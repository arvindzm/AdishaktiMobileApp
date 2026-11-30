import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../admin_reports_models/reports_model.dart';
import '../../admin_reports_services/reports_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/theme/app_theme.dart';
import '../../features/admin/common/widgets/admin_drawer.dart';

class ClubIncomeScreen extends StatefulWidget {
  const ClubIncomeScreen({super.key});

  @override
  State<ClubIncomeScreen> createState() => _ClubIncomeScreenState();
}

class _ClubIncomeScreenState extends State<ClubIncomeScreen> {
  bool _isLoading = false;
  List<ClubIncomeItem> _items = [];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() => _isLoading = true);
    final list = await ReportsService.fetchClubIncome();
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _items = list;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: Builder(builder: (ctx) => IconButton(icon: const Icon(Icons.menu_rounded, color: AppColors.text, size: 28), onPressed: () => Scaffold.of(ctx).openDrawer())),
        title: Row(
          children: [
            Image.asset(AppAssets.logo, height: 40, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.home_work_rounded, color: AppColors.maroon, size: 28)),
            const SizedBox(width: 8),
            const Flexible(
              child: Text('Club Income Statement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.text), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [IconButton(icon: const Icon(Icons.notifications_none_rounded, color: AppColors.text, size: 26), onPressed: () => context.go('/notifications')), const SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Club Income Statement', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.text)),
            const SizedBox(height: 4),
            const Text('Performance targets, club rewards, and associate turnover achievements', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 16),

            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(color: AppColors.maroon, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    child: const Row(children: [Icon(Icons.card_membership_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Performance & Club Rewards', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _isLoading
                        ? const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(const Color(0xFFFFF9EE)),
                              columnSpacing: 18,
                              columns: const [
                                DataColumn(label: Text('Sr No.', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Associate Info', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Club Name', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Target (₹)', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Highest Team Biz', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Best Business', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataColumn(label: Text('Reward Status', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                              ],
                              rows: _items.map((item) => DataRow(cells: [
                                DataCell(Text(item.srNo)),
                                DataCell(Text('${item.associateName} (${item.associateCode})', style: const TextStyle(fontWeight: FontWeight.bold))),
                                DataCell(Text(item.clubName, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                                DataCell(Text('₹ ${item.target.toStringAsFixed(0)}')),
                                DataCell(Text('₹ ${item.highestTeamBiz.toStringAsFixed(0)}')),
                                DataCell(Text('₹ ${item.bestBusiness.toStringAsFixed(0)}')),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(color: item.rewardStatus == 'Achieved' ? const Color(0xFFDCFCE7) : const Color(0xFFFFF3DC), borderRadius: BorderRadius.circular(8)),
                                    child: Text(item.rewardStatus, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: item.rewardStatus == 'Achieved' ? const Color(0xFF15803D) : Colors.orange.shade800)),
                                  ),
                                ),
                              ])).toList(),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
