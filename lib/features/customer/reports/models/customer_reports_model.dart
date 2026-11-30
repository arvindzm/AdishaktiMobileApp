class CustomerBookingDetailRecord {
  final int srNo;
  final String customerName;
  final String customerId;
  final String associateName;
  final String associateId;
  final String plotInfo;
  final String siteName;
  final String sector;
  final String block;
  final String bookingNo;
  final String bookingAmount;
  final String paidAmount;
  final String plan;
  final String totalEmi;
  final String dueAmount;
  final String status;
  final String bookingDate;

  const CustomerBookingDetailRecord({
    required this.srNo,
    required this.customerName,
    required this.customerId,
    required this.associateName,
    required this.associateId,
    required this.plotInfo,
    required this.siteName,
    required this.sector,
    required this.block,
    required this.bookingNo,
    required this.bookingAmount,
    required this.paidAmount,
    required this.plan,
    required this.totalEmi,
    required this.dueAmount,
    required this.status,
    required this.bookingDate,
  });

  static List<CustomerBookingDetailRecord> get sampleBookings => const [
        CustomerBookingDetailRecord(
          srNo: 1,
          customerName: 'Anil Kumar',
          customerId: 'CUST-1001',
          associateName: 'Albert Yoga',
          associateId: 'AS-10201',
          plotInfo: 'Plot #42 (Sector A)',
          siteName: 'Royal Palm City Phase 1',
          sector: 'Sector A',
          block: 'Block 1',
          bookingNo: 'BK-2025-0101',
          bookingAmount: '₹ 15,00,000',
          paidAmount: '₹ 8,00,000',
          plan: '36 Months EMI',
          totalEmi: '36 EMIs (Paid 12)',
          dueAmount: '₹ 7,00,000',
          status: 'Active',
          bookingDate: '15 Jan 2025',
        ),
        CustomerBookingDetailRecord(
          srNo: 2,
          customerName: 'Anil Kumar',
          customerId: 'CUST-1001',
          associateName: 'Sunita Verma',
          associateId: 'AS-10204',
          plotInfo: 'Plot #18 (Sector B)',
          siteName: 'Green Paradise Estate',
          sector: 'Sector B',
          block: 'Block 2',
          bookingNo: 'BK-2025-0108',
          bookingAmount: '₹ 18,75,000',
          paidAmount: '₹ 3,75,000',
          plan: '24 Months EMI',
          totalEmi: '24 EMIs (Paid 4)',
          dueAmount: '₹ 15,00,000',
          status: 'Pending Verification',
          bookingDate: '20 Jan 2025',
        ),
        CustomerBookingDetailRecord(
          srNo: 3,
          customerName: 'Anil Kumar',
          customerId: 'CUST-1001',
          associateName: 'Rajesh Kumar',
          associateId: 'AS-10205',
          plotInfo: 'Plot #09 (Sector C)',
          siteName: 'Sunrise City Enclave',
          sector: 'Sector C',
          block: 'Block 1',
          bookingNo: 'BK-2024-0890',
          bookingAmount: '₹ 12,00,000',
          paidAmount: '₹ 12,00,000',
          plan: 'Full Payment Down',
          totalEmi: '0 (Fully Paid)',
          dueAmount: '₹ 0.00',
          status: 'Registered',
          bookingDate: '10 Dec 2024',
        ),
      ];
}

class CustomerPlotRecord {
  final String plotNo;
  final String siteName;
  final String sector;
  final String block;
  final String areaSqFt;
  final String ratePerSqFt;
  final String totalAmount;
  final String facing;
  final String status; // Available, On Hold, Booked, Allotted

  const CustomerPlotRecord({
    required this.plotNo,
    required this.siteName,
    required this.sector,
    required this.block,
    required this.areaSqFt,
    required this.ratePerSqFt,
    required this.totalAmount,
    required this.facing,
    required this.status,
  });

  static List<CustomerPlotRecord> get samplePlots => const [
        CustomerPlotRecord(
          plotNo: 'P-101',
          siteName: 'Royal Palm City Phase 1',
          sector: 'Sector A',
          block: 'Block 1',
          areaSqFt: '1200 Sq.Ft.',
          ratePerSqFt: '₹ 1,500',
          totalAmount: '₹ 18,00,000',
          facing: 'East Facing',
          status: 'Available',
        ),
        CustomerPlotRecord(
          plotNo: 'P-102',
          siteName: 'Royal Palm City Phase 1',
          sector: 'Sector A',
          block: 'Block 1',
          areaSqFt: '1500 Sq.Ft.',
          ratePerSqFt: '₹ 1,500',
          totalAmount: '₹ 22,50,000',
          facing: 'North Facing',
          status: 'Booked',
        ),
        CustomerPlotRecord(
          plotNo: 'P-103',
          siteName: 'Royal Palm City Phase 1',
          sector: 'Sector A',
          block: 'Block 1',
          areaSqFt: '1000 Sq.Ft.',
          ratePerSqFt: '₹ 1,500',
          totalAmount: '₹ 15,00,000',
          facing: 'East Facing',
          status: 'On Hold',
        ),
        CustomerPlotRecord(
          plotNo: 'P-104',
          siteName: 'Royal Palm City Phase 1',
          sector: 'Sector A',
          block: 'Block 1',
          areaSqFt: '1800 Sq.Ft.',
          ratePerSqFt: '₹ 1,500',
          totalAmount: '₹ 27,00,000',
          facing: 'Park Facing',
          status: 'Allotted',
        ),
        CustomerPlotRecord(
          plotNo: 'P-105',
          siteName: 'Royal Palm City Phase 1',
          sector: 'Sector A',
          block: 'Block 1',
          areaSqFt: '1200 Sq.Ft.',
          ratePerSqFt: '₹ 1,500',
          totalAmount: '₹ 18,00,000',
          facing: 'West Facing',
          status: 'Available',
        ),
        CustomerPlotRecord(
          plotNo: 'P-106',
          siteName: 'Royal Palm City Phase 1',
          sector: 'Sector A',
          block: 'Block 2',
          areaSqFt: '1200 Sq.Ft.',
          ratePerSqFt: '₹ 1,500',
          totalAmount: '₹ 18,00,000',
          facing: 'South Facing',
          status: 'Available',
        ),
        CustomerPlotRecord(
          plotNo: 'P-107',
          siteName: 'Royal Palm City Phase 1',
          sector: 'Sector B',
          block: 'Block 1',
          areaSqFt: '2000 Sq.Ft.',
          ratePerSqFt: '₹ 1,600',
          totalAmount: '₹ 32,00,000',
          facing: 'Corner Plot',
          status: 'Booked',
        ),
        CustomerPlotRecord(
          plotNo: 'P-108',
          siteName: 'Green Paradise Estate',
          sector: 'Sector B',
          block: 'Block 2',
          areaSqFt: '1500 Sq.Ft.',
          ratePerSqFt: '₹ 1,400',
          totalAmount: '₹ 21,00,000',
          facing: 'North Facing',
          status: 'Available',
        ),
      ];
}
