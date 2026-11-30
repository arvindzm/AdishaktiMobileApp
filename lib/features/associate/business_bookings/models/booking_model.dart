class BookingModel {
  final String bookingNo;
  final String customerName;
  final String customerId;
  final String customerMobile;
  final String siteName;
  final String sector;
  final String block;
  final String plotNo;
  final String plotAreaSqFt;
  final String totalAmount;
  final String paidAmount;
  final String commissionEarned;
  final String bookingDate;
  final String status;
  final bool isSelf;
  final String associateId;
  final String associateName;

  const BookingModel({
    required this.bookingNo,
    required this.customerName,
    required this.customerId,
    required this.customerMobile,
    required this.siteName,
    required this.sector,
    required this.block,
    required this.plotNo,
    required this.plotAreaSqFt,
    required this.totalAmount,
    required this.paidAmount,
    required this.commissionEarned,
    required this.bookingDate,
    required this.status,
    this.isSelf = true,
    this.associateId = 'AS-10294',
    this.associateName = 'Rajesh Sharma (You)',
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      bookingNo: (json['bookingNo'] ?? json['booking_id'] ?? '').toString(),
      customerName: (json['customerName'] ?? json['customer_name'] ?? '').toString(),
      customerId: (json['customerId'] ?? json['customer_id'] ?? '').toString(),
      customerMobile: (json['customerMobile'] ?? json['mobile'] ?? '').toString(),
      siteName: (json['siteName'] ?? json['site'] ?? '').toString(),
      sector: (json['sector'] ?? '').toString(),
      block: (json['block'] ?? '').toString(),
      plotNo: (json['plotNo'] ?? json['plot_no'] ?? '').toString(),
      plotAreaSqFt: (json['plotAreaSqFt'] ?? json['area'] ?? '').toString(),
      totalAmount: (json['totalAmount'] ?? json['total_amount'] ?? '₹ 0.00').toString(),
      paidAmount: (json['paidAmount'] ?? json['paid_amount'] ?? '₹ 0.00').toString(),
      commissionEarned: (json['commissionEarned'] ?? json['commission'] ?? '₹ 0.00').toString(),
      bookingDate: (json['bookingDate'] ?? json['date'] ?? '').toString(),
      status: (json['status'] ?? 'Confirmed').toString(),
      isSelf: json['isSelf'] is bool ? json['isSelf'] : (json['isSelf']?.toString().toLowerCase() == 'true'),
      associateId: (json['associateId'] ?? '').toString(),
      associateName: (json['associateName'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bookingNo': bookingNo,
      'customerName': customerName,
      'customerId': customerId,
      'customerMobile': customerMobile,
      'siteName': siteName,
      'sector': sector,
      'block': block,
      'plotNo': plotNo,
      'plotAreaSqFt': plotAreaSqFt,
      'totalAmount': totalAmount,
      'paidAmount': paidAmount,
      'commissionEarned': commissionEarned,
      'bookingDate': bookingDate,
      'status': status,
      'isSelf': isSelf,
      'associateId': associateId,
      'associateName': associateName,
    };
  }

  static List<BookingModel> get sampleBookings => const [
        BookingModel(
          bookingNo: 'BK-2025-0101',
          customerName: 'Mahesh Kumar',
          customerId: 'CUST-8021',
          customerMobile: '+91 9876543210',
          siteName: 'Royal Palm City',
          sector: 'Sector A',
          block: 'Block 1',
          plotNo: 'Plot #42',
          plotAreaSqFt: '1,200 Sq.Ft.',
          totalAmount: '₹ 15,00,000',
          paidAmount: '₹ 5,00,000',
          commissionEarned: '₹ 30,000',
          bookingDate: '12 Jan 2025',
          status: 'Confirmed',
          isSelf: true,
          associateId: 'AS-10294',
          associateName: 'You (AS-10294)',
        ),
        BookingModel(
          bookingNo: 'BK-2025-0108',
          customerName: 'Priya Sen',
          customerId: 'CUST-8044',
          customerMobile: '+91 9812345678',
          siteName: 'Green Paradise Estate',
          sector: 'Sector B',
          block: 'Block 2',
          plotNo: 'Plot #18',
          plotAreaSqFt: '1,500 Sq.Ft.',
          totalAmount: '₹ 18,75,000',
          paidAmount: '₹ 3,75,000',
          commissionEarned: '₹ 37,500',
          bookingDate: '20 Jan 2025',
          status: 'Confirmed',
          isSelf: true,
          associateId: 'AS-10294',
          associateName: 'You (AS-10294)',
        ),
        BookingModel(
          bookingNo: 'BK-2025-0115',
          customerName: 'Suresh Patel',
          customerId: 'CUST-8069',
          customerMobile: '+91 9988776655',
          siteName: 'Sunrise Enclave',
          sector: 'Sector C',
          block: 'Block 1',
          plotNo: 'Plot #09',
          plotAreaSqFt: '1,000 Sq.Ft.',
          totalAmount: '₹ 12,00,000',
          paidAmount: '₹ 2,40,000',
          commissionEarned: '₹ 24,000',
          bookingDate: '02 Feb 2025',
          status: 'Pending',
          isSelf: false,
          associateId: 'AS-10301',
          associateName: 'Amit Verma (AS-10301)',
        ),
        BookingModel(
          bookingNo: 'BK-2025-0122',
          customerName: 'Anita Gupta',
          customerId: 'CUST-8090',
          customerMobile: '+91 9711223344',
          siteName: 'Royal Palm City',
          sector: 'Sector B',
          block: 'Block 3',
          plotNo: 'Plot #75',
          plotAreaSqFt: '2,000 Sq.Ft.',
          totalAmount: '₹ 25,00,000',
          paidAmount: '₹ 10,00,000',
          commissionEarned: '₹ 50,000',
          bookingDate: '10 Feb 2025',
          status: 'Completed',
          isSelf: false,
          associateId: 'AS-10305',
          associateName: 'Sonia Gupta (AS-10305)',
        ),
        BookingModel(
          bookingNo: 'BK-2025-0130',
          customerName: 'Vikram Singh',
          customerId: 'CUST-8115',
          customerMobile: '+91 9655443322',
          siteName: 'Green Paradise Estate',
          sector: 'Sector A',
          block: 'Block 1',
          plotNo: 'Plot #03',
          plotAreaSqFt: '1,200 Sq.Ft.',
          totalAmount: '₹ 15,00,000',
          paidAmount: '₹ 1,50,000',
          commissionEarned: '₹ 30,000',
          bookingDate: '18 Feb 2025',
          status: 'Booked',
          isSelf: true,
          associateId: 'AS-10294',
          associateName: 'You (AS-10294)',
        ),
      ];
}
