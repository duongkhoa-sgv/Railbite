using Microsoft.AspNetCore.Mvc;
using Railbite.Application.Trains;
using Railbite.Application.Trains.Dtos;

namespace Railbite.Api.Controllers;

[ApiController]
[Route("api/v1")]
public class TrainsController : ControllerBase
{
    private readonly ITrainService _trains;

    public TrainsController(ITrainService trains)
    {
        _trains = trains;
    }

    [HttpGet("trains")]
    public async Task<ActionResult<IReadOnlyList<TrainDto>>> GetTrains(CancellationToken ct)
    {
        return Ok(await _trains.GetTrainsAsync(ct));
    }

    [HttpGet("trains/{id:guid}")]
    public async Task<ActionResult<TrainDto>> GetTrain(Guid id, CancellationToken ct)
    {
        return Ok(await _trains.GetTrainAsync(id, ct));
    }

    [HttpPost("trains")]
    public async Task<ActionResult<TrainDto>> CreateTrain(
        [FromBody] CreateTrainRequest request, CancellationToken ct)
    {
        var created = await _trains.CreateTrainAsync(request, ct);
        return CreatedAtAction(nameof(GetTrain), new { id = created.Id }, created);
    }

    [HttpPut("trains/{id:guid}")]
    public async Task<ActionResult<TrainDto>> UpdateTrain(
        Guid id, [FromBody] UpdateTrainRequest request, CancellationToken ct)
    {
        return Ok(await _trains.UpdateTrainAsync(id, request, ct));
    }

    [HttpDelete("trains/{id:guid}")]
    public async Task<IActionResult> DeleteTrain(Guid id, CancellationToken ct)
    {
        await _trains.DeleteTrainAsync(id, ct);
        return NoContent();
    }

    [HttpGet("trains/{id:guid}/stops")]
    public async Task<ActionResult<IReadOnlyList<TrainStopDto>>> GetStops(Guid id, CancellationToken ct)
    {
        return Ok(await _trains.GetStopsAsync(id, ct));
    }

    [HttpPost("trains/{id:guid}/stops")]
    public async Task<ActionResult<TrainStopDto>> AddStop(
        Guid id, [FromBody] CreateTrainStopRequest request, CancellationToken ct)
    {
        var created = await _trains.AddStopAsync(id, request, ct);
        return StatusCode(StatusCodes.Status201Created, created);
    }

    [HttpPut("trains/{id:guid}/stops/{stopId:guid}")]
    public async Task<ActionResult<TrainStopDto>> UpdateStop(
        Guid id, Guid stopId, [FromBody] UpdateTrainStopRequest request, CancellationToken ct)
    {
        return Ok(await _trains.UpdateStopAsync(id, stopId, request, ct));
    }

    [HttpDelete("trains/{id:guid}/stops/{stopId:guid}")]
    public async Task<IActionResult> DeleteStop(Guid id, Guid stopId, CancellationToken ct)
    {
        await _trains.DeleteStopAsync(id, stopId, ct);
        return NoContent();
    }

    [HttpGet("availability")]
    public async Task<ActionResult<IReadOnlyList<AvailabilityDto>>> GetAvailability(
        [FromQuery] Guid trainId, CancellationToken ct)
    {
        return Ok(await _trains.GetAvailabilityAsync(trainId, ct));
    }

    [HttpGet("availability/{trainId:guid}/{stopId:guid}")]
    public async Task<ActionResult<AvailabilityDto>> GetAvailabilityForStop(
        Guid trainId, Guid stopId, CancellationToken ct)
    {
        return Ok(await _trains.GetAvailabilityAsync(trainId, stopId, ct));
    }
}