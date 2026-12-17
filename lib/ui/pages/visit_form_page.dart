import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/visits_controller.dart';

class VisitFormPage extends ConsumerStatefulWidget {
  const VisitFormPage({super.key});

  @override
  ConsumerState<VisitFormPage> createState() => _VisitFormPageState();
}

class _VisitFormPageState extends ConsumerState<VisitFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _shopController = TextEditingController();
  final _noteController = TextEditingController();
  String _outcome = 'Order placed';
  String? _photoPath;

  @override
  void dispose() {
    _shopController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (image == null) return;
      final savedPath = await ref
          .read(visitsProvider.notifier)
          .savePhoto(image.path);
      if (mounted && savedPath != null) setState(() => _photoPath = savedPath);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save that photo. Please try again.'),
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    ref.read(submissionProvider.notifier).setSubmitting(true);
    try {
      await ref
          .read(visitsProvider.notifier)
          .add(
            shopName: _shopController.text,
            outcome: _outcome,
            note: _noteController.text,
            photoPath: _photoPath,
          );
    } finally {
      ref.read(submissionProvider.notifier).setSubmitting(false);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final submitting = ref.watch(submissionProvider);
    final photoPath = _photoPath;
    final hasPhoto = photoPath != null;
    final previewCacheHeight = (180 * MediaQuery.devicePixelRatioOf(context))
        .round();

    return Scaffold(
      appBar: AppBar(title: const Text('Log a visit')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _shopController,
              decoration: const InputDecoration(
                labelText: 'Shop name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a shop name'
                  : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _outcome,
              decoration: const InputDecoration(
                labelText: 'Outcome',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Order placed',
                  child: Text('Order placed'),
                ),
                DropdownMenuItem(
                  value: 'Follow-up needed',
                  child: Text('Follow-up needed'),
                ),
                DropdownMenuItem(value: 'No order', child: Text('No order')),
              ],
              onChanged: (value) =>
                  setState(() => _outcome = value ?? _outcome),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              maxLines: 4,
              textAlignVertical: TextAlignVertical.top,
              decoration: const InputDecoration(
                labelText: 'Note',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (hasPhoto) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(photoPath),
                  height: 180,
                  cacheHeight: previewCacheHeight,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(
                    height: 180,
                    child: Center(child: Icon(Icons.broken_image_outlined)),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _photoPath = null),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove photo'),
              ),
            ] else
              Wrap(
                spacing: 12,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take photo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Choose photo'),
                  ),
                ],
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: submitting ? null : _save,
              child: Text(submitting ? 'Saving…' : 'Save visit'),
            ),
          ],
        ),
      ),
    );
  }
}
