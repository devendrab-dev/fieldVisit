import 'package:flutter_test/flutter_test.dart';
import 'package:fieldvisit/domain/entities/visit.dart';

void main() {
  test('older visit records use safe defaults', () {
    final visit = Visit.fromMap({'id': 'legacy-1', 'shopName': 'Corner Shop'});

    expect(visit.shopName, 'Corner Shop');
    expect(visit.outcome, 'Visited');
    expect(visit.note, isEmpty);
    expect(visit.syncStatus, SyncStatus.pending);
    expect(visit.attemptCount, 0);
    expect(visit.idempotencyKey, 'legacy-1');
  });
}
