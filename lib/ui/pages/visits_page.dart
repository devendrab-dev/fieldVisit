import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/visits_controller.dart';
import '../widgets/visit_tile.dart';
import 'visit_form_page.dart';

class VisitsPage extends ConsumerWidget {
  const VisitsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todaysVisits = ref.watch(todayVisitsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today’s visits'),
        actions: [
          IconButton(
            tooltip: 'Sync now',
            onPressed: () => ref.read(visitsProvider.notifier).syncPending(),
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: todaysVisits.isEmpty
          ? const Center(child: Text('No visits yet. Add your first shop visit.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: todaysVisits.length,
              itemBuilder: (context, index) {
                final visit = todaysVisits[index];
                return VisitTile(
                  visit: visit,
                  onRetry: () => ref.read(visitsProvider.notifier).retry(visit.id),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const VisitFormPage()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Log visit'),
      ),
    );
  }
}
