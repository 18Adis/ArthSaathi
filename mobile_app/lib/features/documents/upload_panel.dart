import 'package:material_ui/material_ui.dart';

import '../../core/services/upload_picker.dart';
import '../../core/services/upload_service.dart';
import '../../l10n/batch_copy.dart';
import '../../l10n/batch7_copy.dart';
import '../../l10n/chat_copy.dart';
import '../../l10n/plan_copy.dart';

class UploadPanel extends StatefulWidget {
  const UploadPanel({
    super.key,
    required this.purpose,
    required this.onExtracted,
    this.disabled = false,
  });
  final String purpose;
  final ValueChanged<ExtractedDocument> onExtracted;
  final bool disabled;
  @override
  State<UploadPanel> createState() => _UploadPanelState();
}

class _UploadPanelState extends State<UploadPanel> {
  PickedUpload? file;
  bool picking = false, extracting = false;
  String? error;
  String? selectedName;
  String? ocrLanguage;
  Future<void> _pick({bool camera = false}) async {
    if (picking || extracting || widget.disabled) return;
    setState(() {
      picking = true;
      error = null;
    });
    try {
      final picked = camera
          ? await pickCameraUpload()
          : await pickUpload(
              widget.purpose == 'fraud'
                  ? '.png,.jpg,.jpeg'
                  : ' .png,.jpg,.jpeg,.pdf,.txt'.trim(),
            );
      if (mounted && picked != null)
        setState(() {
          file = picked;
          selectedName = picked.name;
        });
    } on UploadTooLarge {
      if (mounted) setState(() => error = 'invalid_size');
    } catch (_) {
      if (mounted) setState(() => error = 'request_failed');
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> _extract() async {
    final selected = file;
    if (selected == null || extracting || picking || widget.disabled) return;
    final lang = ocrLanguage ?? BatchCopy.of(context).languageCode;
    setState(() {
      extracting = true;
      error = null;
    });
    try {
      final result = await UploadService.extract(
        selected,
        widget.purpose,
        lang,
      );
      if (!mounted) return;
      setState(() => file = null);
      widget.onExtracted(result);
    } on UploadFailure catch (failure) {
      if (mounted) setState(() => error = failure.code);
    } catch (_) {
      if (mounted) setState(() => error = 'request_failed');
    } finally {
      if (mounted) setState(() => extracting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final copy = BatchCopy.of(context);
    final copy7 = Batch7Copy.of(context);
    final busy = picking || extracting || widget.disabled;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  widget.purpose == 'fraud'
                      ? Icons.document_scanner_outlined
                      : Icons.file_upload_outlined,
                  color: c.primary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.purpose == 'fraud'
                        ? copy['screenshot']
                        : copy['upload'],
                    style: t.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              widget.purpose == 'fraud'
                  ? 'PNG / JPEG · 5 MB'
                  : copy['supported'],
              style: t.bodySmall,
            ),
            const SizedBox(height: 8),
            Text(
              copy['privacy'],
              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            if (!uploadPickerAvailable)
              Text(copy['native'])
            else ...[
              Text(copy7['ocrLanguage'], style: t.bodySmall),
              DropdownButton<String>(
                isExpanded: true,
                value:
                    ChatCopy.languages.containsKey(
                      ocrLanguage ?? copy.languageCode,
                    )
                    ? ocrLanguage ?? copy.languageCode
                    : 'en-IN',
                items: [
                  for (final entry in ChatCopy.languages.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (value) => setState(() => ocrLanguage = value),
              ),
              if (selectedName != null)
                Text(
                  selectedName!,
                  style: t.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error == 'pdf_renderer_unavailable'
                        ? copy7['renderer']
                        : copy.error(error!),
                    style: TextStyle(color: c.error),
                  ),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => _pick(),
                    icon: const Icon(Icons.attach_file),
                    label: Text(copy['choose']),
                  ),
                  if (cameraPickerAvailable)
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => _pick(camera: true),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(PlanCopy.of(context)['camera']),
                    ),
                  FilledButton.icon(
                    onPressed: busy || file == null ? null : _extract,
                    icon: const Icon(Icons.text_snippet_outlined),
                    label: Text(extracting ? copy['busy'] : copy['extract']),
                  ),
                  if (selectedName != null)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              file = null;
                              selectedName = null;
                              error = null;
                            }),
                      child: Text(copy['clear']),
                    ),
                ],
              ),
              if (extracting)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: LinearProgressIndicator(semanticsLabel: copy['busy']),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
