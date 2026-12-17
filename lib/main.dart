import 'dart:developer' as developer;
import 'dart:ui' show PlatformDispatcher;

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'app/field_visit_app.dart';
import 'app/providers.dart';
import 'data/visit_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    developer.log(
      'Flutter framework error',
      name: 'fieldvisit.error.flutter',
      error: details.exception,
      stackTrace: details.stack,
      level: 1000,
    );
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    developer.log(
      'Uncaught asynchronous error',
      name: 'fieldvisit.error.platform',
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
    return true;
  };

  await Hive.initFlutter();
  final visitsBox = await Hive.openBox<dynamic>('visits');
  final repository = HiveVisitRepository(box: visitsBox, dio: Dio());

  runApp(
    ProviderScope(
      overrides: [visitRepositoryProvider.overrideWithValue(repository)],
      child: const FieldVisitApp(),
    ),
  );
}
