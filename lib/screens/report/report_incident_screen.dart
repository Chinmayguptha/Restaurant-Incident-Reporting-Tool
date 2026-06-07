import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/error_utils.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../models/incident.dart';
import '../../services/ai_service.dart';
import '../../services/incident_service.dart';
import '../../services/notification_service.dart';
import '../../services/session_service.dart';
import '../../services/storage_service.dart';
import '../../services/store_service.dart';
import '../../widgets/loading_overlay.dart';

class ReportIncidentScreen extends ConsumerStatefulWidget {
  const ReportIncidentScreen({super.key});

  @override
  ConsumerState<ReportIncidentScreen> createState() =>
      _ReportIncidentScreenState();
}

class _ReportIncidentScreenState extends ConsumerState<ReportIncidentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  String _category = AppConstants.categories.first;
  String _severity = 'Medium';
  DateTime _occurredAt = DateTime.now();
  final List<_PickedImage> _images = [];
  bool _submitting = false;
  bool _analyzing = false;
  AiAnalysisResult? _aiResult;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  bool get _canSubmit {
    if (_submitting) return false;
    return _titleController.text.trim().isNotEmpty &&
        _descriptionController.text.trim().length >= 10 &&
        _locationController.text.trim().isNotEmpty;
  }

  void _refreshSubmitState() => setState(() {});

  Future<void> _pickImages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
      withData: true,
    );
    if (result == null) return;
    setState(() {
      for (final file in result.files) {
        if (file.bytes != null) {
          _images.add(_PickedImage(name: file.name, bytes: file.bytes!));
        }
      }
    });
  }

  Future<void> _runAiAnalysis() async {
    if (_titleController.text.trim().isEmpty ||
        _descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter title and description first')),
      );
      return;
    }

    final ai = ref.read(aiServiceProvider);
    if (!ai.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI unavailable without GEMINI_API_KEY')),
      );
      return;
    }

    setState(() => _analyzing = true);
    final result = await ai.analyzeIncident(
      title: _titleController.text,
      description: _descriptionController.text,
      currentCategory: _category,
      currentSeverity: _severity,
    );
    if (mounted) {
      setState(() {
        _analyzing = false;
        _aiResult = result;
        if (result != null) {
          if (AppConstants.categories.contains(result.suggestedCategory)) {
            _category = result.suggestedCategory;
          }
          if (AppConstants.severities.contains(result.suggestedSeverity)) {
            _severity = result.suggestedSeverity;
          }
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    try {
      await ref.read(sessionServiceProvider).ensureSession();
      final user = ref.read(sessionServiceProvider).currentUser;
      if (user == null) {
        throw Exception(
          'Could not start a session. Enable Anonymous sign-in in Supabase Auth, '
          'or turn off email confirmation and restart the app.',
        );
      }

      final storeId = await ref.read(storeServiceProvider).getDefaultStoreId();
      if (storeId == null) {
        throw Exception(
          'No stores found in database. Run supabase/demo_fix.sql in Supabase SQL Editor.',
        );
      }

      final location = _locationController.text.trim();
      final now = DateTime.now();
      final incident = Incident(
        id: '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _category,
        storeId: storeId,
        storeName: location,
        severity: _severity,
        occurredAt: _occurredAt,
        status: 'Open',
        reportedBy: user.id,
        reportedByName:
            user.userMetadata?['display_name']?.toString() ?? 'Staff User',
        createdAt: now,
        updatedAt: now,
        aiSummary: _aiResult?.summary,
        aiSuggestedCategory: _aiResult?.suggestedCategory,
        aiSuggestedSeverity: _aiResult?.suggestedSeverity,
      );

      final incidentId =
          await ref.read(incidentServiceProvider).createIncident(incident);

      var imageWarning = '';
      if (_images.isNotEmpty) {
        try {
          final storage = ref.read(storageServiceProvider);
          final urls = <String>[];
          for (final img in _images) {
            final url = await storage.uploadIncidentImage(
              bytes: img.bytes,
              fileName: img.name,
              incidentId: incidentId,
            );
            urls.add(url);
          }
          await ref
              .read(incidentServiceProvider)
              .updateImageUrls(incidentId, urls);
        } catch (e) {
          imageWarning =
              ' Photos were not uploaded (optional). Create bucket "incident-images" in Supabase Storage.';
          debugPrint('Image upload failed: $e');
        }
      }

      try {
        await ref.read(notificationServiceProvider).notifyManagersOfNewIncident(
              incidentId: incidentId,
              incidentTitle: incident.title,
              storeName: location,
              severity: incident.severity,
              excludeUserId: user.id,
            );
      } catch (e) {
        debugPrint('Notification skipped: $e');
      }

      if (!mounted) return;

      _titleController.clear();
      _descriptionController.clear();
      _locationController.clear();
      setState(() {
        _images.clear();
        _aiResult = null;
        _category = AppConstants.categories.first;
        _severity = 'Medium';
        _occurredAt = DateTime.now();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            imageWarning.isEmpty
                ? 'Incident submitted successfully!'
                : 'Incident saved.$imageWarning',
          ),
          backgroundColor: Colors.green.shade700,
        ),
      );
      context.go('/incidents/$incidentId');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Submit failed: ${friendlyErrorMessage(e)}'),
          duration: const Duration(seconds: 8),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aiAvailable = ref.watch(aiServiceProvider).isAvailable;

    return Stack(
      children: [
        SingleChildScrollView(
          padding: Responsive.pagePadding(context),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: Responsive.contentMaxWidth(context),
              ),
              child: Form(
                key: _formKey,
                onChanged: _refreshSubmitState,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Report Incident',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Fill the form and click Submit — data saves to Supabase.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _titleController,
                              onChanged: (_) => _refreshSubmitState(),
                              decoration: const InputDecoration(
                                labelText: 'Incident Title *',
                                hintText: 'e.g. POS system frozen',
                              ),
                              validator: (v) =>
                                  Validators.required(v, field: 'Title'),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _descriptionController,
                              onChanged: (_) => _refreshSubmitState(),
                              decoration: const InputDecoration(
                                labelText: 'Incident Description *',
                                hintText: 'Describe what happened (min 10 chars)',
                                alignLabelWithHint: true,
                              ),
                              maxLines: 5,
                              validator: (v) => Validators.minLength(
                                v,
                                10,
                                field: 'Description',
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    decoration: const InputDecoration(
                                      labelText: 'Category *',
                                    ),
                                    value: _category,
                                    items: AppConstants.categories
                                        .map((c) => DropdownMenuItem(
                                              value: c,
                                              child: Text(c),
                                            ))
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => _category = v!),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    decoration: const InputDecoration(
                                      labelText: 'Severity *',
                                    ),
                                    value: _severity,
                                    items: AppConstants.severities
                                        .map((s) => DropdownMenuItem(
                                              value: s,
                                              child: Text(s),
                                            ))
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => _severity = v!),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _locationController,
                              onChanged: (_) => _refreshSubmitState(),
                              decoration: const InputDecoration(
                                labelText: 'Store Location *',
                                hintText: 'e.g. BTM Layout, Downtown, Westside',
                              ),
                              validator: (v) => Validators.required(
                                v,
                                field: 'Store location',
                              ),
                            ),
                            const SizedBox(height: 16),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Date & Time *'),
                              subtitle: Text(
                                DateFormat('MMM d, yyyy • h:mm a')
                                    .format(_occurredAt),
                              ),
                              trailing: OutlinedButton.icon(
                                onPressed: () async {
                                  final date = await showDatePicker(
                                    context: context,
                                    initialDate: _occurredAt,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now(),
                                  );
                                  if (date == null || !context.mounted) return;
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime:
                                        TimeOfDay.fromDateTime(_occurredAt),
                                  );
                                  if (time == null || !context.mounted) return;
                                  setState(() {
                                    _occurredAt = DateTime(
                                      date.year,
                                      date.month,
                                      date.day,
                                      time.hour,
                                      time.minute,
                                    );
                                  });
                                },
                                icon: const Icon(Icons.calendar_today, size: 18),
                                label: const Text('Change'),
                              ),
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _pickImages,
                              icon: const Icon(Icons.photo_library_outlined),
                              label: Text(
                                _images.isEmpty
                                    ? 'Attach Photos (optional)'
                                    : '${_images.length} photo(s) selected',
                              ),
                            ),
                            if (_images.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 80,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _images.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (context, i) => Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.memory(
                                          _images[i].bytes,
                                          width: 80,
                                          height: 80,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: IconButton(
                                          icon: const Icon(Icons.close, size: 18),
                                          style: IconButton.styleFrom(
                                            backgroundColor: Colors.black54,
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: () => setState(
                                            () => _images.removeAt(i),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            if (aiAvailable) ...[
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                onPressed: _analyzing ? null : _runAiAnalysis,
                                icon: _analyzing
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.auto_awesome),
                                label: const Text('AI Analyze & Suggest'),
                              ),
                            ],
                            if (_aiResult != null) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(_aiResult!.summary),
                              ),
                            ],
                            const SizedBox(height: 24),
                            ElevatedButton.icon(
                              onPressed: _canSubmit ? _submit : null,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                backgroundColor: _canSubmit
                                    ? AppTheme.primary
                                    : Colors.grey.shade400,
                                foregroundColor: Colors.white,
                              ),
                              icon: _submitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.send),
                              label: Text(
                                _submitting
                                    ? 'Submitting...'
                                    : 'Submit Incident',
                              ),
                            ),
                            if (!_canSubmit && !_submitting)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                  'Fill title, description (10+ chars), and location to enable submit.',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_submitting) const LoadingOverlay(message: 'Submitting incident...'),
      ],
    );
  }
}

class _PickedImage {
  _PickedImage({required this.name, required this.bytes});
  final String name;
  final Uint8List bytes;
}
