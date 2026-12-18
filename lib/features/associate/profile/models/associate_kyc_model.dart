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

  /// Reads the first non-empty value among [keys] (backend / web portal use different names).
  static String _pick(Map<String, dynamic> j, List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      final v = j[k];
      if (v == null || v is Map || v is List) continue;
      final s = v.toString().trim();
      if (s.isNotEmpty && s != 'null') return s;
    }
    return fallback;
  }

  factory AssociateKycModel.fromJson(Map<String, dynamic> json) {
    String p(List<String> keys, [String fallback = '']) => _pick(json, keys, fallback);
    final status = p(['kycOverallStatus', 'kycStatus', 'verificationStatus', 'kyc_status', 'status'], 'Not Uploaded');
    return AssociateKycModel(
      loginId: p(['loginId', 'associateId', 'associateCode', 'userId']),
      firstName: p(['firstName', 'first_name']),
      lastName: p(['lastName', 'last_name']),
      mobile: p(['mobile', 'mobileNo', 'mobileNumber', 'phone']),
      email: p(['email', 'emailId']),
      relation: p(['relation', 'relationType']),
      fatherName: p(['fatherName', 'father_guardian_name', 'guardianName', 'fatherHusbandName']),
      address: p(['address', 'fullAddress']),
      accountNumber: p(['accountNumber', 'accountNo', 'account_no', 'bankAccountNo']),
      bankName: p(['bankName', 'bank_name']),
      bankBranch: p(['bankBranch', 'branchName', 'branch']),
      ifsc: p(['ifsc', 'ifscCode', 'IFSC']),
      aadhaarNo: p(['aadhaarNo', 'aadharNo', 'aadharNumber', 'aadhaarNumber', 'aadhar']),
      panNo: p(['panNo', 'panNumber', 'pan']),
      aadhaarFrontUrl: p(['aadhaarFrontUrl', 'aadharFront', 'aadhaarFront', 'aadhar_front']),
      aadhaarBackUrl: p(['aadhaarBackUrl', 'aadharBack', 'aadhaarBack', 'aadhar_back']),
      panImageUrl: p(['panImageUrl', 'panImage', 'panCard', 'pan_image']),
      profilePictureUrl: p(['profilePictureUrl', 'profilePic', 'profilePhoto', 'photo', 'profile_pic']),
      signatureUrl: p(['signatureUrl', 'signature']),
      aadhaarStatus: p(['aadhaarStatus', 'aadhar_status'], status),
      panStatus: p(['panStatus', 'pan_status'], status),
      bankStatus: p(['bankStatus', 'bank_status'], status),
      kycOverallStatus: status,
      remarks: p(['remarks', 'kycRemarks', 'rejectionReason']),
    );
  }

  /// Aadhaar + PAN (the two required fields on the web form) are filled = KYC done by the associate.
  bool get isFilled => aadhaarNo.trim().isNotEmpty && panNo.trim().isNotEmpty;

  bool get isVerified {
    final s = kycOverallStatus.toLowerCase();
    return (s.contains('verified') && !s.contains('not') && !s.contains('unverified')) || s.contains('approved') || (s.contains('complete') && !s.contains('incomplete') && !s.contains('not'));
  }

  bool get isRejected {
    final s = kycOverallStatus.toLowerCase();
    return s.contains('reject') || s.contains('declin');
  }

  /// KYC is complete when admin verified it, or when the associate has filled it (and it was not rejected).
  bool get isComplete => isVerified || (isFilled && !isRejected);

  /// Short text for badges: Verified / Verification Pending / Rejected / Not Completed.
  String get statusLabel {
    if (isVerified) return 'Verified';
    if (isRejected) return 'Rejected';
    if (isFilled) return 'Verification Pending';
    return 'Not Completed';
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
