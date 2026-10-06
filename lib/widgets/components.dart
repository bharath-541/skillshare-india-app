import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../config/theme.dart';

void toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
  );

class SectionHeading extends StatelessWidget {
  final String title, subtitle;
  final Widget? action;
  const SectionHeading(
    this.title, {
    super.key,
    this.subtitle = '',
    this.action,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              if (subtitle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    subtitle,
                    style: const TextStyle(color: muted, fontSize: 14),
                  ),
                ),
            ],
          ),
        ),
        ?action,
      ],
    ),
  );
}

class Cover extends StatelessWidget {
  final String image;
  final double? height;
  final bool uploaded;
  const Cover(this.image, {super.key, this.height, this.uploaded = false});
  @override
  Widget build(BuildContext context) => uploaded && image.startsWith('http')
      ? Image.network(
          image,
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => SizedBox(
            height: height,
            child: const Center(child: Icon(Icons.broken_image_outlined)),
          ),
        )
      : uploaded
      ? Image.memory(
          base64Decode(image),
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
        )
      : Image.asset(
          'assets/images/$image.png',
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          alignment: image == 'design'
              ? const Alignment(0, -.4)
              : Alignment.center,
        );
}

class Avatar extends StatelessWidget {
  final String name;
  final double size;
  const Avatar(this.name, {super.key, this.size = 36});
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: size / 2,
    backgroundColor: paleMint,
    foregroundColor: ink,
    child: Text(
      name.split(' ').map((s) => s.isEmpty ? '' : s[0]).take(2).join(),
      style: TextStyle(fontSize: size / 3, fontWeight: FontWeight.w700),
    ),
  );
}

class Tag extends StatelessWidget {
  final String text;
  const Tag(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFF0F3F5),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final Widget? action;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 56),
    child: Center(
      child: Column(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: paleMint,
            child: Icon(icon, size: 30, color: ink),
          ),
          const SizedBox(height: 18),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted),
          ),
          if (action != null)
            Padding(padding: const EdgeInsets.only(top: 20), child: action!),
        ],
      ),
    ),
  );
}

class CourseCard extends StatelessWidget {
  final Course course;
  final bool saved;
  final VoidCallback onOpen, onSave;
  const CourseCard({
    super.key,
    required this.course,
    required this.saved,
    required this.onOpen,
    required this.onSave,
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
          border: Border.all(color: line),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(aspectRatio: 2.05, child: Cover(course.image)),
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ink.withValues(alpha: .9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      course.duration,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 0),
              child: Text(
                course.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.3,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Row(
                children: [
                  Avatar(course.teacher, size: 32),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          course.teacher,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          course.isExternal
                              ? 'Official free course · ${course.sourceName}'
                              : course.role,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 4, 6),
              child: Row(
                children: [
                  Tag(course.level),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (course.isExternal)
                        const Text(
                          'Free · Official source',
                          style: TextStyle(fontSize: 12),
                        )
                      else
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (course.rating > 0) ...[
                              const Icon(
                                Icons.star_rounded,
                                size: 16,
                                color: Color(0xFFEEAC15),
                              ),
                              const SizedBox(width: 3),
                            ],
                            Text(
                              course.rating > 0
                                  ? course.rating.toString()
                                  : 'New class',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      if (!course.isExternal)
                        Text(
                          course.students < 1000
                              ? '${course.students} ${course.students == 1 ? 'learner' : 'learners'}'
                              : '${(course.students / 1000).toStringAsFixed(1)}K learners',
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                    ],
                  ),
                  IconButton(
                    tooltip: saved ? 'Unsave class' : 'Save class',
                    onPressed: onSave,
                    icon: Icon(
                      saved ? Icons.bookmark : Icons.bookmark_border,
                      size: 19,
                      color: ink,
                    ),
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

class ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double minWidth;
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minWidth = 285,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = (constraints.maxWidth / minWidth).floor().clamp(1, 3);
      final width = (constraints.maxWidth - 20 * (count - 1)) / count;
      return Wrap(
        spacing: 20,
        runSpacing: 24,
        children: children
            .map((child) => SizedBox(width: width, child: child))
            .toList(),
      );
    },
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(12),
    ),
    child: child,
  );
}
