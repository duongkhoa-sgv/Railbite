using Microsoft.EntityFrameworkCore;
using Railbite.Application.Common.Exceptions;
using Railbite.Application.Trains;
using Railbite.Application.Trains.Dtos;
using Railbite.Domain.Entities;
using Railbite.Infrastructure.Persistence;

namespace Railbite.Infrastructure.Trains;

public class TrainService : ITrainService
{
    private readonly AppDbContext _db;

    public TrainService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<IReadOnlyList<TrainDto>> GetTrainsAsync(CancellationToken ct = default)
    {
        var trains = await _db.Trains
            .AsNoTracking()
            .Include(t => t.Stops)
            .OrderBy(t => t.TrainNumber)
            .ToListAsync(ct);

        return trains.Select(MapTrain).ToList();
    }

    public async Task<TrainDto> GetTrainAsync(Guid id, CancellationToken ct = default)
    {
        var train = await _db.Trains
            .AsNoTracking()
            .Include(t => t.Stops)
            .FirstOrDefaultAsync(t => t.Id == id, ct)
            ?? throw new NotFoundException("Train not found.");

        return MapTrain(train);
    }

    public async Task<TrainDto> CreateTrainAsync(CreateTrainRequest request, CancellationToken ct = default)
    {
        var trainNumber = request.TrainNumber.Trim();
        var trainName = request.TrainName.Trim();

        if (string.IsNullOrWhiteSpace(trainNumber))
            throw new AppValidationException("Train number is required.");

        if (string.IsNullOrWhiteSpace(trainName))
            throw new AppValidationException("Train name is required.");

        var duplicated = await _db.Trains
            .AnyAsync(t => t.TrainNumber == trainNumber, ct);
        if (duplicated)
            throw new ConflictException($"Train number '{trainNumber}' already exists.");

        var train = new Train
        {
            Id = Guid.NewGuid(),
            TrainNumber = trainNumber,
            TrainName = trainName
        };

        _db.Trains.Add(train);
        await _db.SaveChangesAsync(ct);

        return MapTrain(train);
    }

    public async Task<TrainDto> UpdateTrainAsync(Guid id, UpdateTrainRequest request, CancellationToken ct = default)
    {
        var train = await _db.Trains
            .Include(t => t.Stops)
            .FirstOrDefaultAsync(t => t.Id == id, ct)
            ?? throw new NotFoundException("Train not found.");

        var trainNumber = request.TrainNumber.Trim();
        var trainName = request.TrainName.Trim();

        if (string.IsNullOrWhiteSpace(trainNumber))
            throw new AppValidationException("Train number is required.");

        if (string.IsNullOrWhiteSpace(trainName))
            throw new AppValidationException("Train name is required.");

        var duplicated = await _db.Trains
            .AnyAsync(t => t.Id != id && t.TrainNumber == trainNumber, ct);
        if (duplicated)
            throw new ConflictException($"Train number '{trainNumber}' already exists.");

        train.TrainNumber = trainNumber;
        train.TrainName = trainName;

        await _db.SaveChangesAsync(ct);

        return MapTrain(train);
    }

    public async Task DeleteTrainAsync(Guid id, CancellationToken ct = default)
    {
        var train = await _db.Trains
            .Include(t => t.Stops)
            .Include(t => t.Tickets)
            .FirstOrDefaultAsync(t => t.Id == id, ct)
            ?? throw new NotFoundException("Train not found.");

        if (train.Tickets.Count > 0)
            throw new ConflictException("Cannot delete train because tickets are associated with it.");

        if (train.Stops.Count > 0)
            _db.TrainStops.RemoveRange(train.Stops);

        _db.Trains.Remove(train);
        await _db.SaveChangesAsync(ct);
    }

    public async Task<IReadOnlyList<TrainStopDto>> GetStopsAsync(Guid trainId, CancellationToken ct = default)
    {
        var exists = await _db.Trains.AnyAsync(t => t.Id == trainId, ct);
        if (!exists)
        {
            throw new NotFoundException("Train not found.");
        }

        var stops = await _db.TrainStops
            .AsNoTracking()
            .Where(s => s.TrainId == trainId)
            .OrderBy(s => s.StopOrder)
            .ToListAsync(ct);

        return stops.Select(MapStop).ToList();
    }

    public async Task<TrainStopDto> AddStopAsync(Guid trainId, CreateTrainStopRequest request, CancellationToken ct = default)
    {
        var exists = await _db.Trains.AnyAsync(t => t.Id == trainId, ct);
        if (!exists)
            throw new NotFoundException("Train not found.");

        var stationName = request.StationName.Trim();
        if (string.IsNullOrWhiteSpace(stationName))
            throw new AppValidationException("Station name is required.");

        if (request.StopOrder <= 0)
            throw new AppValidationException("Stop order must be greater than 0.");

        var duplicateOrder = await _db.TrainStops
            .AnyAsync(s => s.TrainId == trainId && s.StopOrder == request.StopOrder, ct);
        if (duplicateOrder)
            throw new ConflictException($"Stop order {request.StopOrder} already exists for this train.");

        EnsureNotPast(request.ArrivalTime, "Giờ dừng");
        EnsureNotPast(request.DepartureTime, "Giờ xuất phát");

        var stop = new TrainStop
        {
            Id = Guid.NewGuid(),
            TrainId = trainId,
            StationName = stationName,
            StopOrder = request.StopOrder,
            ArrivalTime = request.ArrivalTime,
            DepartureTime = request.DepartureTime,
            IsDeliveryAvailable = request.IsDeliveryAvailable
        };

        _db.TrainStops.Add(stop);
        await _db.SaveChangesAsync(ct);

        return MapStop(stop);
    }

