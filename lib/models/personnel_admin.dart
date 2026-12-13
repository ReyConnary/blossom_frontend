int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is String) return int.parse(value);
  throw FormatException('Expected int-like value, got: $value');
}

int? _asIntOrNull(dynamic value) {
  if (value == null) return null;
  return _asInt(value);
}

bool _asBool(dynamic value) {
  if (value is bool) return value;
  if (value is int) return value == 1;
  if (value is String) return value == '1' || value.toLowerCase() == 'true';
  return false;
}

class PersonnelAdmin {
  final int personnelId;
  final int? supervisorId;
  final int clearanceId;
  final String clearanceName;
  final String fullName;
  final String? phoneNo;
  final String email;
  final String dateJoined;
  final String? dateLeave;
  final bool isActive;
  final String? picture;

  PersonnelAdmin({
    required this.personnelId,
    this.supervisorId,
    required this.clearanceId,
    required this.clearanceName,
    required this.fullName,
    this.phoneNo,
    required this.email,
    required this.dateJoined,
    this.dateLeave,
    required this.isActive,
    this.picture,
  });

  factory PersonnelAdmin.fromJson(Map<String, dynamic> json) {
    return PersonnelAdmin(
      personnelId: _asInt(json['PersonnelID']),
      supervisorId: _asIntOrNull(json['SupervisorID']),
      clearanceId: _asInt(json['ClearanceID']),
      clearanceName: json['ClearanceName'] as String? ?? '-',
      fullName: json['FullName'] as String,
      phoneNo: json['PhoneNo'] as String?,
      email: json['Email'] as String,
      dateJoined: json['DateJoined'] as String,
      dateLeave: json['DateLeave'] as String?,
      isActive: _asBool(json['IsActive']),
      picture: json['Picture'] as String?,
    );
  }
}

class Clearance {
  final int clearanceId;
  final String clearanceName;
  final int clearanceRank;

  Clearance({
    required this.clearanceId,
    required this.clearanceName,
    required this.clearanceRank,
  });

  factory Clearance.fromJson(Map<String, dynamic> json) {
    return Clearance(
      clearanceId: _asInt(json['ClearanceID']),
      clearanceName: json['ClearanceName'] as String,
      clearanceRank: _asInt(json['ClearanceRank']),
    );
  }
}
