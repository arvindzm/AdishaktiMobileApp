class CustomerProfileModel {
  final String customerId;
  final String firstName;
  final String lastName;
  final String mobile;
  final String email;
  final String accountNumber;
  final String bankName;
  final String bankBranch;
  final String ifsc;
  final String profilePictureUrl;
  final String address;

  const CustomerProfileModel({
    this.customerId = '',
    this.firstName = '',
    this.lastName = '',
    this.mobile = '',
    this.email = '',
    this.accountNumber = '',
    this.bankName = '',
    this.bankBranch = '',
    this.ifsc = '',
    this.profilePictureUrl = '',
    this.address = '',
  });

  String get fullName => '$firstName $lastName'.trim();

  factory CustomerProfileModel.fromJson(Map<String, dynamic> json) {
    return CustomerProfileModel(
      customerId: (json['customerId'] ?? json['loginId'] ?? json['id'] ?? '').toString(),
      firstName: (json['firstName'] ?? json['first_name'] ?? json['name'] ?? '').toString(),
      lastName: (json['lastName'] ?? json['last_name'] ?? '').toString(),
      mobile: (json['mobile'] ?? json['mobileNo'] ?? json['phone'] ?? '').toString(),
      email: (json['email'] ?? json['emailId'] ?? '').toString(),
      accountNumber: (json['accountNumber'] ?? json['account_no'] ?? json['bankAccountNo'] ?? '').toString(),
      bankName: (json['bankName'] ?? json['bank_name'] ?? '').toString(),
      bankBranch: (json['bankBranch'] ?? json['branch'] ?? '').toString(),
      ifsc: (json['ifsc'] ?? json['ifscCode'] ?? '').toString(),
      profilePictureUrl: (json['profilePictureUrl'] ?? json['profile_pic'] ?? json['avatar'] ?? '').toString(),
      address: (json['address'] ?? json['fullAddress'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customerId': customerId,
      'firstName': firstName,
      'lastName': lastName,
      'mobile': mobile,
      'email': email,
      'accountNumber': accountNumber,
      'bankName': bankName,
      'bankBranch': bankBranch,
      'ifsc': ifsc,
      'profilePictureUrl': profilePictureUrl,
      'address': address,
    };
  }

  CustomerProfileModel copyWith({
    String? customerId,
    String? firstName,
    String? lastName,
    String? mobile,
    String? email,
    String? accountNumber,
    String? bankName,
    String? bankBranch,
    String? ifsc,
    String? profilePictureUrl,
    String? address,
  }) {
    return CustomerProfileModel(
      customerId: customerId ?? this.customerId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      accountNumber: accountNumber ?? this.accountNumber,
      bankName: bankName ?? this.bankName,
      bankBranch: bankBranch ?? this.bankBranch,
      ifsc: ifsc ?? this.ifsc,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      address: address ?? this.address,
    );
  }
}