    public async Task<TrainStopDto> UpdateStopAsync(
        Guid trainId, Guid stopId, UpdateTrainStopRequest request, CancellationToken ct = default)
    {
        var stop = await _db.TrainStops
            .FirstOrDefaultAsync(s => s.TrainId == trainId && s.Id == stopId, ct)
            ?? throw new NotFoundException("Train stop not found.");

        var stationName = request.StationName.Trim();
        if (string.IsNullOrWhiteSpace(stationName))
            throw new AppValidationException("Station name is required.");

        if (request.StopOrder <= 0)
            throw new AppValidationException("Stop order must be greater than 0.");

        var duplicateOrder = await _db.TrainStops
            .AnyAsync(s => s.TrainId == trainId && s.Id != stopId && s.StopOrder == request.StopOrder, ct);
        if (duplicateOrder)
            throw new ConflictException($"Stop order {request.StopOrder} already exists for this train.");

        if (request.ArrivalTime != stop.ArrivalTime)
            EnsureNotPast(request.ArrivalTime, "Giờ dừng");
        if (request.DepartureTime != stop.DepartureTime)
            EnsureNotPast(request.DepartureTime, "Giờ xuất phát");

        stop.StationName = stationName;
        stop.StopOrder = request.StopOrder;
        stop.ArrivalTime = request.ArrivalTime;
        stop.DepartureTime = request.DepartureTime;
        stop.IsDeliveryAvailable = request.IsDeliveryAvailable;

        await _db.SaveChangesAsync(ct);

        return MapStop(stop);
    }

    public async Task DeleteStopAsync(Guid trainId, Guid stopId, CancellationToken ct = default)
    {
        var stop = await _db.TrainStops
            .FirstOrDefaultAsync(s => s.TrainId == trainId && s.Id == stopId, ct)
            ?? throw new NotFoundException("Train stop not found.");

        _db.TrainStops.Remove(stop);
        await _db.SaveChangesAsync(ct);
    }

    public async Task<IReadOnlyList<AvailabilityDto>> GetAvailabilityAsync(Guid trainId, CancellationToken ct = default)
    {
        var train = await _db.Trains
            .AsNoTracking()
            .Include(t => t.Stops)
            .FirstOrDefaultAsync(t => t.Id == trainId, ct)
            ?? throw new NotFoundException("Train not found.");

        return train.Stops
            .OrderBy(s => s.StopOrder)
            .Select(s => MapAvailability(train, s))
            .ToList();
    }

    public async Task<AvailabilityDto> GetAvailabilityAsync(Guid trainId, Guid stopId, CancellationToken ct = default)
    {
        var train = await _db.Trains
            .AsNoTracking()
            .Include(t => t.Stops)
            .FirstOrDefaultAsync(t => t.Id == trainId, ct)
            ?? throw new NotFoundException("Train not found.");

        var stop = train.Stops.FirstOrDefault(s => s.Id == stopId)
            ?? throw new NotFoundException("Train stop not found.");

        return MapAvailability(train, stop);
    }

    private static void EnsureNotPast(DateTime? value, string field)
    {
        if (value.HasValue && value.Value < DateTime.Now)
            throw new AppValidationException($"{field} không được ở quá khứ.");
    }

    private static TrainDto MapTrain(Train train) => new()
    {
        Id = train.Id,
        TrainNumber = train.TrainNumber,
        TrainName = train.TrainName,
        Stops = train.Stops
            .OrderBy(s => s.StopOrder)
            .Select(MapStop)
            .ToList()
    };

    private static TrainStopDto MapStop(TrainStop stop) => new()
    {
        Id = stop.Id,
        StationName = stop.StationName,
        StopOrder = stop.StopOrder,
        ArrivalTime = stop.ArrivalTime,
        DepartureTime = stop.DepartureTime,
        IsDeliveryAvailable = stop.IsDeliveryAvailable
    };

    private static AvailabilityDto MapAvailability(Train train, TrainStop stop) => new()
    {
        TrainId = train.Id,
        TrainNumber = train.TrainNumber,
        TrainName = train.TrainName,
        StopId = stop.Id,
        StationName = stop.StationName,
        StopOrder = stop.StopOrder,
        ArrivalTime = stop.ArrivalTime,
        DepartureTime = stop.DepartureTime,
        IsDeliveryAvailable = stop.IsDeliveryAvailable
    };
}