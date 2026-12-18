import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../models/booking_model.dart';
import 'plot_status_badge.dart';

class BookingDataTable extends StatefulWidget {
  const BookingDataTable({
    super.key,
    required this.bookings,
    this.rowsPerPage = 4,
  });

  final List<BookingModel> bookings;
  final int rowsPerPage;

  @override
  State<BookingDataTable> createState() => _BookingDataTableState();
}

class _BookingDataTableState extends State<BookingDataTable> {
  int _currentPage = 0;

  void _showBookingDetails(BuildContext context, BookingModel b) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.cream,
                        child: Icon(Icons.bookmark_outline, color: AppColors.maroon),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.bookingNo, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.maroon)),
                          Text('Date: ${b.bookingDate}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                        ],
                      ),
                    ],
                  ),
                  PlotStatusBadge(status: b.status),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),

              _detailRow('Customer Name', b.customerName),
              _detailRow('Customer ID', b.customerId),
              _detailRow('Mobile Number', b.customerMobile),
              _detailRow('Site Name', b.siteName),
              _detailRow('Plot Details', '${b.plotNo} (${b.sector}, ${b.block})'),
              _detailRow('Area (Sq.Ft.)', b.plotAreaSqFt),
              _detailRow('Total Plot Cost', b.totalAmount, isBold: true),
              _detailRow('Paid Amount', b.paidAmount, isBold: true, color: const Color(0xFF2F7D52)),
              _detailRow('Commission Earned', b.commissionEarned, isBold: true, color: AppColors.maroon),
              _detailRow('Booked By', b.associateName),

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.maroon,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.pop(modalContext),
                  child: const Text('Close Details'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              fontSize: 13.5,
              color: color ?? AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(36),
        child: Column(
          children: [
            Icon(Icons.bookmark_remove_outlined, size: 54, color: AppColors.maroon.withValues(alpha: 0.4)),
            const SizedBox(height: 12),
            const Text(
              'No Booking Records Found',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.maroon),
            ),
            const SizedBox(height: 6),
            const Text(
              'No bookings match the search filters. Try adjusting your search criteria.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bookings.isEmpty) {
      return _buildEmptyState();
    }

    final totalPages = (widget.bookings.length / widget.rowsPerPage).ceil();
    final startIdx = _currentPage * widget.rowsPerPage;
    final endIdx = (startIdx + widget.rowsPerPage < widget.bookings.length)
        ? startIdx + widget.rowsPerPage
        : widget.bookings.length;

    final pagedBookings = widget.bookings.sublist(startIdx, endIdx);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: [BoxShadow(color: AppColors.maroon.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 560;
          return Column(
            children: [
              // Table Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: const BoxDecoration(gradient: AppColors.heroGradient),
                child: wide
                    ? const Row(
                        children: [
                          Expanded(flex: 3, child: Text('Booking & Plot', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w900, fontSize: 12))),
                          Expanded(flex: 3, child: Text('Customer Info', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                          Expanded(flex: 2, child: Text('Amount / Paid', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                          SizedBox(width: 80, child: Text('Status', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                        ],
                      )
                    : const Row(
                        children: [
                          Expanded(child: Text('Booking & Plot', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w900, fontSize: 12))),
                          Text('Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                        ],
                      ),
              ),

              // Rows
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: pagedBookings.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.line),
                itemBuilder: (context, index) {
                  final b = pagedBookings[index];
                  return Material(
                    color: index.isOdd ? AppColors.goldSoft.withValues(alpha: 0.45) : Colors.white,
                    child: InkWell(
                      onTap: () => _showBookingDetails(context, b),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                        child: wide ? _wideRow(b) : _compactRow(b),
                      ),
                    ),
                  );
                },
              ),

              // Pagination Bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
                decoration: const BoxDecoration(
                  color: AppColors.page,
                  border: Border(top: BorderSide(color: AppColors.line)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Showing ${startIdx + 1}-$endIdx of ${widget.bookings.length} bookings',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w700),
                      ),
                    ),
                    _pageButton(Icons.chevron_left_rounded, _currentPage > 0 ? () => setState(() => _currentPage--) : null),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'Page ${_currentPage + 1} / $totalPages',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: AppColors.maroon),
                      ),
                    ),
                    _pageButton(Icons.chevron_right_rounded, _currentPage < totalPages - 1 ? () => setState(() => _currentPage++) : null),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _pageButton(IconData icon, VoidCallback? onTap) {
    final enabled = onTap != null;
    return Material(
      color: enabled ? AppColors.maroon : AppColors.line,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: 20, color: enabled ? AppColors.goldLight : AppColors.muted),
        ),
      ),
    );
  }

  Widget _bookingChip(BookingModel b) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.goldSoft,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
      ),
      child: Text(
        b.bookingNo,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: AppColors.maroon),
      ),
    );
  }

  Widget _wideRow(BookingModel b) {
    return Row(
      children: [
        // Booking & Plot Column
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _bookingChip(b),
              const SizedBox(height: 4),
              Text(
                '${b.plotNo} (${b.sector})',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.text),
              ),
              Text(
                b.siteName,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),

        // Customer Info Column
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                b.customerName,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.text),
              ),
              const SizedBox(height: 2),
              Text(
                b.customerId,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              Text(
                b.bookingDate,
                style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
            ],
          ),
        ),

        // Amount & Paid Column
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                b.totalAmount,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.text),
              ),
              const SizedBox(height: 2),
              Text(
                'Paid: ${b.paidAmount}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2F7D52)),
              ),
            ],
          ),
        ),

        // Status Badge Column
        SizedBox(
          width: 80,
          child: Align(
            alignment: Alignment.centerRight,
            child: PlotStatusBadge(status: b.status, compact: true),
          ),
        ),
      ],
    );
  }

  /// Phone layout: same fields stacked so nothing gets squeezed.
  Widget _compactRow(BookingModel b) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _bookingChip(b),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                b.bookingDate,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
            ),
            PlotStatusBadge(status: b.status, compact: true),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.home_work_rounded, size: 18, color: AppColors.goldLight),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${b.plotNo} (${b.sector})',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: AppColors.text),
                  ),
                  Text(
                    b.siteName,
                    style: const TextStyle(fontSize: 11, color: AppColors.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${b.customerName}  •  ${b.customerId}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.text),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  b.totalAmount,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.deepMaroon),
                ),
                const SizedBox(height: 2),
                Text(
                  'Paid: ${b.paidAmount}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2F7D52)),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
