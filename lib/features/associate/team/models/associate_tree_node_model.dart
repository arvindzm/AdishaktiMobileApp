class AssociateTreeNodeModel {
  final String id;
  final String name;
  final String designation;
  final String joinDate;
  final String mobile;
  final String status;
  final int level;
  final String leftBV;
  final String rightBV;
  final String totalBusiness;
  final List<AssociateTreeNodeModel> children;
  final AssociateTreeNodeModel? leftChild;
  final AssociateTreeNodeModel? rightChild;

  const AssociateTreeNodeModel({
    required this.id,
    required this.name,
    required this.designation,
    this.joinDate = '',
    this.mobile = '',
    this.status = 'Active',
    this.level = 0,
    this.leftBV = '₹ 0.00',
    this.rightBV = '₹ 0.00',
    this.totalBusiness = '₹ 0.00',
    this.children = const [],
    this.leftChild,
    this.rightChild,
  });

  bool get isVacant => id.isEmpty || status.toLowerCase() == 'vacant';

  static AssociateTreeNodeModel get sampleTreeData => const AssociateTreeNodeModel(
        id: 'AD-10001',
        name: 'Adi Shakti Head Office',
        designation: 'ROOT',
        joinDate: '01 Jan 2025',
        mobile: '+91 9876543210',
        status: 'Active',
        level: 0,
        totalBusiness: '₹ 4,50,000',
        children: [
          AssociateTreeNodeModel(
            id: 'AS-10301',
            name: 'Amit Verma',
            designation: 'Sr. Consultant (6%)',
            joinDate: '12 Jan 2025',
            mobile: '+91 9876543210',
            status: 'Active',
            level: 1,
            totalBusiness: '₹ 1,20,000',
            children: [
              AssociateTreeNodeModel(
                id: 'AS-10340',
                name: 'Pooja Roy',
                designation: 'Consultant (5%)',
                joinDate: '28 Jan 2025',
                mobile: '+91 9411223344',
                status: 'Active',
                level: 2,
                totalBusiness: '₹ 45,000',
                children: [
                  AssociateTreeNodeModel(
                    id: 'AS-10382',
                    name: 'Deepak Mishra',
                    designation: 'Jr. Consultant (4%)',
                    joinDate: '18 Feb 2025',
                    mobile: '+91 9144556677',
                    status: 'Inactive',
                    level: 3,
                    totalBusiness: '₹ 15,000',
                  ),
                ],
              ),
              AssociateTreeNodeModel(
                id: 'AS-10355',
                name: 'Rohan Das',
                designation: 'Jr. Sales Manager (7%)',
                joinDate: '05 Feb 2025',
                mobile: '+91 9322334455',
                status: 'Active',
                level: 2,
                totalBusiness: '₹ 60,000',
              ),
            ],
          ),
          AssociateTreeNodeModel(
            id: 'AS-10305',
            name: 'Sonia Gupta',
            designation: 'Sales Manager (8%)',
            joinDate: '18 Jan 2025',
            mobile: '+91 9812345678',
            status: 'Active',
            level: 1,
            totalBusiness: '₹ 2,40,000',
            children: [
              AssociateTreeNodeModel(
                id: 'AS-10370',
                name: 'Kavita Patel',
                designation: 'Jr. Consultant (4%)',
                joinDate: '14 Feb 2025',
                mobile: '+91 9233445566',
                status: 'Pending',
                level: 2,
                totalBusiness: '₹ 30,000',
              ),
            ],
          ),
        ],
      );

  static AssociateTreeNodeModel get sampleBinaryTreeData => const AssociateTreeNodeModel(
        id: 'AD-10001',
        name: 'Adi Shakti Head Office',
        designation: 'ROOT',
        status: 'Active',
        leftBV: '2,50,000 BV',
        rightBV: '2,00,000 BV',
        level: 0,
        leftChild: AssociateTreeNodeModel(
          id: 'AS-10301',
          name: 'Amit Verma',
          designation: 'Left Leg • Active',
          status: 'Active',
          leftBV: '1,20,000 BV',
          rightBV: '80,000 BV',
          level: 1,
          leftChild: AssociateTreeNodeModel(
            id: 'AS-10340',
            name: 'Pooja Roy',
            designation: 'Consultant',
            status: 'Active',
            level: 2,
          ),
          rightChild: AssociateTreeNodeModel(
            id: 'AS-10355',
            name: 'Rohan Das',
            designation: 'Jr. Sales Manager',
            status: 'Active',
            level: 2,
          ),
        ),
        rightChild: AssociateTreeNodeModel(
          id: 'AS-10305',
          name: 'Sonia Gupta',
          designation: 'Right Leg • Active',
          status: 'Active',
          leftBV: '95,000 BV',
          rightBV: '1,05,000 BV',
          level: 1,
          leftChild: AssociateTreeNodeModel(
            id: 'AS-10370',
            name: 'Kavita Patel',
            designation: 'Jr. Consultant',
            status: 'Pending',
            level: 2,
          ),
          rightChild: AssociateTreeNodeModel(
            id: '',
            name: 'VACANT POSITION',
            designation: 'Available for New Partner',
            status: 'Vacant',
            level: 2,
          ),
        ),
      );
}
