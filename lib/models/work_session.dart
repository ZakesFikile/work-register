class WorkSession {
  const WorkSession({
    required this.id,
    required this.clockIn,
    this.clockOut,
    this.note,
    this.latitude,
    this.longitude,
  });

  final int id;
  final DateTime clockIn;
  final DateTime? clockOut;
  final String? note;
  final double? latitude;
  final double? longitude;

  bool get isOpen => clockOut == null;

  Duration? get workedDuration {
    if (clockOut == null) {
      return null;
    }
    return clockOut!.difference(clockIn);
  }

  WorkSession copyWith({
    int? id,
    DateTime? clockIn,
    DateTime? clockOut,
    String? note,
    double? latitude,
    double? longitude,
  }) {
    return WorkSession(
      id: id ?? this.id,
      clockIn: clockIn ?? this.clockIn,
      clockOut: clockOut ?? this.clockOut,
      note: note ?? this.note,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  factory WorkSession.fromMap(Map<String, Object?> map) {
    return WorkSession(
      id: map['id'] as int,
      clockIn: DateTime.parse(map['clock_in'] as String),
      clockOut: map['clock_out'] == null
          ? null
          : DateTime.parse(map['clock_out'] as String),
      note: map['note'] as String?,
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'clock_in': clockIn.toIso8601String(),
      'clock_out': clockOut?.toIso8601String(),
      'note': note,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
