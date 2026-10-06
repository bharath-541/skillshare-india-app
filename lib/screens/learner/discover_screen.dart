import 'package:flutter/material.dart';

import '../../providers/app_provider.dart';
import '../../utils/catalog.dart';
import '../../models/app_models.dart';
import '../../widgets/components.dart';
import '../../config/theme.dart';
import '../../services/action_service.dart';
import 'course_screen.dart';

void openCourse(BuildContext context, AppStore store, Course course) =>
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CourseScreen(store: store, course: course),
      ),
    );

class DiscoverScreen extends StatefulWidget {
  final AppStore store;
  final String query;
  final VoidCallback onLearning;
  const DiscoverScreen({
    super.key,
    required this.store,
    required this.query,
    required this.onLearning,
  });
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  String category = 'All classes', level = 'All levels';
  bool expanded = false;
  final classAnchor = GlobalKey();
  void explore() {
    setState(() {
      expanded = true;
      category = 'All classes';
    });
    if (classAnchor.currentContext != null) {
      Scrollable.ensureVisible(
        classAnchor.currentContext!,
        duration: const Duration(milliseconds: 350),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final filtered = s.catalog
        .where(
          (c) =>
              (category == 'All classes' || c.category == category) &&
              (level == 'All levels' || c.level == level) &&
              ('${c.title} ${c.teacher} ${c.category}'.toLowerCase().contains(
                widget.query.toLowerCase(),
              )),
        )
        .toList();
    final visible =
        expanded ||
            category != 'All classes' ||
            widget.query.isNotEmpty ||
            level != 'All levels'
        ? filtered
        : filtered.take(3).toList();
    final learning = s.catalog.where((c) => s.enrolled.contains(c.id)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.query.isEmpty)
          LayoutBuilder(
            builder: (context, box) {
              final small = box.maxWidth < 900;
              final copy = Padding(
                padding: EdgeInsets.all(small ? 20 : 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Make time for\nsomething creative.',
                      style: TextStyle(
                        fontSize: small
                            ? 28
                            : box.maxWidth > 1150
                            ? 46
                            : 38,
                        height: 1.08,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.1,
                        color: const Color(0xFF061E2C),
                      ),
                    ),
                    SizedBox(height: small ? 12 : 18),
                    const Text(
                      'Small lessons. Real projects. A world of possibility.',
                      style: TextStyle(fontSize: 15, height: 1.5),
                    ),
                    SizedBox(height: small ? 16 : 24),
                    Wrap(
                      spacing: 14,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: explore,
                          label: const Text('Explore classes'),
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          iconAlignment: IconAlignment.end,
                        ),
                        if (!small)
                          TextButton.icon(
                            onPressed: () => setState(() {
                              category = 'Design';
                              expanded = true;
                            }),
                            label: const Text('Find your next skill'),
                            icon: const Icon(Icons.arrow_forward, size: 18),
                            iconAlignment: IconAlignment.end,
                          ),
                      ],
                    ),
                  ],
                ),
              );
              return Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: paleMint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: small
                    ? Column(
                        children: [
                          copy,
                          SizedBox(height: 130, child: const Cover('hero')),
                        ],
                      )
                    : SizedBox(
                        height: 282,
                        child: Row(
                          children: [
                            Expanded(flex: 5, child: copy),
                            const Expanded(
                              flex: 5,
                              child: SizedBox.expand(child: Cover('hero')),
                            ),
                          ],
                        ),
                      ),
              );
            },
          ),
        const SizedBox(height: 18),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final name in categories)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(name),
                    selected: category == name,
                    showCheckmark: false,
                    selectedColor: paleMint,
                    backgroundColor: const Color(0xFFF0F3F5),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 13,
                      color: ink,
                      fontWeight: category == name
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                    onSelected: (_) => setState(() {
                      category = name;
                      expanded = true;
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        KeyedSubtree(
          key: classAnchor,
          child: SectionHeading(
            widget.query.isEmpty
                ? 'Find your next spark'
                : 'Results for “${widget.query}”',
            subtitle: widget.query.isEmpty
                ? 'Handpicked for your creative journey'
                : '${filtered.length} ${filtered.length == 1 ? 'class' : 'classes'} to explore',
            action: PopupMenuButton<String>(
              tooltip: 'Filter by skill level',
              initialValue: level,
              onSelected: (value) => setState(() => level = value),
              itemBuilder: (_) => [
                'All levels',
                'Beginner',
                'Intermediate',
                'Advanced',
              ].map((v) => PopupMenuItem(value: v, child: Text(v))).toList(),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    const Icon(Icons.tune, size: 18),
                    const SizedBox(width: 6),
                    if (MediaQuery.sizeOf(context).width > 650)
                      Text(level, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (visible.isEmpty)
          const EmptyState(
            icon: Icons.search_off,
            title: 'A different spark awaits',
            message: 'Try another search, category or skill level.',
          ),
        ResponsiveGrid(
          children: visible
              .map(
                (c) => CourseCard(
                  course: c,
                  saved: s.saved.contains(c.id),
                  onOpen: () => openCourse(context, s, c),
                  onSave: () =>
                      runAction(context, s, () => s.toggleSaved(c.id)),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 30),
        SectionHeading(
          'Keep the momentum going',
          subtitle: 'A little progress, a little every day.',
          action: TextButton(
            onPressed: widget.onLearning,
            child: const Text('View all →'),
          ),
        ),
        if (learning.isEmpty)
          Panel(
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: paleMint,
                  child: Icon(Icons.play_arrow, color: ink),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Text(
                    'Your next creative chapter starts with one class.',
                  ),
                ),
                TextButton(
                  onPressed: () => openCourse(context, s, s.catalog.first),
                  child: const Text('Start learning'),
                ),
              ],
            ),
          )
        else
          ResponsiveGrid(
            children: learning
                .take(3)
                .map(
                  (c) => LearningRow(
                    course: c,
                    progress: s.progress(c),
                    onTap: () => openCourse(context, s, c),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }
}

class LearningRow extends StatelessWidget {
  final Course course;
  final double progress;
  final VoidCallback onTap;
  const LearningRow({
    super.key,
    required this.course,
    required this.progress,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: SizedBox(
                width: 88,
                height: 82,
                child: Cover(course.image),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${(progress * 100).round()}% complete',
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress,
                    color: mint,
                    backgroundColor: line,
                    borderRadius: BorderRadius.circular(8),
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
