import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fieldvisit/app/providers.dart';
import 'package:fieldvisit/app/visits_controller.dart';
import 'package:fieldvisit/domain/entities/visit.dart';
import 'package:fieldvisit/domain/repositories/visit_repository.dart';

void main() {
  group('visit upload', () {
    test(
      'automatically calls the API and marks a successful upload synced',
      () async {
        final repository = _FakeVisitRepository();
        final container = _createContainer(repository);
        addTearDown(container.dispose);
        container.read(visitsProvider);

        await container
            .read(visitsProvider.notifier)
            .add(
              shopName: 'Corner shop',
              outcome: 'Order placed',
              note: 'Restock next week',
            );
        await pumpEventQueue();

        final saved = container.read(visitsProvider).single;
        expect(repository.uploadAttempts, 1);
        expect(repository.idempotencyKeys.single, saved.idempotencyKey);
        expect(saved.syncStatus, SyncStatus.synced);
      },
    );

    test('keeps the visit failed when the automatic upload fails', () async {
      final repository = _FakeVisitRepository(failures: [_temporaryError()]);
      final container = _createContainer(repository);
      addTearDown(container.dispose);
      container.read(visitsProvider);

      await container
          .read(visitsProvider.notifier)
          .add(shopName: 'Corner shop', outcome: 'Order placed', note: '');
      await pumpEventQueue();
      await pumpEventQueue();

      final failed = container.read(visitsProvider).single;
      expect(repository.uploadAttempts, 1);
      expect(failed.syncStatus, SyncStatus.failed);
      expect(failed.attemptCount, 1);
      expect(failed.nextRetryAt, isNotNull);
    });

    test(
      'a client error is not retried automatically on reconnection',
      () async {
        final changes = StreamController<List<ConnectivityResult>>.broadcast(
          sync: true,
        );
        addTearDown(changes.close);
        var current = [ConnectivityResult.wifi];
        final repository = _FakeVisitRepository(
          visits: [_visit()],
          failures: [_clientError(422)],
        );
        final container = _createContainer(
          repository,
          connectivityChanges: changes.stream,
          checkConnectivity: () async => current,
        );
        addTearDown(container.dispose);
        container.read(visitsProvider);
        await pumpEventQueue();

        expect(repository.uploadAttempts, 1);
        expect(
          container.read(visitsProvider).single.syncStatus,
          SyncStatus.failed,
        );

        current = [ConnectivityResult.none];
        changes.add(current);
        current = [ConnectivityResult.mobile];
        changes.add(current);
        await pumpEventQueue();

        expect(repository.uploadAttempts, 1);
        expect(
          container.read(visitsProvider).single.syncStatus,
          SyncStatus.failed,
        );
      },
    );
  });

  group('connectivity changes', () {
    test(
      'does not sync offline; retries on reconnect and updates success state',
      () async {
        final changes = StreamController<List<ConnectivityResult>>.broadcast(
          sync: true,
        );
        addTearDown(changes.close);
        var current = [ConnectivityResult.none];
        final repository = _FakeVisitRepository(
          visits: [_visit()],
          failures: [_temporaryError()],
        );
        final container = _createContainer(
          repository,
          connectivityChanges: changes.stream,
          checkConnectivity: () async => current,
        );
        addTearDown(container.dispose);
        container.read(visitsProvider);
        await pumpEventQueue();

        expect(repository.uploadAttempts, 0);
        changes.add([ConnectivityResult.none]);
        await pumpEventQueue();
        expect(repository.uploadAttempts, 0);

        current = [ConnectivityResult.mobile];
        changes.add(current);
        await pumpEventQueue();
        expect(repository.uploadAttempts, 1);
        expect(
          container.read(visitsProvider).single.syncStatus,
          SyncStatus.failed,
        );

        current = [ConnectivityResult.none];
        changes.add(current);
        current = [ConnectivityResult.wifi];
        changes.add(current);
        await pumpEventQueue();

        final synced = container.read(visitsProvider).single;
        expect(repository.uploadAttempts, 2);
        expect(synced.syncStatus, SyncStatus.synced);
        expect(synced.attemptCount, 1);
        expect(repository.idempotencyKeys.toSet(), {synced.idempotencyKey});
      },
    );

    test(
      'leaves a failed upload failed until another explicit retry trigger',
      () async {
        final changes = StreamController<List<ConnectivityResult>>.broadcast(
          sync: true,
        );
        addTearDown(changes.close);
        var current = [ConnectivityResult.none];
        final repository = _FakeVisitRepository(
          visits: [_visit()],
          failures: [_temporaryError(), _temporaryError()],
        );
        final container = _createContainer(
          repository,
          connectivityChanges: changes.stream,
          checkConnectivity: () async => current,
        );
        addTearDown(container.dispose);
        container.read(visitsProvider);
        await pumpEventQueue();

        current = [ConnectivityResult.mobile];
        changes.add(current);
        await pumpEventQueue();
        expect(repository.uploadAttempts, 1);
        expect(
          container.read(visitsProvider).single.syncStatus,
          SyncStatus.failed,
        );

        // A change between two online transports does not trigger a retry.
        current = [ConnectivityResult.wifi];
        changes.add(current);
        await pumpEventQueue();
        expect(repository.uploadAttempts, 1);

        // Going offline and coming back online triggers one new attempt.
        current = [ConnectivityResult.none];
        changes.add(current);
        current = [ConnectivityResult.wifi];
        changes.add(current);
        await pumpEventQueue();
        expect(repository.uploadAttempts, 2);
        expect(
          container.read(visitsProvider).single.syncStatus,
          SyncStatus.failed,
        );
      },
    );

    test(
      'does not start a duplicate upload while a sync is in progress',
      () async {
        final changes = StreamController<List<ConnectivityResult>>.broadcast(
          sync: true,
        );
        addTearDown(changes.close);
        final uploadGate = Completer<void>();
        var current = [ConnectivityResult.none];
        final repository = _FakeVisitRepository(
          visits: [_visit()],
          uploadGate: uploadGate,
        );
        final container = _createContainer(
          repository,
          connectivityChanges: changes.stream,
          checkConnectivity: () async => current,
        );
        addTearDown(container.dispose);
        container.read(visitsProvider);
        await pumpEventQueue();

        current = [ConnectivityResult.mobile];
        changes.add(current);
        await pumpEventQueue();
        expect(repository.uploadAttempts, 1);

        current = [ConnectivityResult.none];
        changes.add(current);
        current = [ConnectivityResult.wifi];
        changes.add(current);
        await pumpEventQueue();
        expect(repository.uploadAttempts, 1);

        uploadGate.complete();
        await pumpEventQueue();
        expect(
          container.read(visitsProvider).single.syncStatus,
          SyncStatus.synced,
        );
        expect(repository.uploadAttempts, 1);
      },
    );
  });
}

