import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:skillshare_india/providers/app_provider.dart';
import 'package:skillshare_india/utils/catalog.dart';
import 'package:skillshare_india/models/app_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppStore store;
  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = AppStore(localOnly: true);
    await store.load();
  });
  tearDown(() => store.dispose());

  test('progress, projects, feedback and bookings survive a restart', () async {
    store.startTrial();
    store.enroll('brand');
    store.complete('brand', 0);
    store.complete('brand', 0);
    store.complete('brand', 1);
    store.complete('brand', 99);
    store.toggleSaved('street');
    store.toggleBooking('w1');
    final project = Project(
      id: 'test',
      title: 'My poster',
      author: 'You',
      courseId: 'brand',
      description: 'A thoughtful local café identity',
      image: 'design',
    );
    store.submit(project);
    store.like(project);
    store.comment(project, 'I would explore a second colour palette.');
    await store.persist();
    final restored = AppStore(localOnly: true);
    await restored.load();
    expect(restored.completed['brand'], {0, 1});
    expect(restored.progress(courses.first), closeTo(2 / 7, .001));
    expect(restored.saved, contains('street'));
    expect(restored.bookings, contains('w1'));
    expect(restored.projects.first.author, 'You');
    expect(restored.projects.first.likes, 1);
    expect(restored.projects.first.comments, hasLength(1));
    expect(restored.hasAccess, true);
    expect(restored.workshops.first.date, store.workshops.first.date);
    restored.dispose();
  });

  test('expired trial cannot be restarted; demo plans grant access', () async {
    store.trialStarted = DateTime.now().subtract(const Duration(days: 8));
    final started = store.trialStarted;
    store.startTrial();
    expect(store.trialStarted, started);
    expect(store.trialDays, 0);
    expect(store.hasAccess, false);
    store.selectPlan('Annual');
    expect(store.hasAccess, true);
    store.cancelPlan();
    expect(store.hasAccess, false);
    await store.persist();
  });

  test('team seats enforce plan, email uniqueness and five members', () async {
    expect(await store.addMember('one@example.com'), isNotNull);
    store.selectPlan('Team');
    expect(await store.addMember('invalid'), isNotNull);
    expect(await store.addMember(' ONE@EXAMPLE.COM '), isNull);
    expect(await store.addMember('one@example.com'), isNotNull);
    for (var i = 2; i <= 4; i++) {
      expect(await store.addMember('creator$i@example.com'), isNull);
    }
    expect(store.members, hasLength(5));
    expect(await store.addMember('six@example.com'), isNotNull);
    store.removeMember(store.members.first);
    expect(store.members, hasLength(5));
    store.removeMember('one@example.com');
    expect(await store.addMember('replacement@example.com'), isNull);
    await store.persist();
  });

  test('download refuses access before making a network request', () async {
    await expectLater(store.download(courses.first), throwsStateError);
    expect(store.downloading, isEmpty);
    expect(store.downloads, isEmpty);
  });
}
