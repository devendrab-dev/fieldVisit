/// A shop visit saved on the device and queued for synchronization.
class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    required this.idempotencyKey,
    this.photoPath,
    this.syncStatus = SyncStatus.pending,
    this.attemptCount = 0,
    this.nextRetryAt,
  });

  final String id;
  final String shopName;
  final String outcome;
  final String note;
  final DateTime createdAt;
  final String idempotencyKey;
  final String? photoPath;
  final SyncStatus syncStatus;
  final int attemptCount;
  final DateTime? nextRetryAt;

  Visit copyWith({
    SyncStatus? syncStatus,
    int? attemptCount,
    DateTime? nextRetryAt,
    bool clearNextRetryAt = false,
  }) => Visit(
    id: id,
    shopName: shopName,
    outcome: outcome,
    note: note,
    createdAt: createdAt,
    idempotencyKey: idempotencyKey,
    photoPath: photoPath,
    syncStatus: syncStatus ?? this.syncStatus,
    attemptCount: attemptCount ?? this.attemptCount,
    nextRetryAt: clearNextRetryAt ? null : nextRetryAt ?? this.nextRetryAt,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'shopName': shopName,
    'outcome': outcome,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
    'idempotencyKey': idempotencyKey,
    'photoPath': photoPath,
    'syncStatus': syncStatus.name,
    'attemptCount': attemptCount,
    'nextRetryAt': nextRetryAt?.toIso8601String(),
  };

  factory Visit.fromMap(Map<dynamic, dynamic> map) {
    DateTime parseDate(Object? value, DateTime fallback) =>
        DateTime.tryParse(value?.toString() ?? '') ?? fallback;
    final rawStatus = map['syncStatus']?.toString();
    return Visit(
      id: map['id']?.toString() ?? '',
      shopName: map['shopName']?.toString() ?? 'Unknown shop',
      outcome: map['outcome']?.toString() ?? 'Visited',
      note: map['note']?.toString() ?? '',
      createdAt: parseDate(map['createdAt'], DateTime.now()),
      idempotencyKey:
          map['idempotencyKey']?.toString() ?? map['id']?.toString() ?? '',
      photoPath: map['photoPath']?.toString(),
      syncStatus: SyncStatus.values.firstWhere(
        (status) => status.name == rawStatus,
        orElse: () => SyncStatus.pending,
      ),
      attemptCount: int.tryParse(map['attemptCount']?.toString() ?? '') ?? 0,
      nextRetryAt: map['nextRetryAt'] == null
          ? null
          : DateTime.tryParse(map['nextRetryAt'].toString()),
    );
  }
}

enum SyncStatus { pending, syncing, synced, failed }
