import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../providers/app_provider.dart';
import '../../utils/catalog.dart';
import '../../models/app_models.dart';
import '../../widgets/components.dart';
import '../../config/theme.dart';
import '../../services/action_service.dart';

Future<void> showSubmission(
  BuildContext context,
  AppStore store, {
  String? courseId,
}) => showDialog(
  context: context,
  builder: (_) => SubmissionDialog(store: store, courseId: courseId),
);

void showProject(BuildContext context, AppStore store, Project project) =>
    showDialog(
      context: context,
      builder: (_) => ProjectDialog(store: store, project: project),
    );

class ProjectsScreen extends StatefulWidget {
  final AppStore store;
  const ProjectsScreen({super.key, required this.store});
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  String category = 'All classes';
  bool mine = false;
  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final list = s.projects
        .where(
          (p) =>
              (!mine || p.mine) &&
              (category == 'All classes' ||
                  s.course(p.courseId).category == category),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(
          'Made with a little courage',
          subtitle:
              'Real practice. Fresh perspectives. A community to grow with.',
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: () => showSubmission(context, s),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Share your project'),
            ),
            FilterChip(
              label: const Text('My projects'),
              selected: mine,
              onSelected: (v) => setState(() => mine = v),
            ),
            DropdownButton<String>(
              value: category,
              underline: const SizedBox(),
              items: categories
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(c, style: const TextStyle(fontSize: 13)),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => category = v!),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (list.isEmpty)
          const EmptyState(
            icon: Icons.auto_awesome_outlined,
            title: 'Your ideas belong here',
            message: 'Share your first project and invite a fresh perspective.',
          ),
        ResponsiveGrid(
          children: list
              .map(
                (p) => ProjectTile(
                  project: p,
                  store: s,
                  onOpen: () => showProject(context, s, p),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 24),
        const Text(
          'Projects and feedback are shared with the community. Refresh to see the latest work.',
          style: TextStyle(color: muted, fontSize: 11),
        ),
      ],
    );
  }
}

