import 'package:flutter/material.dart';

import '../../providers/app_provider.dart';
import '../../widgets/components.dart';
import 'discover_screen.dart';

class LearningScreen extends StatefulWidget {
  final AppStore store;
  final VoidCallback onDiscover;
  const LearningScreen({
    super.key,
    required this.store,
    required this.onDiscover,
  });
  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final list = s.catalog
        .where(
          (c) => tab == 2
              ? s.saved.contains(c.id)
              : s.enrolled.contains(c.id) &&
                    (tab == 1 ? s.progress(c) == 1 : s.progress(c) < 1),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(
          'Your creative practice',
          subtitle: 'Pick up where you left off. Every lesson counts.',
        ),
        Wrap(
          spacing: 10,
          children: [
            for (var i = 0; i < 3; i++)
              ChoiceChip(
                label: Text(['In progress', 'Completed', 'Saved classes'][i]),
                selected: tab == i,
                onSelected: (_) => setState(() => tab = i),
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (list.isEmpty)
          EmptyState(
            icon: Icons.menu_book_outlined,
            title: tab == 2
                ? 'Save a little inspiration'
                : tab == 1
                ? 'Your first finish is ahead'
                : 'Start something creative',
            message: tab == 2
                ? 'Tap the bookmark on a class to keep it here.'
                : 'Explore a class and start your next project.',
            action: FilledButton(
              onPressed: widget.onDiscover,
              child: const Text('Discover classes'),
            ),
          ),
        ResponsiveGrid(
          children: list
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
