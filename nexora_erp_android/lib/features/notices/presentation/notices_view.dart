import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/services/native_services.dart';
import '../../../core/theme/nexora_theme.dart';
import '../../../core/widgets/nexora_components.dart';
import '../../workspace/domain/workspace_state.dart';
import '../../workspace/presentation/workspace_controller.dart';

class NoticesView extends ConsumerWidget {
  const NoticesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(workspaceProvider);
    final bulletins = ws.bulletins;
    final canPost = ws.roleIndex == 1 || ws.roleIndex == 2;

    return NexoraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (canPost) ...[
            ElevatedButton(
              onPressed: () => _openNoticeForm(context, ref, ws),
              child: Text(ws.roleIndex == 2 ? 'Send notice' : 'Publish notice'),
            ),
            const SizedBox(height: 12),
          ],
          if (bulletins.isEmpty)
            const Text(
              'No notices yet.',
              style: TextStyle(color: NexoraTokens.textMuted),
            )
          else
            ...bulletins.map((b) {
              final title = b[0].toString();
              final body = b[1].toString();
              final date = b.length > 2 ? b[2].toString() : '';
              final attachment = b.length > 3 ? b[3] : null;

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: NexoraTokens.border)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date,
                      style: const TextStyle(
                        color: NexoraTokens.primaryBlue,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: const TextStyle(
                        color: NexoraTokens.textMuted,
                        height: 1.45,
                      ),
                    ),
                    if (attachment != null && '$attachment'.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _AttachmentTile(attachment: attachment),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  void _openNoticeForm(BuildContext context, WidgetRef ref, WorkspaceState ws) {
    final isAdmin = ws.roleIndex == 2;
    final titleCtrl = TextEditingController();
    final detailsCtrl = TextEditingController();
    final dateCtrl = TextEditingController(text: WorkspaceState.todayIso());
    Map<String, dynamic>? uploadedFile;
    double progress = 0;
    bool uploading = false;
    String? error;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            24 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAdmin ? 'Send department notice' : 'Publish class notice',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: detailsCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Details'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(labelText: 'Date'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: uploading
                      ? null
                      : () async {
                          final res = await FilePicker.pickFiles();
                          if (res.isEmpty || res.single.path == null) {
                            return;
                          }
                          final file = File(res.single.path!);
                          final name = res.single.name;
                          setModal(() {
                            uploading = true;
                            progress = 0;
                            error = null;
                          });
                          try {
                            final uploaded = await ref
                                .read(workspaceRepoProvider)
                                .uploadMedia(
                                  file: file,
                                  name: name,
                                  audience: isAdmin ? 'department' : 'class',
                                  contentType: 'application/octet-stream',
                                  onProgress: (sent, total) {
                                    if (total > 0) {
                                      setModal(() => progress = sent / total);
                                    }
                                  },
                                );
                            setModal(() {
                              uploadedFile = uploaded;
                              uploading = false;
                            });
                          } catch (e) {
                            setModal(() {
                              error = NexoraErrorMapper.toUserMessage(e);
                              uploading = false;
                            });
                          }
                        },
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(
                    uploadedFile != null
                        ? 'Attached: ${uploadedFile!['name']}'
                        : 'Attachment · up to 25 MB',
                  ),
                ),
                if (uploading) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: progress),
                ],
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: const TextStyle(color: NexoraTokens.errorText),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: uploading
                        ? null
                        : () async {
                            if (titleCtrl.text.trim().isEmpty ||
                                detailsCtrl.text.trim().isEmpty) {
                              return;
                            }
                            Navigator.pop(ctx);
                            final entry = [
                              titleCtrl.text.trim(),
                              detailsCtrl.text.trim(),
                              dateCtrl.text,
                              uploadedFile ?? '',
                            ];
                            final key = isAdmin ? 'broadcast' : 'notices';
                            final existing = isAdmin
                                ? ws.broadcast
                                : ws.notices;
                            await ref.read(workspaceProvider.notifier).saveKey(
                              key,
                              [entry, ...existing],
                              successMessage: 'Notice published',
                            );
                          },
                    child: Text(uploading ? 'Uploading…' : 'Publish notice'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttachmentTile extends ConsumerStatefulWidget {
  const _AttachmentTile({required this.attachment});

  final dynamic attachment;

  @override
  ConsumerState<_AttachmentTile> createState() => _AttachmentTileState();
}

class _AttachmentTileState extends ConsumerState<_AttachmentTile> {
  bool _downloading = false;
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    final att = widget.attachment;
    final url = att is Map ? att['url']?.toString() ?? '' : att.toString();
    final name = att is Map
        ? att['name']?.toString() ?? 'Attachment'
        : 'Attachment';
    if (url.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: _downloading
              ? null
              : () async {
                  setState(() {
                    _downloading = true;
                    _progress = 0;
                  });
                  try {
                    final dir = await getTemporaryDirectory();
                    final savePath = '${dir.path}/$name';
                    await ref
                        .read(workspaceRepoProvider)
                        .downloadMedia(
                          url: url,
                          savePath: savePath,
                          onProgress: (r, t) {
                            if (t > 0 && mounted) {
                              setState(() => _progress = r / t);
                            }
                          },
                        );
                    await NativeServices.instance.shareText(
                      'Downloaded $name from NEXORA ERP',
                      subject: name,
                    );
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(NexoraErrorMapper.toUserMessage(e)),
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _downloading = false);
                  }
                },
          icon: const Icon(Icons.download_rounded, size: 18),
          label: Text(_downloading ? 'Downloading…' : 'Download $name'),
        ),
        if (_downloading) LinearProgressIndicator(value: _progress),
      ],
    );
  }
}
