import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../domain/repositories/visit_repository.dart';

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) =>
      throw UnimplementedError('Override visitRepositoryProvider at startup.'),
);
final connectivityProvider = Provider<Connectivity>((ref) => Connectivity());
final connectivityChangesProvider = Provider<Stream<List<ConnectivityResult>>>(
  (ref) => ref.watch(connectivityProvider).onConnectivityChanged,
);
final connectivityCheckProvider =
    Provider<Future<List<ConnectivityResult>> Function()>(
      (ref) => ref.watch(connectivityProvider).checkConnectivity,
    );