ProviderContainer _createContainer(
  _FakeVisitRepository repository, {
  Stream<List<ConnectivityResult>> connectivityChanges =
      const Stream<List<ConnectivityResult>>.empty(),
  Future<List<ConnectivityResult>> Function()? checkConnectivity,
}) {
  final check = checkConnectivity ?? () async => [ConnectivityResult.wifi];

  return ProviderContainer(
    overrides: [
      visitRepositoryProvider.overrideWithValue(repository),
      connectivityChangesProvider.overrideWith((ref) => connectivityChanges),
      connectivityCheckProvider.overrideWith((ref) => check),
    ],
  );
}

Visit _visit() => Visit(
  id: 'visit-1',
  shopName: 'Corner shop',
  outcome: 'Order placed',
  note: '',
  createdAt: DateTime(2026, 12, 17),
  idempotencyKey: 'idempotency-1',
);

DioException _temporaryError() => DioException.connectionTimeout(
  timeout: const Duration(seconds: 1),
  requestOptions: RequestOptions(path: '/visits'),
);

DioException _clientError(int statusCode) {
  final requestOptions = RequestOptions(path: '/visits');
  return DioException.badResponse(
    statusCode: statusCode,
    requestOptions: requestOptions,
    response: Response<dynamic>(
      requestOptions: requestOptions,
      statusCode: statusCode,
    ),
  );
}

class _FakeVisitRepository implements VisitRepository {
  _FakeVisitRepository({
    List<Visit> visits = const [],
    this.failures = const [],
    this.uploadGate,
  }) : _visits = {for (final visit in visits) visit.id: visit};

  final Map<String, Visit> _visits;
  final List<Object> failures;
  final Completer<void>? uploadGate;
  final idempotencyKeys = <String>[];
  int uploadAttempts = 0;

  @override
  List<Visit> getVisits() => _visits.values.toList();

  @override
  Future<void> saveVisit(Visit visit) async {
    _visits[visit.id] = visit;
  }

  @override
  Future<void> upload(Visit visit) async {
    uploadAttempts++;
    idempotencyKeys.add(visit.idempotencyKey);
    await uploadGate?.future;
    if (failures.isNotEmpty) throw failures.removeAt(0);
  }

  @override
  Future<String?> savePhoto(String sourcePath) async => null;
}
