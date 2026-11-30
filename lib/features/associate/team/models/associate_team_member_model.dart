class AssociateTeamMemberModel {
  final int srNo;
  final String associateId;
  final String memberName;
  final String sponsorId;
  final String sponsorName;
  final String joiningDate;
  final String mobile;
  final String rankLevel;
  final String totalBusiness;
  final String status;
  final String placementLeg;

  const AssociateTeamMemberModel({
    required this.srNo,
    required this.associateId,
    required this.memberName,
    this.sponsorId = '',
    this.sponsorName = '',
    required this.joiningDate,
    required this.mobile,
    this.rankLevel = 'Consultant',
    this.totalBusiness = '₹ 0.00',
    this.status = 'Active',
    this.placementLeg = 'Left',
  });

  factory AssociateTeamMemberModel.fromJson(Map<String, dynamic> json) {
    return AssociateTeamMemberModel(
      srNo: json['srNo'] is int ? json['srNo'] : int.tryParse(json['srNo']?.toString() ?? '0') ?? 0,
      associateId: (json['associateId'] ?? json['loginId'] ?? '').toString(),
      memberName: (json['memberName'] ?? json['name'] ?? '').toString(),
      sponsorId: (json['sponsorId'] ?? json['sponsorCode'] ?? '').toString(),
      sponsorName: (json['sponsorName'] ?? '').toString(),
      joiningDate: (json['joiningDate'] ?? json['date'] ?? '').toString(),
      mobile: (json['mobile'] ?? json['phone'] ?? '').toString(),
      rankLevel: (json['rankLevel'] ?? json['designation'] ?? 'Consultant').toString(),
      totalBusiness: (json['totalBusiness'] ?? json['business'] ?? '₹ 0.00').toString(),
      status: (json['status'] ?? 'Active').toString(),
      placementLeg: (json['placementLeg'] ?? json['leg'] ?? 'Left').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'srNo': srNo,
      'associateId': associateId,
      'memberName': memberName,
      'sponsorId': sponsorId,
      'sponsorName': sponsorName,
      'joiningDate': joiningDate,
      'mobile': mobile,
      'rankLevel': rankLevel,
      'totalBusiness': totalBusiness,
      'status': status,
      'placementLeg': placementLeg,
    };
  }

  static List<AssociateTeamMemberModel> get sampleDirectList => const [
        AssociateTeamMemberModel(
          srNo: 1,
          associateId: 'AS-10301',
          memberName: 'Amit Verma',
          joiningDate: '12 Jan 2025',
          mobile: '+91 9876543210',
          status: 'Active',
          placementLeg: 'Left',
          rankLevel: 'Senior Consultant (6%)',
          totalBusiness: '₹ 1,20,000',
        ),
        AssociateTeamMemberModel(
          srNo: 2,
          associateId: 'AS-10305',
          memberName: 'Sonia Gupta',
          joiningDate: '18 Jan 2025',
          mobile: '+91 9812345678',
          status: 'Active',
          placementLeg: 'Right',
          rankLevel: 'Sales Manager (8%)',
          totalBusiness: '₹ 2,40,000',
        ),
        AssociateTeamMemberModel(
          srNo: 3,
          associateId: 'AS-10312',
          memberName: 'Vikram Singh',
          joiningDate: '25 Jan 2025',
          mobile: '+91 9988776655',
          status: 'Pending',
          placementLeg: 'Left',
          rankLevel: 'Consultant (5%)',
          totalBusiness: '₹ 45,000',
        ),
        AssociateTeamMemberModel(
          srNo: 4,
          associateId: 'AS-10328',
          memberName: 'Neha Sharma',
          joiningDate: '02 Feb 2025',
          mobile: '+91 9711223344',
          status: 'Active',
          placementLeg: 'Right',
          rankLevel: 'Jr. Sales Manager (7%)',
          totalBusiness: '₹ 95,000',
        ),
        AssociateTeamMemberModel(
          srNo: 5,
          associateId: 'AS-10345',
          memberName: 'Rajesh Kumar',
          joiningDate: '10 Feb 2025',
          mobile: '+91 9655443322',
          status: 'Inactive',
          placementLeg: 'Left',
          rankLevel: 'Junior Consultant (4%)',
          totalBusiness: '₹ 0.00',
        ),
      ];

  static List<AssociateTeamMemberModel> get sampleDownlineList => const [
        AssociateTeamMemberModel(
          srNo: 1,
          associateId: 'AS-10301',
          memberName: 'Amit Verma',
          sponsorId: 'AS-10294',
          sponsorName: 'You (AS-10294)',
          joiningDate: '12 Jan 2025',
          mobile: '+91 9876543210',
          rankLevel: 'L1 • Sr. Consultant (6%)',
          totalBusiness: '₹ 1,20,000',
          status: 'Active',
        ),
        AssociateTeamMemberModel(
          srNo: 2,
          associateId: 'AS-10305',
          memberName: 'Sonia Gupta',
          sponsorId: 'AS-10294',
          sponsorName: 'You (AS-10294)',
          joiningDate: '18 Jan 2025',
          mobile: '+91 9812345678',
          rankLevel: 'L1 • Sales Manager (8%)',
          totalBusiness: '₹ 2,40,000',
          status: 'Active',
        ),
        AssociateTeamMemberModel(
          srNo: 3,
          associateId: 'AS-10340',
          memberName: 'Pooja Roy',
          sponsorId: 'AS-10301',
          sponsorName: 'Amit Verma (AS-10301)',
          joiningDate: '28 Jan 2025',
          mobile: '+91 9411223344',
          rankLevel: 'L2 • Consultant (5%)',
          totalBusiness: '₹ 45,000',
          status: 'Active',
        ),
        AssociateTeamMemberModel(
          srNo: 4,
          associateId: 'AS-10355',
          memberName: 'Rohan Das',
          sponsorId: 'AS-10301',
          sponsorName: 'Amit Verma (AS-10301)',
          joiningDate: '05 Feb 2025',
          mobile: '+91 9322334455',
          rankLevel: 'L2 • Jr. Sales Manager (7%)',
          totalBusiness: '₹ 60,000',
          status: 'Active',
        ),
        AssociateTeamMemberModel(
          srNo: 5,
          associateId: 'AS-10370',
          memberName: 'Kavita Patel',
          sponsorId: 'AS-10305',
          sponsorName: 'Sonia Gupta (AS-10305)',
          joiningDate: '14 Feb 2025',
          mobile: '+91 9233445566',
          rankLevel: 'L2 • Junior Consultant (4%)',
          totalBusiness: '₹ 30,000',
          status: 'Pending',
        ),
        AssociateTeamMemberModel(
          srNo: 6,
          associateId: 'AS-10382',
          memberName: 'Deepak Mishra',
          sponsorId: 'AS-10340',
          sponsorName: 'Pooja Roy (AS-10340)',
          joiningDate: '18 Feb 2025',
          mobile: '+91 9144556677',
          rankLevel: 'L3 • Junior Consultant (4%)',
          totalBusiness: '₹ 15,000',
          status: 'Inactive',
        ),
      ];
}
