library;

/// Master table of designation names and their official percentage ranks.
class DesignationMaster {
  static const Map<String, int> designationPercentages = {
    'Root': 25,
    'Diamond': 19,
    'Platinum': 18,
    'President': 17,
    'Consultant President': 16,
    'Senior Vice President': 15,
    'Vice President': 14,
    'Sr. General Manager': 13,
    'General Manager': 12,
    'Sr. Team Sales Manager': 11,
    'Team Sales Manager': 10,
    'Sr. Sales Manager': 9,
    'Sales Manager': 8,
    'Junior Sales Manager': 7,
    'Senior Consultant': 6,
    'Consultant': 5,
    'Junior Consultant': 4,
  };
}

/// Formats designation strings to display percentage with '%' symbol instead of decimal formatting.
/// Example: 'Root (25.00)' -> 'Root (25%)'
/// Example: 'Platinum' -> 'Platinum (18%)'
String formatDesignationDisplay(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return 'Associate';

  // 1. If percentage is already in parentheses like 'Platinum (18%)' or 'Root (25.00)'
  if (RegExp(r'\((\d+)(?:\.0+)?(?:\%)?\)').hasMatch(trimmed)) {
    return trimmed.replaceAllMapped(RegExp(r'\((\d+)(?:\.0+)?(?:\%)?\)'), (match) {
      final val = match.group(1);
      return '($val%)';
    });
  }

  // 2. Lookup clean designation name in master percentages table
  final cleanName = trimmed.replaceAll(RegExp(r'\s*\(\d+%\)\s*'), '').trim();
  if (DesignationMaster.designationPercentages.containsKey(cleanName)) {
    final pct = DesignationMaster.designationPercentages[cleanName];
    return '$cleanName ($pct%)';
  }

  return trimmed;
}

/// Utility to remove numeric percentages/values in parentheses from designation names if needed.
String cleanDesignationName(String raw) {
  if (raw.isEmpty) return raw;
  return raw.replaceAll(RegExp(r'\s*\(\d+(\.\d+)?%?\)\s*'), '').trim();
}

/// Data models for the Associate Management Module.

class SponsorDetail {
  final String sponsorId;
  final String sponsorName;
  final String designation;
  final bool isVerified;

  SponsorDetail({
    required this.sponsorId,
    required this.sponsorName,
    required this.designation,
    required this.isVerified,
  });

  factory SponsorDetail.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = json;

    if (json.containsKey('sponsor') && json['sponsor'] is Map) {
      data = Map<String, dynamic>.from(json['sponsor'] as Map);
    } else if (json.containsKey('data') && json['data'] is Map) {
      data = Map<String, dynamic>.from(json['data'] as Map);
    }

    final id = (data['associateCode'] ?? data['sponsorId'] ?? data['sponsorCode'] ?? data['loginId'] ?? json['sponsorId'] ?? '').toString();
    final name = (data['sponsorName'] ?? data['name'] ?? data['fullName'] ?? json['sponsorName'] ?? '').toString();
    final desig = (data['designation'] ?? json['designation'] ?? 'Associate').toString();
    final verified = (json['isVerified'] ?? json['success'] ?? true) as bool;

    return SponsorDetail(
      sponsorId: id,
      sponsorName: name,
      designation: formatDesignationDisplay(desig),
      isVerified: verified,
    );
  }

  Map<String, dynamic> toJson() => {
        'sponsorId': sponsorId,
        'sponsorName': sponsorName,
        'designation': designation,
        'isVerified': isVerified,
      };
}

class AssociateRecord {
  final String id;
  final String loginId;
  String firstName;
  String lastName;
  String mobile;
  String city;
  String address;
  String aadhaar;
  String sponsorId;
  String sponsorName;
  String designation;
  String joiningDate;
  String directPercentage;
  String networkBusiness;
  String status; // 'Active', 'Inactive', 'Pending'
  String temporaryPassword; // Temp password if returned by backend API

  AssociateRecord({
    required this.id,
    required this.loginId,
    required this.firstName,
    this.lastName = '',
    required this.mobile,
    this.city = 'N/A',
    required this.address,
    this.aadhaar = '',
    required this.sponsorId,
    required this.sponsorName,
    required this.designation,
    required this.joiningDate,
    this.directPercentage = '5%',
    this.networkBusiness = '₹ 0',
    this.status = 'Active',
    this.temporaryPassword = '',
  });

