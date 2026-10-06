import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:skillshare_india/providers/app_provider.dart';
import 'package:skillshare_india/utils/catalog.dart';
import 'package:skillshare_india/models/app_models.dart';
import 'package:skillshare_india/main.dart';
import 'package:skillshare_india/screens/learner/course_screen.dart';
import 'package:skillshare_india/screens/learner/discover_screen.dart';
import 'package:skillshare_india/screens/learner/downloads_screen.dart';
import 'package:skillshare_india/screens/learner/learning_screen.dart';
import 'package:skillshare_india/screens/membership/membership_screen.dart';
import 'package:skillshare_india/screens/learner/projects_screen.dart';
import 'package:skillshare_india/screens/creator/teacher_screen.dart';
import 'package:skillshare_india/screens/learner/workshops_screen.dart';
import 'package:skillshare_india/config/theme.dart';
import 'package:skillshare_india/screens/auth/account_screen.dart';

void main() {
  late AppStore store;
  setUp(() async {
    final font = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
    await font.load();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = AppStore(localOnly: true);
    await store.load();
  });
  tearDown(() => store.dispose());

  for (final size in [
    const Size(320, 780),
    const Size(390, 844),
    const Size(1440, 900),
  ]) {
    testWidgets('all screens render without layout errors at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = courses.first;
      store.catalog = [
        Course(
          id: c.id,
          title: c.title,
          category: c.category,
          level: c.level,
          teacher: c.teacher,
          role: c.role,
          bio: c.bio,
          image: c.image,
          description: c.description,
          project: c.project,
          students: 1,
          rating: 0,
          lessons: c.lessons,
        ),
        ...courses.skip(1),
      ];
      final screens = [
        DiscoverScreen(store: store, query: '', onLearning: () {}),
        LearningScreen(store: store, onDiscover: () {}),
        ProjectsScreen(store: store),
        WorkshopsScreen(store: store, onMembership: () {}),
        DownloadsScreen(store: store, onDiscover: () {}, onMembership: () {}),
        MembershipScreen(store: store),
        TeacherScreen(store: store),
      ];
      for (final screen in screens) {
        await tester.pumpWidget(
          MaterialApp(
            theme: appTheme(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: screen,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: screen.runtimeType.toString(),
        );
      }
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(),
          home: CourseScreen(store: store, course: courses.first),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'CourseScreen');
    });
  }
  testWidgets('sign-in, sign-up and teacher form fit a 320px phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final remote = AppStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(body: AccountDialog(store: remote)),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Your name'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(body: TeacherDraftDialog(store: store)),
      ),
    );
    remote.dispose();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('sidebar fits a short desktop viewport', (tester) async {
    tester.view.physicalSize = const Size(1200, 650);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(SkillshareApp(store: store));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('official free courses link to their provider', (tester) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final official = Course(
      id: 'free_test',
      title: 'Graphic design essentials',
      category: 'Design',
      level: 'Beginner',
      teacher: 'Canva Design School',
      role: 'Official free course',
      bio: 'Official course source.',
      image: 'design',
      description: 'Learn design fundamentals.',
      project: 'Create a café mood board.',
      students: 0,
      rating: 0,
      lessons: [Lesson('Complete the official course', 53)],
      sourceUrl: 'https://www.canva.com/design-school/courses/graphic-design-essentials/',
      sourceName: 'Canva Design School',
      sourceFact: '53 minutes · 10 lessons',
      providerSyllabus: const ['Design elements', 'Color theory'],
    );
    store.catalog = [...store.catalog, official];
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: CourseScreen(store: store, course: official),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Play on official course site'), findsOneWidget);
    expect(find.text(official.sourceUrl!), findsOneWidget);
    expect(find.text('Download class sample'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('openly licensed video shows its attribution and download', (
    tester,
  ) async {
    final licensed = Course(
      id: 'cc_video_cuttool',
      title: 'A quick video-editing demo',
      category: 'Design',
      level: 'Beginner',
      teacher: 'Binetaa',
      role: 'VideoCutTool creator',
      bio: 'Wikimedia Commons contributor.',
      image: 'design',
      description: 'A short video-trimming demonstration.',
      project: 'Trim one of your own clips.',
      students: 0,
      rating: 0,
      lessons: [
        Lesson(
          'Trim a clip with VideoCutTool',
          1,
          videoUrl: 'https://upload.wikimedia.org/wikipedia/commons/4/43/VideoCutTool_Demonstration.webm',
        ),
      ],
      mediaAttribution: '“VideoCutTool Demonstration” by Binetaa · CC BY-SA 4.0 · used unchanged.',
      mediaSourceUrl: 'https://commons.wikimedia.org/wiki/File:VideoCutTool_Demonstration.webm',
      mediaLicenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: CourseScreen(store: store, course: licensed),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('by Binetaa · CC BY-SA 4.0'), findsOneWidget);
    expect(find.text('Video source'), findsOneWidget);
    expect(find.text('License'), findsOneWidget);
    expect(find.text('Download class sample'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('a valid project submission appears in the local gallery', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(),
        home: Scaffold(
          body: SingleChildScrollView(child: ProjectsScreen(store: store)),
        ),
      ),
    );
    await tester.tap(find.text('Share your project'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'A brand for Sunday');
    await tester.enterText(
      fields.at(1),
      'I designed a warm visual identity for a neighbourhood café.',
    );
    await tester.ensureVisible(find.text('Share project'));
    await tester.tap(find.text('Share project'));
    await tester.pumpAndSettle();
    expect(store.projects.first.title, 'A brand for Sunday');
    expect(store.projects.first.author, 'You');
    expect(tester.takeException(), isNull);
  });
}
