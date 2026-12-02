using System.Collections.Concurrent;

namespace Railbite.Infrastructure.CartWallet;

public sealed class TopUpChallengeStore
{
    public sealed record Challenge(
        Guid Id,
        Guid PassengerId,
        decimal Amount,
        DateTime ExpiresAt,
        bool Consumed);

    private static readonly TimeSpan Lifetime = TimeSpan.FromMinutes(5);

    private readonly ConcurrentDictionary<Guid, Challenge> _items = new();

    public Challenge Create(Guid passengerId, decimal amount)
    {
        Cleanup();
        var challenge = new Challenge(
            Guid.NewGuid(),
            passengerId,
            amount,
            DateTime.UtcNow.Add(Lifetime),
            false);
        _items[challenge.Id] = challenge;
        return challenge;
    }

    public Challenge? Find(Guid id)
    {
        if (!_items.TryGetValue(id, out var challenge)) return null;
        if (challenge.Consumed || challenge.ExpiresAt <= DateTime.UtcNow) return null;
        return challenge;
    }

    public void Consume(Guid id)
    {
        if (_items.TryGetValue(id, out var challenge))
        {
            _items[id] = challenge with { Consumed = true };
        }
    }

    private void Cleanup()
    {
        var now = DateTime.UtcNow;
        foreach (var pair in _items)
        {
            if (pair.Value.Consumed || pair.Value.ExpiresAt <= now)
            {
                _items.TryRemove(pair.Key, out _);
            }
        }
    }
}
