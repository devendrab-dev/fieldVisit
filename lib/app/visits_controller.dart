import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'providers.dart';
import '../domain/entities/visit.dart';

final visitsProvider = NotifierProvider<VisitsController, List<Visit>>(
  VisitsController.new,
);
final todayVisitsProvider = Provider<List<Visit>>((ref) {
  final visits = ref.watch(visitsProvider);
  final now = DateTime.now();
  final startOfToday = DateTime(now.year, now.month, now.day);
  final startOfTomorrow = DateTime(now.year, now.month, now.day + 1);

  return visits
      .where(
        (visit) =>
            !visit.createdAt.isBefore(startOfToday) &&
            visit.createdAt.isBefore(startOfTomorrow),
      )
      .toList(growable: false);
});
final submissionProvider = NotifierProvider<SubmissionController, bool>(
  SubmissionController.new,
);

class SubmissionController extends Notifier<bool> {
  @override
  bool build() => false;

  void setSubmitting(bool value) => state = value;
}

class VisitsController extends Notifier<List<Visit>> {
  static const _maxConcurrentUploads = 3;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  final Set<String> _inFlight = {};
  bool? _isOnline;

  @override
  List<Visit> build() {
    ref.onDispose(() {
      _connectivitySubscription?.cancel();
    });
    _connectivitySubscription = ref.read(connectivityChangesProvider).listen((
      results,
    ) {
      final wasOnline = _isOnline;
      _isOnline = results.any((result) => result != ConnectivityResult.none);
      if (_isOnline == true && wasOnline == false) {
        syncPending();
      }
    });
    final visits = ref.read(visitRepositoryProvider).getVisits();
    Future.microtask(() => syncPending(retryFailed: false));
    return visits;
  }

  Future<String?> savePhoto(String sourcePath) async {
    final savedPath = await ref
        .read(visitRepositoryProvider)
        .savePhoto(sourcePath);
    return savedPath;
  }

  Future<void> add({
    required String shopName,
    required String outcome,
    required String note,
    String? photoPath,
  }) async {
    final visit = Visit(
      id: const Uuid().v4(),
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      photoPath: photoPath,
      createdAt: DateTime.now(),
      idempotencyKey: const Uuid().v4(),
    );
    await ref.read(visitRepositoryProvider).saveVisit(visit);
    state = [visit, ...state];
    syncPending(retryFailed: false);
  }

  Future<void> retry(String id) async {
    final matches = state.where((item) => item.id == id);
    if (matches.isEmpty) return;
    if (!await _hasConnectivity()) return;

    await _sync(matches.first);
  }

  Future<void> syncPending({bool retryFailed = true}) async {
    if (!await _hasConnectivity()) return;

    final pendingVisits = state
        .where((visit) => _needsSync(visit, retryFailed: retryFailed))
        .toList(growable: false);

    for (
      var start = 0;
      start < pendingVisits.length;
      start += _maxConcurrentUploads
    ) {
      final batch = pendingVisits.skip(start).take(_maxConcurrentUploads);
      await Future.wait(batch.map(_sync));
    }
  }

  bool _needsSync(Visit visit, {required bool retryFailed}) {
    return switch (visit.syncStatus) {
      SyncStatus.pending => true,
      // A process may have stopped after persisting this status but before
      // finishing the upload. Only retry it when it is not active in this run.
      SyncStatus.syncing => !_inFlight.contains(visit.id),
      SyncStatus.failed => retryFailed && visit.nextRetryAt != null,
      SyncStatus.synced => false,
    };
  }

  Future<bool> _hasConnectivity() async {
    try {
      final results = await ref.read(connectivityCheckProvider)();
      _isOnline = results.any((result) => result != ConnectivityResult.none);
      return _isOnline!;
    } catch (_) {
      _isOnline = false;
      return false;
    }
  }

  Future<void> _sync(Visit visit) async {
    if (!_inFlight.add(visit.id)) return;
    final repository = ref.read(visitRepositoryProvider);
    final syncing = visit.copyWith(
      syncStatus: SyncStatus.syncing,
      clearNextRetryAt: true,
    );
    try {
      await repository.saveVisit(syncing);
      _replace(syncing);
      await repository.upload(syncing);
      final synced = syncing.copyWith(
        syncStatus: SyncStatus.synced,
        clearNextRetryAt: true,
      );
      await repository.saveVisit(synced);
      _replace(synced);
    } catch (error) {
      final retryable = _isRetryable(error);
      final failed = syncing.copyWith(
        syncStatus: SyncStatus.failed,
        attemptCount: syncing.attemptCount + 1,
        nextRetryAt: retryable ? DateTime.now() : null,
        clearNextRetryAt: !retryable,
      );
      await repository.saveVisit(failed);
      _replace(failed);
    } finally {
      _inFlight.remove(visit.id);
    }
  }

  bool _isRetryable(Object error) {
    if (error is! DioException) return false;

    final statusCode = error.response?.statusCode;
    if (statusCode != null) {
      return statusCode == 408 || statusCode == 429 || statusCode >= 500;
    }

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError ||
      DioExceptionType.unknown => true,
      DioExceptionType.badCertificate ||
      DioExceptionType.badResponse ||
      DioExceptionType.cancel ||
      DioExceptionType.transformTimeout => false,
    };
  }

  void _replace(Visit visit) {
    state = [
      for (final item in state)
        if (item.id == visit.id) visit else item,
    ];
  }
}
