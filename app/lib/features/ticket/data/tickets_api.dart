import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../home/models/train.dart';
import '../models/ticket.dart';

String formatTicketApiError(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
            final msg = data['detail'] ?? data['message'] ?? data['title'];
      if (msg != null && msg.toString().isNotEmpty) {
        return msg.toString();
      }
    }
    if (error.message != null && error.message!.isNotEmpty) {
      return error.message!;
    }
  }
  return error.toString();
}

class TicketsApi {
  TicketsApi({Dio? dio}) : _dio = dio ?? ApiClient.dio;

  final Dio _dio;

  static const String _basePath = '/tickets';

  Future<List<Ticket>> getTickets() async {
    final response = await _dio.get<List<dynamic>>(_basePath);
    final data = response.data ?? const <dynamic>[];
    return data
        .map((item) => Ticket.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Ticket> getTicket(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('$_basePath/$id');
    return Ticket.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Ticket> create({
    required String pnrNumber,
    required String imageUrl,
    required String trainId,
    required String fromStopId,
    required String toStopId,
    required String travelDate,
    String? coach,
    String? seatNumber,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _basePath,
      data: {
        'pnrNumber': pnrNumber,
        'imageUrl': imageUrl,
        'trainId': trainId,
        'fromStopId': fromStopId,
        'toStopId': toStopId,
        'travelDate': travelDate,
        'coach': coach,
        'seatNumber': seatNumber,
      },
    );
    return Ticket.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<Ticket> confirm(String id) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_basePath/$id/confirm',
    );
    return Ticket.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<List<TrainStop>> getStops(String trainId) async {
    final response = await _dio.get<List<dynamic>>('/trains/$trainId/stops');
    final data = response.data ?? const <dynamic>[];
    return data
        .map((item) => TrainStop.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}