class ProjectTile extends StatelessWidget {
  final Project project;
  final AppStore store;
  final VoidCallback onOpen;
  const ProjectTile({
    super.key,
    required this.project,
    required this.store,
    required this.onOpen,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.6,
              child: Cover(project.image, uploaded: project.uploaded),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'By ${project.author}',
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        tooltip: project.liked
                            ? 'Unlike project'
                            : 'Like project',
                        onPressed: () => runAction(
                          context,
                          store,
                          () => store.like(project),
                        ),
                        icon: Icon(
                          project.liked
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: project.liked
                              ? const Color(0xFFE5676A)
                              : muted,
                          size: 19,
                        ),
                      ),
                      Text(
                        '${project.likes}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(width: 14),
                      const Icon(
                        Icons.chat_bubble_outline,
                        size: 17,
                        color: muted,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${project.comments.length}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const Spacer(),
                      const Icon(Icons.arrow_forward, size: 18),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ProjectDialog extends StatefulWidget {
  final AppStore store;
  final Project project;
  const ProjectDialog({super.key, required this.store, required this.project});
  @override
  State<ProjectDialog> createState() => _ProjectDialogState();
}

class _ProjectDialogState extends State<ProjectDialog> {
  final comment = TextEditingController();
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'A work in progress is worth sharing',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close project',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 240,
                  child: Cover(
                    widget.project.image,
                    uploaded: widget.project.uploaded,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                widget.project.title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'By ${widget.project.author} · ${widget.store.course(widget.project.courseId).category}',
                style: const TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              Text(widget.project.description),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () => runAction(
                  context,
                  widget.store,
                  () => widget.store.like(widget.project),
                ),
                icon: Icon(
                  widget.project.liked ? Icons.favorite : Icons.favorite_border,
                  size: 19,
                ),
                label: Text('${widget.project.likes} appreciations'),
              ),
              const Divider(),
              const SizedBox(height: 12),
              Text(
                'Fresh perspectives',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const Text(
                'Be kind, be specific, and offer one useful next step.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              for (final text in widget.project.comments)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Avatar(text.split(':').first, size: 30),
                      const SizedBox(width: 12),
                      Expanded(child: Text(text)),
                    ],
                  ),
                ),
              if (widget.project.comments.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Be the first to share a thoughtful perspective.',
                    style: TextStyle(color: muted),
                  ),
                ),
              TextField(
                controller: comment,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Your feedback',
                  hintText: 'What worked well? What could they explore next?',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  if (comment.text.trim().isEmpty) {
                    toast(context, 'Write a little feedback first.');
                    return;
                  }
                  if (await runAction(
                    context,
                    widget.store,
                    () => widget.store.comment(widget.project, comment.text),
                  )) {
                    comment.clear();
                  }
                },
                child: const Text('Post feedback'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class SubmissionDialog extends StatefulWidget {
  final AppStore store;
  final String? courseId;
  const SubmissionDialog({super.key, required this.store, this.courseId});
  @override
  State<SubmissionDialog> createState() => _SubmissionDialogState();
}

class _SubmissionDialogState extends State<SubmissionDialog> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(), description = TextEditingController();
  late String courseId = widget.courseId ?? widget.store.catalog.first.id;
  Uint8List? image;
  String? imageName;
  bool picking = false;
  @override
  void dispose() {
    title.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    setState(() => picking = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
      );
      if (file != null) {
        final size = await file.length();
        if (size != null && size > 500 * 1024) {
          throw StateError('Choose an image smaller than 500 KB.');
        }
        final bytes = await file.readAsBytes();
        if (bytes.length > 500 * 1024) {
          throw StateError('Choose an image smaller than 500 KB.');
        }
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        frame.image.dispose();
        codec.dispose();
        if (mounted) {
          setState(() {
            image = bytes;
            imageName = file.name;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        toast(
          context,
          e is StateError
              ? e.message.toString()
              : 'That image could not be opened. Try a PNG or JPG.',
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(26),
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Share your creative process',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close submission',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'It doesn’t have to be perfect to be worth sharing.',
                style: TextStyle(color: muted),
              ),
              const SizedBox(height: 22),
              DropdownButtonFormField<String>(
                initialValue: courseId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Your class'),
                items: widget.store.catalog
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          c.title,
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => courseId = v!),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: title,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Project title'),
                validator: (v) => (v?.trim().length ?? 0) < 3
                    ? 'Give your project a title of at least 3 characters.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: description,
                maxLines: 4,
                maxLength: 1500,
                decoration: const InputDecoration(
                  labelText: 'Your process',
                  hintText:
                      'What did you make? What would you like feedback on?',
                ),
                validator: (v) => (v?.trim().length ?? 0) < 20
                    ? 'Tell us a little more (at least 20 characters).'
                    : null,
              ),
              const SizedBox(height: 12),
              if (image != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(image!, height: 120, fit: BoxFit.cover),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: picking ? null : pick,
                icon: const Icon(Icons.upload_file, size: 19),
                label: Text(
                  picking ? 'Opening image…' : imageName ?? 'Add project image',
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Optional PNG, JPG or WebP · up to 500 KB. Without an image, your class cover is used.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: picking
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        final totalImages = widget.store.projects
                            .where((p) => p.uploaded)
                            .fold<int>(0, (sum, p) => sum + p.image.length);
                        if (widget.store.localOnly &&
                            image != null &&
                            totalImages + base64Encode(image!).length >
                                2 * 1024 * 1024) {
                          toast(
                            context,
                            'The demo image storage limit is reached. Share this project without an image.',
                          );
                          return;
                        }
                        final ok = await runAction(
                          context,
                          widget.store,
                          () => widget.store.submit(
                            Project(
                              id: 'user-${DateTime.now().microsecondsSinceEpoch}',
                              title: title.text.trim(),
                              author: 'You',
                              courseId: courseId,
                              description: description.text.trim(),
                              image: image != null
                                  ? base64Encode(image!)
                                  : widget.store.course(courseId).image,
                              uploaded: image != null,
                            ),
                          ),
                        );
                        if (!ok || !context.mounted) return;
                        Navigator.pop(context);
                        toast(
                          context,
                          'Your project is shared with the community.',
                        );
                      },
                child: const Text('Share project'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
