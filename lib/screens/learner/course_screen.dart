import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/app_provider.dart';
import '../../models/app_models.dart';
import '../../services/offline.dart' as offline;
import '../../widgets/components.dart';
import '../../config/theme.dart';
import '../../services/action_service.dart';
import 'projects_screen.dart';
import '../membership/membership_screen.dart';

class CourseScreen extends StatefulWidget {
  final AppStore store;
  final Course course;
  const CourseScreen({super.key, required this.store, required this.course});
  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  VideoPlayerController? player;
  int chapter = 0;
  bool loading = false;
  bool started = false;
  String? error;
  double speed = 1;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    final done = widget.store.completed[widget.course.id] ?? <int>{};
    chapter = List.generate(
      widget.course.lessons.length,
      (i) => i,
    ).firstWhere((i) => !done.contains(i), orElse: () => 0);
    started = widget.store.enrolled.contains(widget.course.id);
  }

  void updatePlayer() {
    if (mounted) setState(() {});
  }

  Future<void> play({int? lesson}) async {
    if (lesson != null && !widget.store.hasAccess && lesson > 0) {
      access();
      return;
    }
    final token = ++generation;
    if (lesson != null) chapter = lesson;
    setState(() {
      loading = true;
      error = null;
    });
    final old = player;
    player = null;
    old?.removeListener(updatePlayer);
    if (old != null) {
      await old.dispose();
      offline.releaseVideo(old);
    }
    VideoPlayerController? next;
    try {
      final download = widget.store.downloads[widget.course.id];
      next =
          download != null &&
              widget.course.lessons[chapter].videoUrl ==
                  widget.course.lessons.first.videoUrl
          ? await offline.offlineController(download['path'])
          : VideoPlayerController.networkUrl(
              Uri.parse(widget.course.lessons[lesson ?? chapter].videoUrl),
            );
      await next.initialize().timeout(const Duration(seconds: 25));
      if (!mounted || token != generation) {
        await next.dispose();
        offline.releaseVideo(next);
        return;
      }
      player = next;
      next.addListener(updatePlayer);
      await next.setPlaybackSpeed(speed);
      await next.play();
      setState(() => loading = false);
    } catch (_) {
      if (next != null) {
        await next.dispose();
        offline.releaseVideo(next);
      }
      if (mounted && token == generation) {
        setState(() {
          loading = false;
          error = 'Video could not load. Check your connection or download the sample for offline playback.';
        });
      }
    }
  }

  Future<void> access() async {
    if (widget.store.trialStarted == null && widget.store.plan == null) {
      if (!await runAction(
        context,
        widget.store,
        widget.store.startTrial,
        success: 'Your 7-day trial has started.',
      )) {
        return;
      }
      if (!mounted) return;
    } else if (!widget.store.hasAccess) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Membership')),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: MembershipScreen(store: widget.store),
            ),
          ),
        ),
      );
      return;
    }
    if (!await runAction(
          context,
          widget.store,
          () => widget.store.enroll(widget.course.id),
        ) ||
        !mounted) {
      return;
    }
    setState(() => started = true);
    unawaited(play(lesson: chapter));
  }

  Future<void> openProvider() async {
    final url = widget.course.sourceUrl;
    if (url == null) return;
    if (!await launchUrl(Uri.parse(url), mode: LaunchMode.platformDefault) &&
        mounted) {
      toast(context, 'Could not open the official course page.');
    }
  }

  Future<void> download() async {
    if (!widget.store.hasAccess) {
      toast(context, 'Start your free trial to download a class.');
      return;
    }
    await widget.store.download(widget.course);
    if (mounted && widget.store.downloadErrors[widget.course.id] != null) {
      toast(context, widget.store.downloadErrors[widget.course.id]!);
    }
  }

  @override
  void dispose() {
    generation++;
    final old = player;
    old?.removeListener(updatePlayer);
    if (old != null) {
      unawaited(old.dispose());
      offline.releaseVideo(old);
    }
    super.dispose();
  }

  Widget video() {
    final c = widget.course;
    if (c.isExternal) {
      return Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Cover(c.image, height: 190),
            const SizedBox(height: 18),
            Text(
              'Free course hosted by ${c.sourceName}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(c.sourceFact ?? 'Open the course on its official website.'),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: openProvider,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Play on official course site'),
            ),
            const SizedBox(height: 8),
            SelectableText(
              c.sourceUrl!,
              style: const TextStyle(color: muted, fontSize: 11),
            ),
            if (c.offlineNote != null) ...[
              const SizedBox(height: 12),
              Text(
                c.offlineNote!,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ],
        ),
      );
    }
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (player != null && player!.value.isInitialized)
                  ColoredBox(
                    color: Colors.black,
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: player!.value.aspectRatio,
                        child: VideoPlayer(player!),
                      ),
                    ),
                  )
                else
                  Cover(c.image, height: double.infinity),
                if (loading)
                  Container(
                    color: ink.withValues(alpha: .35),
                    child: const Center(
                      child: CircularProgressIndicator(color: mint),
                    ),
                  ),
                if (!loading && player == null && error == null)
                  FilledButton.icon(
                    onPressed: () => play(),
                    label: const Text('Watch class preview'),
                    icon: const Icon(Icons.play_arrow),
                  ),
                if (error != null)
                  Container(
                    color: ink.withValues(alpha: .9),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          error!,
                          style: const TextStyle(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => play(),
                          child: const Text('Retry video'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (player != null && player!.value.isInitialized)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: player!.value.isPlaying
                      ? 'Pause video'
                      : 'Play video',
                  onPressed: () {
                    player!.value.isPlaying ? player!.pause() : player!.play();
                  },
                  icon: Icon(
                    player!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                  ),
                ),
                Expanded(
                  child: VideoProgressIndicator(
                    player!,
                    allowScrubbing: true,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    colors: const VideoProgressColors(
                      playedColor: mint,
                      bufferedColor: paleMint,
                      backgroundColor: line,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${player!.value.position.inSeconds}s / ${player!.value.duration.inSeconds}s',
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
                PopupMenuButton<double>(
                  tooltip: 'Playback speed',
                  onSelected: (value) {
                    setState(() => speed = value);
                    player!.setPlaybackSpeed(value);
                  },
                  itemBuilder: (_) => [.75, 1.0, 1.25, 1.5, 2.0]
                      .map((v) => PopupMenuItem(value: v, child: Text('${v}x')))
                      .toList(),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${speed}x',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            widget.course.lessons.every(
                  (lesson) => lesson.videoUrl == sampleVideo,
                )
                ? 'Demo footage: a short sample video is used for previews and every chapter.'
                : 'Chapter videos are provided by the course creator.',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
        ),
        if (widget.course.mediaAttribution != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              widget.course.mediaAttribution!,
              style: const TextStyle(fontSize: 12, color: muted),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              if (widget.course.mediaSourceUrl case final url?)
                TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse(url)),
                  icon: const Icon(Icons.open_in_new, size: 14),
                  label: const Text('Video source'),
                ),
              if (widget.course.mediaLicenseUrl case final url?)
                TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse(url)),
                  icon: const Icon(Icons.policy_outlined, size: 14),
                  label: const Text('License'),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget syllabus() {
    final c = widget.course;
    final s = widget.store;
    if (c.isExternal) {
      return Panel(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Official course outline',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            if (c.providerSyllabus.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final item in c.providerSyllabus)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.play_circle_outline, size: 20),
                  title: Text(item, style: const TextStyle(fontSize: 13)),
                ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                c.sourceFact ?? 'Course materials are on the provider site.',
              ),
            ],
          ],
        ),
      );
    }
    return Panel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Class chapters',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                ),
              ),
              Text(
                c.duration,
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: s.progress(c),
            color: mint,
            backgroundColor: line,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 8),
          Text(
            '${s.completed[c.id]?.length ?? 0} of ${c.lessons.length} chapters completed',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < c.lessons.length; i++)
            Material(
              color: chapter == i ? paleMint : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                leading: Icon(
                  s.completed[c.id]?.contains(i) ?? false
                      ? Icons.check_circle
                      : Icons.play_circle_outline,
                  color: s.completed[c.id]?.contains(i) ?? false
                      ? const Color(0xFF009A71)
                      : muted,
                  size: 20,
                ),
                title: Text(
                  c.lessons[i].title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  '${c.lessons[i].minutes} min',
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
                onTap: () async {
                  if (!s.hasAccess && i > 0) {
                    access();
                    return;
                  }
                  if (s.hasAccess) {
                    if (!await runAction(context, s, () => s.enroll(c.id)) ||
                        !mounted) {
                      return;
                    }
                    started = true;
                  }
                  play(lesson: i);
                },
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final s = widget.store;
      final c = s.course(widget.course.id);
      final small = MediaQuery.sizeOf(context).width < 900;
      final actions = c.isExternal
          ? Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: openProvider,
                  icon: const Icon(Icons.open_in_new, size: 19),
                  label: const Text('Start free course'),
                ),
                OutlinedButton.icon(
                  onPressed: () => runAction(
                    context,
                    s,
                    () => s.toggleSaved(c.id),
                    success: 'Course saved.',
                  ),
                  icon: Icon(
                    s.saved.contains(c.id)
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                    size: 19,
                  ),
                  label: Text(s.saved.contains(c.id) ? 'Saved' : 'Save course'),
                ),
              ],
            )
          : Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: access,
                  icon: const Icon(Icons.play_arrow, size: 19),
                  label: Text(
                    s.hasAccess
                        ? 'Continue learning'
                        : s.trialStarted == null
                        ? 'Start free trial & learn'
                        : 'Choose a plan',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed:
                      s.downloads.containsKey(c.id) ||
                          s.downloading.containsKey(c.id)
                      ? null
                      : download,
                  icon: Icon(
                    s.downloads.containsKey(c.id)
                        ? Icons.check_circle_outline
                        : Icons.download_outlined,
                    size: 19,
                  ),
                  label: Text(
                    s.downloads.containsKey(c.id)
                        ? 'Available offline'
                        : s.downloading.containsKey(c.id)
                        ? 'Downloading ${(s.downloading[c.id]! * 100).round()}%'
                        : 'Download class sample',
                  ),
                ),
                if (started && s.hasAccess && player != null)
                  OutlinedButton.icon(
                    onPressed: s.busy
                        ? null
                        : () async {
                            if (!await runAction(
                                  context,
                                  s,
                                  () => s.complete(c.id, chapter),
                                ) ||
                                !context.mounted) {
                              return;
                            }
                            if (chapter + 1 < c.lessons.length) {
                              play(lesson: chapter + 1);
                            } else {
                              toast(
                                context,
                                'Class complete! Bring it to life with your project.',
                              );
                            }
                          },
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Complete chapter'),
                  ),
              ],
            );
      return Scaffold(
        appBar: AppBar(
          backgroundColor: canvas,
          title: const Text(
            'Your next creative chapter',
            style: TextStyle(fontSize: 15),
          ),
          actions: [
            IconButton(
              tooltip: s.saved.contains(c.id) ? 'Unsave class' : 'Save class',
              onPressed: () => runAction(context, s, () => s.toggleSaved(c.id)),
              icon: Icon(
                s.saved.contains(c.id) ? Icons.bookmark : Icons.bookmark_border,
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      Tag(c.category),
                      Tag(c.level),
                      Tag(c.duration),
                      if (c.isExternal) const Tag('Free · official'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    c.title,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    c.isExternal
                        ? 'Official learning material · ${c.sourceName}'
                        : 'With ${c.teacher} · ${c.students} students${c.rating > 0 ? ' · ★ ${c.rating}' : ' · New class'}',
                    style: const TextStyle(color: muted),
                  ),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, box) => box.maxWidth > 850
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 7, child: video()),
                              const SizedBox(width: 24),
                              Expanded(flex: 3, child: syllabus()),
                            ],
                          )
                        : Column(
                            children: [
                              video(),
                              const SizedBox(height: 20),
                              actions,
                              const SizedBox(height: 24),
                              syllabus(),
                            ],
                          ),
                  ),
                  const SizedBox(height: 20),
                  if (!small) actions,
                  const SizedBox(height: 32),
                  const SectionHeading('About this class'),
                  Text(
                    c.description,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 32),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Make it yours',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          c.project,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () =>
                              showSubmission(context, s, courseId: c.id),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Share your project'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  SectionHeading(
                    c.isExternal ? 'Course provider' : 'Meet your teacher',
                    subtitle: c.role,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Avatar(c.teacher, size: 60),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.teacher,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(c.bio),
                            const SizedBox(height: 12),
                            if (!c.isExternal)
                              Text(
                                '${c.students} students learning with ${c.teacher.split(' ').first}',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  const SectionHeading(
                    'Made by the community',
                    subtitle: 'Student project examples · Sample gallery',
                  ),
                  ResponsiveGrid(
                    children: s.projects
                        .where((p) => p.courseId == c.id)
                        .take(3)
                        .map(
                          (p) => ProjectTile(
                            project: p,
                            store: s,
                            onOpen: () => showProject(context, s, p),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 32),
                  const SectionHeading(
                    'A little encouragement',
                    subtitle: 'Sample student testimonials',
                  ),
                  const Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '★★★★★',
                          style: TextStyle(
                            color: Color(0xFFDB9C13),
                            fontSize: 20,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '“The project helped me turn ideas into something I could actually share. Clear lessons and a welcoming place to begin.”',
                          style: TextStyle(fontSize: 16, height: 1.6),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Neha K. · Creative learner',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
