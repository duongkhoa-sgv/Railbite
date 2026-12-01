class TrainModel {
  final int id;
  final String trainNumber;
  final String trainName;

  TrainModel({
    required this.id,
    required this.trainNumber,
    required this.trainName,
  });

  factory TrainModel.fromJson(Map<String, dynamic> json) {
    return TrainModel(
      id: _toInt(json['id'] ?? json['trainId']),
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
  final int id;
  final int trainId;
  final String stationName;
  final int stopOrder;

  TrainStopModel({
    required this.id,
    required this.trainId,
    required this.stationName,
    required this.stopOrder,
  });

  factory TrainStopModel.fromJson(Map<String, dynamic> json) {
    return TrainStopModel(
      id: _toInt(json['id'] ?? json['stopId']),
      trainId: _toInt(json['trainId']),
      stationName: (json['stationName'] ?? json['name'] ?? '').toString(),
      stopOrder: _toInt(json['stopOrder'] ?? json['order']),
    );
  }

  Map<String, dynamic> toJson() => {
        'trainId': trainId,
        'stationName': stationName,
        'stopOrder': stopOrder,
      };
}

class DeliveryPersonModel {
  final int id;
  final String fullName;
  final String phone;
  final String vehicleInfo;
  final bool isAvailable;

  DeliveryPersonModel({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.vehicleInfo,
    required this.isAvailable,
  });

  factory DeliveryPersonModel.fromJson(Map<String, dynamic> json) {
    return DeliveryPersonModel(
      id: _toInt(json['id'] ?? json['deliveryPersonId'] ?? json['userId']),
      fullName: (json['fullName'] ?? json['name'] ?? '').toString(),
      phone: (json['phone'] ?? json['phoneNumber'] ?? '').toString(),
      vehicleInfo: (json['vehicleInfo'] ?? json['vehicle'] ?? '').toString(),
      isAvailable: (json['isAvailable'] ?? json['availability'] ?? true) == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'phone': phone,
        'vehicleInfo': vehicleInfo,
        'isAvailable': isAvailable,
      };
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}