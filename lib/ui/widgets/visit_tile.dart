import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../domain/entities/visit.dart';

class VisitTile extends StatelessWidget {
  const VisitTile({super.key, required this.visit, required this.onRetry});

  final Visit visit;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final photo = visit.photoPath;
    final imageSize = (52 * MediaQuery.devicePixelRatioOf(context)).round();
    return Card(
      child: ListTile(
        leading: photo != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(photo),
                  width: 52,
                  height: 52,
                  cacheWidth: imageSize,
                  cacheHeight: imageSize,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const CircleAvatar(child: Icon(Icons.storefront)),
                ),
              )
            : const CircleAvatar(child: Icon(Icons.storefront)),
        title: Text(visit.shopName),
        subtitle: Text(
          '${visit.outcome} · ${visit.syncStatus.name}${visit.note.isEmpty ? '' : '\n${visit.note}'}',
        ),
        isThreeLine: visit.note.isNotEmpty,
        trailing: visit.syncStatus == SyncStatus.failed
            ? IconButton(
                tooltip: 'Retry sync',
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
              )
            : null,
      ),
    );
  }
}
