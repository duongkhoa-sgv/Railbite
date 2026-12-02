class TrainModel {
  final String id;
  final String trainNumber;
  final String trainName;

  TrainModel({
    required this.id,
    required this.trainNumber,
    required this.trainName,
  });

  factory TrainModel.fromJson(Map<String, dynamic> json) {
    return TrainModel(
      id: (json['id'] ?? '').toString(),
      trainNumber: (json['trainNumber'] ?? json['number'] ?? '').toString(),
      trainName: (json['trainName'] ?? json['name'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'trainNumber': trainNumber,
        'trainName': trainName,
      };
}

class TrainStopModel {
  final String id;
  final String trainId;
  final String stationName;
  final int stopOrder;
  final String? arrivalTime;
  final String? departureTime;
  final bool isDeliveryAvailable;

  TrainStopModel({
    required this.id,
    required this.trainId,
    required this.stationName,
    required this.stopOrder,
    this.arrivalTime,
    this.departureTime,
    this.isDeliveryAvailable = false,
  });

  factory TrainStopModel.fromJson(Map<String, dynamic> json,
          {required String trainId}) =>
      TrainStopModel(
        id: (json['id'] ?? '').toString(),
        trainId: trainId,
        stationName: (json['stationName'] ?? json['name'] ?? '').toString(),
        stopOrder: _toInt(json['stopOrder'] ?? json['order']),
        arrivalTime: json['arrivalTime'] as String?,
        departureTime: json['departureTime'] as String?,
        isDeliveryAvailable: json['isDeliveryAvailable'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'stationName': stationName,
        'stopOrder': stopOrder,
        'arrivalTime': arrivalTime,
        'departureTime': departureTime,
        'isDeliveryAvailable': isDeliveryAvailable,
      };

  String get arrivalLabel => _dtLabel(arrivalTime);
  String get departureLabel => _dtLabel(departureTime);
}

/// ISO "2026-12-02T06:00:00" → "02/12/2026 06:00".
String _dtLabel(String? iso) {
  if (iso == null || iso.length < 16 || !iso.contains('T')) {
    return '--/--/---- --:--';
  }
  final date = iso.substring(0, 10);
  final time = iso.substring(11, 16);
  return '${date.substring(8, 10)}/${date.substring(5, 7)}/'
      '${date.substring(0, 4)} $time';
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}
