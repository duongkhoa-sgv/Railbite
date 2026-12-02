class Ticket {
  const Ticket({
    required this.id,
    required this.pnrNumber,
    required this.trainId,
    required this.trainNumber,
    required this.trainName,
    required this.fromStopId,
    required this.fromStation,
    required this.toStopId,
    required this.toStation,
    required this.travelDate,
    required this.isConfirmed,
    required this.createdAt,
    this.imageUrl,
    this.coach,
    this.seatNumber,
  });

  final String id;
  final String pnrNumber;
  final String? imageUrl;
  final String trainId;
  final String trainNumber;
  final String trainName;
  final String fromStopId;
  final String fromStation;
  final String toStopId;
  final String toStation;
  final String? coach;
  final String? seatNumber;
  final String travelDate;
  final bool isConfirmed;
  final String createdAt;

  factory Ticket.fromJson(Map<String, dynamic> json) {
    return Ticket(
      id: json['id'] as String? ?? '',
      pnrNumber: json['pnrNumber'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      trainId: json['trainId'] as String? ?? '',
      trainNumber: json['trainNumber'] as String? ?? '',
      trainName: json['trainName'] as String? ?? '',
      fromStopId: json['fromStopId'] as String? ?? '',
      fromStation: json['fromStation'] as String? ?? '',
      toStopId: json['toStopId'] as String? ?? '',
      toStation: json['toStation'] as String? ?? '',
      coach: json['coach'] as String?,
      seatNumber: json['seatNumber'] as String?,
      travelDate: json['travelDate'] as String? ?? '',
      isConfirmed: json['isConfirmed'] as bool? ?? false,
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  String get routeLabel => '$fromStation -> $toStation';
}