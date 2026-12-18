import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/payout_model.dart';
import '../services/payout_service.dart';
import '../widgets/payout_empty_state.dart';
import '../widgets/payout_filter_section.dart';

class AdvancePaymentListScreen extends StatefulWidget {
  const AdvancePaymentListScreen({super.key});

  @override
  State<AdvancePaymentListScreen> createState() => _AdvancePaymentListScreenState();
}

class _AdvancePaymentListScreenState extends State<AdvancePaymentListScreen> {
  List<AdvancePaymentItem> _allAdvanceList = [];
  List<AdvancePaymentItem> _filteredList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAdvanceList();
  }

  void _loadAdvanceList() async {
    setState(() => _isLoading = true);
    final list = await PayoutService.fetchAdvancePayments();
    if (!mounted) return;
    setState(() {
      _allAdvanceList = list;
      _filteredList = List.from(list);
      _isLoading = false;
    });
  }

  void _handleSearch({
    required String query,
    required DateTime? fromDate,
    required DateTime? toDate,
  }) async {
    setState(() => _isLoading = true);
    final list = await PayoutService.fetchAdvancePayments(fromDate: fromDate, toDate: toDate);
    if (!mounted) return;
    final q = query.trim().toLowerCase();
    setState(() {
      _filteredList = list
          .where((a) =>
              q.isEmpty ||
              a.description.toLowerCase().contains(q) ||
              a.paymentMode.toLowerCase().contains(q) ||
              a.bankDetails.toLowerCase().contains(q))
          .toList();
      _isLoading = false;
    });
  }

  void _handleReset() {
    setState(() {
      _filteredList = List.from(_allAdvanceList);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(color: AppColors.maroon),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card
          Card(
            elevation: 3,
            shadowColor: AppColors.maroon.withValues(alpha: 0.10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.line),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.all(Radius.circular(12))),
                              child: SizedBox(width: 40, height: 40, child: Icon(Icons.price_check_outlined, color: AppColors.goldLight, size: 20)),
                            ),
                            SizedBox(width: 4),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Advance Payment Records List',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.deepMaroon),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Record statement of field and travel advance payments disbursed to your account.',
                          style: TextStyle(color: AppColors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.maroon,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_filteredList.length} Records',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Date Filter Bar
          PayoutFilterSection(
            showPayoutNo: false,
            showExportPrint: false,
            onSearch: _handleSearch,
            onReset: _handleReset,
          ),
          const SizedBox(height: 16),

          // Advance Payment Table / List
          if (_filteredList.isEmpty)
            const PayoutEmptyState(
              title: 'No Advance Payment Records Found',
              subtitle: 'No advance payment disbursements exist for the selected date range.',
              icon: Icons.price_check_outlined,
            )
          else
            Card(
              elevation: 3,
              shadowColor: AppColors.maroon.withValues(alpha: 0.10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.line),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(const Color(0xFF3A0A10)),
                    headingTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    dataTextStyle: const TextStyle(fontSize: 12.5, color: AppColors.text, fontWeight: FontWeight.w600),
                    columnSpacing: 20,
                    columns: const [
                      DataColumn(label: Text('#', style: TextStyle(color: Color(0xFFC9A24A)))),
                      DataColumn(label: Text('Payment Date & Associate')),
                      DataColumn(label: Text('Mode & Bank Info')),
                      DataColumn(label: Text('Description / Expense Purpose')),
                      DataColumn(label: Text('Amount', style: TextStyle(color: Color(0xFFC9A24A)))),
                    ],
                    rows: _filteredList.map((item) {
                      return DataRow(
                        cells: [
                          DataCell(Text('${item.srNo}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.maroon))),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(item.associateName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text('ID: ${item.associateId} • Date: ${item.paymentDate}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(item.paymentMode),
                                Text(item.bankDetails, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                              ],
                            ),
                          ),
                          DataCell(Text(item.description)),
                          DataCell(Text(item.amount, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.maroon))),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 100), // Bottom padding for floating bottom nav bar
        ],
      ),
    );
  }
}
