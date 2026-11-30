class AssociateProfileModel {
  final String loginId;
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
  final String designation;
  final String sponsorId;

  const AssociateProfileModel({
    this.loginId = '',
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
    this.designation = '',
    this.sponsorId = '',
  });

  String get fullName => '$firstName $lastName'.trim();

  factory AssociateProfileModel.fromJson(Map<String, dynamic> json) {
    return AssociateProfileModel(
      loginId: (json['loginId'] ?? json['associateId'] ?? json['id'] ?? '').toString(),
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
      designation: (json['designation'] ?? json['rank'] ?? '').toString(),
      sponsorId: (json['sponsorId'] ?? json['sponsorCode'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'loginId': loginId,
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
      'designation': designation,
      'sponsorId': sponsorId,
    };
  }

  AssociateProfileModel copyWith({
    String? loginId,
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
    String? designation,
    String? sponsorId,
  }) {
    return AssociateProfileModel(
      loginId: loginId ?? this.loginId,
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
      designation: designation ?? this.designation,
      sponsorId: sponsorId ?? this.sponsorId,
    );
  }
}
