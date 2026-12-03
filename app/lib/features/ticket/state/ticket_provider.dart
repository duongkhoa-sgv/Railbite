import 'package:flutter/foundation.dart';

import '../../home/data/trains_api.dart';
import '../../home/models/train.dart';
import '../data/tickets_api.dart';
import '../models/ticket.dart';

class TicketProvider extends ChangeNotifier {
  TicketProvider({TicketsApi? ticketsApi, TrainsApi? trainsApi})
      : _ticketsApi = ticketsApi ?? TicketsApi(),
        _trainsApi = trainsApi ?? TrainsApi();

  final TicketsApi _ticketsApi;
  final TrainsApi _trainsApi;

  bool isLoading = false;
  String? errorMessage;
  List<Ticket> tickets = const <Ticket>[];
  List<Train> trains = const <Train>[];
  List<TrainStop> stops = const <TrainStop>[];

  Future<void> loadTickets() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      tickets = await _ticketsApi.getTickets();
    } catch (e) {
      errorMessage = formatTicketApiError(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadTrains() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      trains = await _trainsApi.getTrains();
    } catch (e) {
      errorMessage = formatTicketApiError(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadStops(String trainId) async {
    isLoading = true;
    errorMessage = null;
    stops = const <TrainStop>[];
    notifyListeners();

    try {
      final list = await _ticketsApi.getStops(trainId);
      list.sort((a, b) => a.stopOrder.compareTo(b.stopOrder));
      stops = list;
    } catch (e) {
      errorMessage = formatTicketApiError(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<Ticket?> createTicket({
    required String pnrNumber,
    required String imageUrl,
    required String trainId,
    required String fromStopId,
    required String toStopId,
    required String travelDate,
    String? coach,
    String? seatNumber,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final created = await _ticketsApi.create(
        pnrNumber: pnrNumber.trim(),
        imageUrl: imageUrl.trim(),
        trainId: trainId,
        fromStopId: fromStopId,
        toStopId: toStopId,
        travelDate: travelDate,
        coach: (coach == null || coach.trim().isEmpty) ? null : coach.trim(),
        seatNumber: (seatNumber == null || seatNumber.trim().isEmpty)
            ? null
            : seatNumber.trim(),
      );
      tickets = <Ticket>[created, ...tickets];
      return created;
    } catch (e) {
      errorMessage = formatTicketApiError(e);
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> confirmTicket(String id) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final updated = await _ticketsApi.confirm(id);
      tickets = tickets
          .map((t) => t.id == id ? updated : t)
          .toList(growable: false);
      return true;
    } catch (e) {
      errorMessage = formatTicketApiError(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}