  String get fullName => lastName.isNotEmpty ? '$firstName $lastName' : firstName;

  factory AssociateRecord.fromJson(Map<String, dynamic> json) {
    final rawName = json['fullName'] as String? ?? json['name'] as String? ?? '';
    String fName = json['firstName'] as String? ?? json['first_name'] as String? ?? '';
    String lName = json['lastName'] as String? ?? json['last_name'] as String? ?? '';

    if (fName.isEmpty && rawName.isNotEmpty) {
      final parts = rawName.trim().split(' ');
      fName = parts.first;
      if (parts.length > 1) {
        lName = parts.sublist(1).join(' ');
      }
    }

    String joining = json['joiningDate'] as String? ?? json['joining_date'] as String? ?? '';
    if (joining.isEmpty && json['createdAt'] != null) {
      final dateStr = json['createdAt'].toString();
      if (dateStr.length >= 10) {
        joining = dateStr.substring(0, 10);
      }
    }

    String cityVal = (json['city'] ?? json['cityName'] ?? json['district'] ?? '').toString();
    if (cityVal.isEmpty && (json['address'] != null || json['fullAddress'] != null)) {
      final addrStr = (json['address'] ?? json['fullAddress'] ?? '').toString();
      final parts = addrStr.split(',');
      if (parts.length > 1) {
        cityVal = parts.last.trim();
      } else if (addrStr.isNotEmpty) {
        cityVal = addrStr.trim();
      }
    }
    if (cityVal.isEmpty) cityVal = 'N/A';

    String rawPass = (json['temporaryPassword'] ?? json['tempPassword'] ?? json['password'] ?? json['plainPassword'] ?? '').toString();
    if (rawPass.startsWith('\$2b\$') || rawPass.startsWith('\$2a\$') || rawPass.length > 50) {
      rawPass = '';
    }

    final assocId = (json['associateId'] ??
            json['associateCode'] ??
            json['loginId'] ??
            json['login_id'] ??
            json['associate_id'] ??
            json['code'] ??
            json['userId'] ??
            '')
        .toString();

    String finalLoginId = assocId;
    if (finalLoginId.isEmpty) {
      final rawId = (json['id'] ?? '').toString();
      if (rawId.isNotEmpty && !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(rawId)) {
        finalLoginId = rawId;
      }
    }

    final rawDesignation = (json['designation'] ?? json['rank'] ?? json['level'] ?? 'Associate').toString();

    return AssociateRecord(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      loginId: finalLoginId,
      firstName: fName,
      lastName: lName,
      mobile: (json['mobile'] ?? json['phone'] ?? json['phoneNumber'] ?? json['mobileNo'] ?? '').toString(),
      city: cityVal,
      address: (json['address'] ?? json['fullAddress'] ?? '').toString(),
      aadhaar: (json['aadhaar'] ?? json['aadhaarNumber'] ?? json['aadharNo'] ?? '').toString(),
      sponsorId: (json['sponsorId'] ?? json['sponsor_id'] ?? json['sponsorCode'] ?? '').toString(),
      sponsorName: (json['sponsorName'] ?? json['sponsor_name'] ?? '').toString(),
      designation: formatDesignationDisplay(rawDesignation),
      joiningDate: joining.isNotEmpty ? joining : 'N/A',
      directPercentage: (json['directPercentage'] ?? json['directComm'] ?? json['direct_percentage'] ?? '5%').toString(),
      networkBusiness: (json['networkBusiness'] ?? json['totalBusiness'] ?? json['business'] ?? '₹ 0').toString(),
      status: (json['status'] ?? 'Active').toString(),
      temporaryPassword: rawPass,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'loginId': loginId,
        'firstName': firstName,
        'lastName': lastName,
        'mobile': mobile,
        'city': city,
        'address': address,
        'aadhaar': aadhaar,
        'sponsorId': sponsorId,
        'sponsorName': sponsorName,
        'designation': designation,
        'joiningDate': joiningDate,
        'directPercentage': directPercentage,
        'networkBusiness': networkBusiness,
        'status': status,
        'temporaryPassword': temporaryPassword,
      };
}
