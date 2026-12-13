int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is String) return int.parse(value);
  throw FormatException('Expected int-like value, got: $value');
}

class Personnel {
  final int personnelId;
  final String fullName;

  Personnel({required this.personnelId, required this.fullName});

  factory Personnel.fromJson(Map<String, dynamic> json) {
    return Personnel(
      personnelId: _asInt(json['PersonnelID']),
      fullName: json['FullName'] as String,
    );
  }
}
