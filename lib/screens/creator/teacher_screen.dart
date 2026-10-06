import 'package:flutter/material.dart';

import '../../providers/app_provider.dart';
import '../../utils/catalog.dart';
import '../../widgets/components.dart';
import '../../config/theme.dart';
import '../../services/action_service.dart';

class TeacherScreen extends StatelessWidget {
  final AppStore store;
  const TeacherScreen({super.key, required this.store});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionHeading(
        'Share what you know',
        subtitle:
            'Your teacher studio · ${store.user?['name'] ?? 'Create an account to begin'}',
      ),
      FilledButton.icon(
        onPressed: () => showDialog(
          context: context,
          builder: (_) => TeacherDraftDialog(store: store),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Create a class draft'),
      ),
      const SizedBox(height: 24),
      ResponsiveGrid(
        children: [
          metric(
            'Students',
            '${store.teacherAnalytics['students'] ?? 0}',
            'Unique learners in your classes',
          ),
          metric(
            'Projects',
            '${store.teacherAnalytics['projects'] ?? 0}',
            'Student work for your classes',
          ),
          metric(
            'Completed chapters',
            '${store.teacherAnalytics['completedChapters'] ?? 0}',
            'Recorded learning activity',
          ),
        ],
      ),
      const SizedBox(height: 28),
      const SectionHeading(
        'Your classes',
        subtitle: 'Save a draft, add a hosted chapter video, then publish.',
      ),
      if (store.teacherCourses.isEmpty)
        const EmptyState(
          icon: Icons.school_outlined,
          title: 'Your first class starts here',
          message: 'Turn your creative process into a project others can learn from.',
        ),
      for (final c in store.teacherCourses)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        c['title']!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Tag(c['status'] ?? 'Draft'),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${c['category']} · ${c['level']}',
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
                const SizedBox(height: 12),
                Text(c['description']!),
                if (c['status'] == 'Draft') ...[
                  TextButton.icon(
                    onPressed: store.busy
                        ? null
                        : () async {
                            try {
                              final data = Map<String, dynamic>.from(
                                await store.api.request(
                                  'GET',
                                  '/teacher/courses/${c['id']}',
                                ),
                              );
                              if (!context.mounted) return;
                              await showDialog(
                                context: context,
                                builder: (_) => TeacherDraftDialog(
                                  store: store,
                                  initial: data,
                                ),
                              );
                            } catch (e) {
                              if (context.mounted) toast(context, e.toString());
                            }
                          },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit draft'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: store.busy
                        ? null
                        : () async {
                            await runAction(
                              context,
                              store,
                              () => store.publishCourse(c['id']!),
                              success: 'Your class is published in Discover.',
                            );
                            await store.loadTeacherAnalytics();
                          },
                    child: const Text('Publish class'),
                  ),
                ],
              ],
            ),
          ),
        ),
      const SizedBox(height: 16),
      const Text(
        'Drafts and analytics are saved to your account. Videos use hosted HTTPS URLs; the example catalog uses sample footage.',
        style: TextStyle(fontSize: 12, color: muted),
      ),
    ],
  );
  Widget metric(String title, String value, String hint) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: muted)),
        const SizedBox(height: 12),
        Text(
          value,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(hint, style: const TextStyle(fontSize: 12, color: muted)),
      ],
    ),
  );
}

class TeacherDraftDialog extends StatefulWidget {
  final AppStore store;
  final Map<String, dynamic>? initial;
  const TeacherDraftDialog({super.key, required this.store, this.initial});
  @override
  State<TeacherDraftDialog> createState() => _TeacherDraftDialogState();
}

class _TeacherDraftDialogState extends State<TeacherDraftDialog> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(), description = TextEditingController();
  final video = TextEditingController(), chapterTitle = TextEditingController();
  String category = 'Design', level = 'Beginner';
  final minutes = TextEditingController(text: '10');
  @override
  void initState() {
    super.initState();
    final j = widget.initial;
    if (j == null) return;
    title.text = j['title'];
    description.text = j['description'];
    category = j['category'];
    level = j['level'];
    if ((j['lessons'] as List).isNotEmpty) {
      final lesson = j['lessons'][0];
      video.text = lesson['videoUrl'];
      chapterTitle.text = lesson['title'];
      minutes.text = '${lesson['minutes']}';
    }
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    video.dispose();
    chapterTitle.dispose();
    minutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.initial == null
          ? 'Create your next class'
          : 'Edit your class draft',
    ),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: title,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Class title'),
                validator: (v) => (v?.trim().length ?? 0) < 5
                    ? 'Use at least 5 characters.'
                    : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(
                  labelText: 'Creative discipline',
                ),
                items: categories
                    .skip(1)
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => category = v!,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: level,
                decoration: const InputDecoration(labelText: 'Skill level'),
                items: ['Beginner', 'Intermediate', 'Advanced']
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => level = v!,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: chapterTitle,
                decoration: const InputDecoration(
                  labelText: 'First chapter title (optional for drafts)',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: minutes,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Chapter duration in minutes',
                ),
                validator: (v) =>
                    (int.tryParse(v ?? '') ?? 0) >= 1 &&
                        (int.tryParse(v ?? '') ?? 0) <= 240
                    ? null
                    : 'Use 1 to 240 minutes.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: video,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Hosted HTTPS video URL',
                  helperText:
                      'Required to publish. You can add one chapter here.',
                ),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ||
                        (Uri.tryParse(v!.trim())?.scheme == 'https' &&
                            chapterTitle.text.trim().length >= 3)
                    ? null
                    : 'Add a chapter title and valid HTTPS URL.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: description,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'What will students create?',
                ),
                validator: (v) => (v?.trim().length ?? 0) < 20
                    ? 'Describe your project in at least 20 characters.'
                    : null,
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: widget.store.busy
            ? null
            : () async {
                if (!form.currentState!.validate()) return;
                final body = <String, dynamic>{
                  'title': title.text.trim(),
                  'category': category,
                  'level': level,
                  'description': description.text.trim(),
                  'lessons': [
                    if (video.text.trim().isNotEmpty)
                      {
                        'title': chapterTitle.text.trim(),
                        'minutes': int.parse(minutes.text),
                        'videoUrl': video.text.trim(),
                      },
                    ...(widget.initial?['lessons'] as List? ?? []).skip(1),
                  ],
                };
                final ok = await runAction(
                  context,
                  widget.store,
                  () => widget.initial == null
                      ? widget.store.createTeacherCourse(body)
                      : widget.store.editTeacherCourse(
                          widget.initial!['id'],
                          body,
                        ),
                );
                if (!ok || !context.mounted) return;
                Navigator.pop(context);
                toast(context, 'Class draft saved to your teacher studio.');
              },
        child: const Text('Save draft'),
      ),
    ],
  );
}
