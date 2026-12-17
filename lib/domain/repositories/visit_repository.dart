import '../entities/visit.dart';

/// Defines local visit operations and remote synchronization.
abstract interface class VisitRepository {
  /// Returns all visits, newest first.
  List<Visit> getVisits();

  /// Persists [visit] before returning.
  Future<void> saveVisit(Visit visit);

  /// Copies a picked image to persistent app storage.
  Future<String?> savePhoto(String sourcePath);

  /// Uploads [visit] to the remote service.
  Future<void> upload(Visit visit);
}
