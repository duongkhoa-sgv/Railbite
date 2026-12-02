namespace Railbite.Application.Trains.Dtos;

public class CreateTrainRequest
{
    public string TrainNumber { get; set; } = string.Empty;
    public string TrainName { get; set; } = string.Empty;
}

public class UpdateTrainRequest
{
    public string TrainNumber { get; set; } = string.Empty;
    public string TrainName { get; set; } = string.Empty;
}

public class CreateTrainStopRequest
{
    public string StationName { get; set; } = string.Empty;
    public int StopOrder { get; set; }
    public DateTime? ArrivalTime { get; set; }
    public DateTime? DepartureTime { get; set; }
    public bool IsDeliveryAvailable { get; set; } = true;
}

public class UpdateTrainStopRequest
{
    public string StationName { get; set; } = string.Empty;
    public int StopOrder { get; set; }
    public DateTime? ArrivalTime { get; set; }
    public DateTime? DepartureTime { get; set; }
    public bool IsDeliveryAvailable { get; set; } = true;
}