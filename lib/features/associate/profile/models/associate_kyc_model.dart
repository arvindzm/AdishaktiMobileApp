class AssociateKycModel {
  final String loginId;
  final String firstName;
  final String lastName;
  final String mobile;
  final String email;
  final String relation;
  final String fatherName;
  final String address;

  final String accountNumber;
  final String bankName;
  final String bankBranch;
  final String ifsc;

  final String aadhaarNo;
  final String panNo;

  final String aadhaarFrontUrl;
  final String aadhaarBackUrl;
  final String panImageUrl;
  final String profilePictureUrl;
  final String signatureUrl;

  final String aadhaarStatus;
  final String panStatus;
  final String bankStatus;
  final String kycOverallStatus;
  final String remarks;

  const AssociateKycModel({
    this.loginId = '',
    this.firstName = '',
    this.lastName = '',
    this.mobile = '',
    this.email = '',
    this.relation = 'Father',
    this.fatherName = '',
    this.address = '',
    this.accountNumber = '',
    this.bankName = '',
    this.bankBranch = '',
    this.ifsc = '',
    this.aadhaarNo = '',
    this.panNo = '',
    this.aadhaarFrontUrl = '',
    this.aadhaarBackUrl = '',
    this.panImageUrl = '',
    this.profilePictureUrl = '',
    this.signatureUrl = '',
    this.aadhaarStatus = 'Not Uploaded',
    this.panStatus = 'Not Uploaded',
    this.bankStatus = 'Not Uploaded',
    this.kycOverallStatus = 'Not Uploaded',
    this.remarks = '',
  });

  factory AssociateKycModel.fromJson(Map<String, dynamic> json) {
    return AssociateKycModel(
      loginId: (json['loginId'] ?? json['associateId'] ?? '').toString(),
      firstName: (json['firstName'] ?? json['first_name'] ?? '').toString(),
      lastName: (json['lastName'] ?? json['last_name'] ?? '').toString(),
      mobile: (json['mobile'] ?? json['mobileNo'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      relation: (json['relation'] ?? 'Father').toString(),
      fatherName: (json['fatherName'] ?? json['father_guardian_name'] ?? '').toString(),
      address: (json['address'] ?? json['fullAddress'] ?? '').toString(),
      accountNumber: (json['accountNumber'] ?? json['account_no'] ?? '').toString(),
      bankName: (json['bankName'] ?? json['bank_name'] ?? '').toString(),
      bankBranch: (json['bankBranch'] ?? json['branch'] ?? '').toString(),
      ifsc: (json['ifsc'] ?? json['ifscCode'] ?? '').toString(),
      aadhaarNo: (json['aadhaarNo'] ?? json['aadharNo'] ?? '').toString(),
      panNo: (json['panNo'] ?? json['panNumber'] ?? '').toString(),
      aadhaarFrontUrl: (json['aadhaarFrontUrl'] ?? json['aadhar_front'] ?? '').toString(),
      aadhaarBackUrl: (json['aadhaarBackUrl'] ?? json['aadhar_back'] ?? '').toString(),
      panImageUrl: (json['panImageUrl'] ?? json['pan_image'] ?? '').toString(),
      profilePictureUrl: (json['profilePictureUrl'] ?? json['profile_pic'] ?? '').toString(),
      signatureUrl: (json['signatureUrl'] ?? json['signature'] ?? '').toString(),
      aadhaarStatus: (json['aadhaarStatus'] ?? json['aadhar_status'] ?? 'Not Uploaded').toString(),
      panStatus: (json['panStatus'] ?? json['pan_status'] ?? 'Not Uploaded').toString(),
      bankStatus: (json['bankStatus'] ?? json['bank_status'] ?? 'Not Uploaded').toString(),
      kycOverallStatus: (json['kycOverallStatus'] ?? json['status'] ?? 'Not Uploaded').toString(),
      remarks: (json['remarks'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'loginId': loginId,
      'firstName': firstName,
      'lastName': lastName,
      'mobile': mobile,
      'email': email,
      'relation': relation,
      'fatherName': fatherName,
      'address': address,
      'accountNumber': accountNumber,
      'bankName': bankName,
      'bankBranch': bankBranch,
      'ifsc': ifsc,
      'aadhaarNo': aadhaarNo,
      'panNo': panNo,
      'aadhaarFrontUrl': aadhaarFrontUrl,
      'aadhaarBackUrl': aadhaarBackUrl,
      'panImageUrl': panImageUrl,
      'profilePictureUrl': profilePictureUrl,
      'signatureUrl': signatureUrl,
      'aadhaarStatus': aadhaarStatus,
      'panStatus': panStatus,
      'bankStatus': bankStatus,
      'kycOverallStatus': kycOverallStatus,
      'remarks': remarks,
    };
  }

  AssociateKycModel copyWith({
    String? loginId,
    String? firstName,
    String? lastName,
    String? mobile,
    String? email,
    String? relation,
    String? fatherName,
    String? address,
    String? accountNumber,
    String? bankName,
    String? bankBranch,
    String? ifsc,
    String? aadhaarNo,
    String? panNo,
    String? aadhaarFrontUrl,
    String? aadhaarBackUrl,
    String? panImageUrl,
    String? profilePictureUrl,
    String? signatureUrl,
    String? aadhaarStatus,
    String? panStatus,
    String? bankStatus,
    String? kycOverallStatus,
    String? remarks,
  }) {
    return AssociateKycModel(
      loginId: loginId ?? this.loginId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      relation: relation ?? this.relation,
      fatherName: fatherName ?? this.fatherName,
      address: address ?? this.address,
      accountNumber: accountNumber ?? this.accountNumber,
      bankName: bankName ?? this.bankName,
      bankBranch: bankBranch ?? this.bankBranch,
      ifsc: ifsc ?? this.ifsc,
      aadhaarNo: aadhaarNo ?? this.aadhaarNo,
      panNo: panNo ?? this.panNo,
      aadhaarFrontUrl: aadhaarFrontUrl ?? this.aadhaarFrontUrl,
      aadhaarBackUrl: aadhaarBackUrl ?? this.aadhaarBackUrl,
      panImageUrl: panImageUrl ?? this.panImageUrl,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
      signatureUrl: signatureUrl ?? this.signatureUrl,
      aadhaarStatus: aadhaarStatus ?? this.aadhaarStatus,
      panStatus: panStatus ?? this.panStatus,
      bankStatus: bankStatus ?? this.bankStatus,
      kycOverallStatus: kycOverallStatus ?? this.kycOverallStatus,
      remarks: remarks ?? this.remarks,
    );
  }
}
