import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:skillshare_india/providers/app_provider.dart';
import 'package:skillshare_india/services/api_service.dart';

Map<String, dynamic> state({
  List<String> saved = const [],
  List<dynamic> projects = const [],
}) => {
  'user': {'id': 'one', 'name': 'Creator', 'email': 'creator@example.com'},
  'courses': [
    {
      'id': 'brand',
      'title': 'A server class',
      'category': 'Design',
      'level': 'Beginner',
      'teacher': 'Teacher',
      'role': 'Designer',
      'bio': 'A course creator.',
      'image': 'design',
      'description': 'Creative design practice.',
      'project': 'Design a cafe poster.',
      'lessons': [
        {
          'title': 'First chapter',
          'minutes': 10,
          'videoUrl': 'https://example.com/chapter.mp4',
        },
      ],
    },
  ],
  'saved': saved,
  'enrolled': [],
  'completed': {},
  'bookings': [],
  'projects': projects,
  'workshops': [],
  'trialStarted': null,
  'plan': null,
  'planExpires': null,
  'hasAccess': false,
  'paymentsConfigured': false,
  'members': ['Creator • Team owner'],
  'teacherCourses': [],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  test('server rejection keeps state unchanged; successful save reloads shared state', () async {
    var accepted = false;
    var reject = true;
    final calls = <String>[];
    final api = ApiClient(
      baseUrl: 'http://localhost:8000',
      client: MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'PUT') {
          expect(request.headers['authorization'], 'Bearer test-session');
          if (reject) {
            return http.Response(
              jsonEncode({'detail': 'Server rejected this change.'}),
              403,
            );
          }
          accepted = true;
          return http.Response('{"saved":true}', 200);
        }
        return http.Response(
          jsonEncode(state(saved: accepted ? ['brand'] : [])),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    api.token = 'test-session';
    final store = AppStore(api: api);
    addTearDown(store.dispose);
    await store.refresh();
    expect(store.catalog.first.title, 'A server class');
    expect(await store.toggleSaved('brand'), false);
    expect(store.saved, isEmpty);
    expect(store.persistenceError, 'Server rejected this change.');
    reject = false;
    expect(await store.toggleSaved('brand'), true);
    expect(store.saved, {'brand'});
    expect(calls.last, 'GET /api/state');
  });

  test(
    'an open feedback dialog keeps its reference while server comments refresh',
    () async {
      var comments = <String>[];
      final api = ApiClient(
        baseUrl: 'http://localhost:8000',
        client: MockClient((request) async {
          if (request.method == 'POST') {
            comments = ['Peer: Thoughtful colour choices.'];
            return http.Response('{"created":true}', 201);
          }
          return http.Response(
            jsonEncode(
              state(
                projects: [
                  {
                    'id': 'project-1',
                    'title': 'Cafe identity',
                    'author': 'Peer',
                    'mine': false,
                    'courseId': 'brand',
                    'description': 'A warm and playful cafe identity.',
                    'image': '/api/projects/project-1/image',
                    'uploaded': true,
                    'likes': 0,
                    'liked': false,
                    'comments': comments,
                  },
                ],
              ),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final store = AppStore(api: api);
      addTearDown(store.dispose);
      await store.refresh();
      final project = store.projects.first;
      expect(
        project.image,
        'http://localhost:8000/api/projects/project-1/image',
      );
      expect(await store.comment(project, 'Thoughtful colour choices.'), true);
      expect(identical(project, store.projects.first), true);
      expect(project.comments, ['Peer: Thoughtful colour choices.']);
      expect(project.mine, false);
    },
  );
}
