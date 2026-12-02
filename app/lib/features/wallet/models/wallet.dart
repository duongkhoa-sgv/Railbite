import '../../../core/utils/currency.dart';

class WalletBalance {
  const WalletBalance({required this.id, required this.balance});

  final String id;
  final num balance;

  factory WalletBalance.fromJson(Map<String, dynamic> json) => WalletBalance(
        id: (json['id'] ?? '').toString(),
        balance: (json['balance'] as num?) ?? 0,
      );

  String get balanceLabel => formatVnd(balance);
}

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.amount,
    required this.type,
    this.description,
    this.createdAt,
  });

  final String id;
  final num amount;
  final String type;
  final String? description;
  final DateTime? createdAt;

  bool get isCredit => type == 'Credit';

  factory WalletTransaction.fromJson(Map<String, dynamic> json) =>
      WalletTransaction(
        id: (json['id'] ?? '').toString(),
        amount: (json['amount'] as num?) ?? 0,
        type: (json['type'] ?? '').toString(),
        description: json['description'] as String?,
        createdAt: _parseUtc(json['createdAt']),
      );

  String get amountLabel => '${isCredit ? '+' : '-'}${formatVnd(amount)}';
  String get createdLabel => _dtLabel(createdAt);
}

class TopUpChallenge {
  const TopUpChallenge({
    required this.challengeId,
    required this.amount,
    this.qrPayload,
    this.expiresAt,
  });

  final String challengeId;
  final num amount;
  final String? qrPayload;
  final DateTime? expiresAt;

  factory TopUpChallenge.fromJson(Map<String, dynamic> json) => TopUpChallenge(
        challengeId: (json['challengeId'] ?? '').toString(),
        amount: (json['amount'] as num?) ?? 0,
        qrPayload: json['qrPayload'] as String?,
        expiresAt: _parseUtc(json['expiresAt']),
      );
}

DateTime? _parseUtc(dynamic value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;
  if (parsed.isUtc) return parsed.toLocal();
  return DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
  ).toLocal();
}

String _dtLabel(DateTime? dt) {
  if (dt == null) return '--/--/---- --:--';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(dt.day)}/${two(dt.month)}/${dt.year} '
      '${two(dt.hour)}:${two(dt.minute)}';
}
