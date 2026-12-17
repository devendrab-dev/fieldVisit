import 'dart:io';

import 'package:dio/dio.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../domain/entities/visit.dart';
import '../domain/repositories/visit_repository.dart' as domain;

/// Stores visits locally, preserves picked photos, and uploads visits.
class HiveVisitRepository implements domain.VisitRepository {
  HiveVisitRepository({required this.box, required this._dio});

  final Box<dynamic> box;
  final Dio _dio;
  static const _uuid = Uuid();

  @override
  List<Visit> getVisits() =>
      box.values
          .whereType<Map>()
          .map(Visit.fromMap)
          .where((visit) => visit.id.isNotEmpty)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<void> saveVisit(Visit visit) => box.put(visit.id, visit.toMap());

  @override
  Future<String?> savePhoto(String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists()) return null;

    final documents = await getApplicationDocumentsDirectory();
    final photoDirectory = Directory('${documents.path}/visit_photos');
    await photoDirectory.create(recursive: true);
    final filename = source.uri.pathSegments.last;
    final extensionStart = filename.lastIndexOf('.');
    final extension = extensionStart < 0
        ? '.jpg'
        : filename.substring(extensionStart);
    final destination = '${photoDirectory.path}/${_uuid.v4()}$extension';
    await source.copy(destination);
    return destination;
  }

  @override
  Future<void> upload(Visit visit) async {
    final fields = <String, dynamic>{
      'id': visit.id,
      'shopName': visit.shopName,
      'outcome': visit.outcome,
      'note': visit.note,
      'createdAt': visit.createdAt.toIso8601String(),
    };
    final photoPath = visit.photoPath;
    if (photoPath != null && await File(photoPath).exists()) {
      fields['photo'] = await MultipartFile.fromFile(photoPath);
    }
    await _dio.post(
      const String.fromEnvironment(
        'VISIT_UPLOAD_URL',
        defaultValue: 'https://httpbin.org/post',
      ),
      data: FormData.fromMap(fields),
      options: Options(headers: {'Idempotency-Key': visit.idempotencyKey}),
    );
  }
}
