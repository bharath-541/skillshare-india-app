import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/offline.dart' as offline;
import '../services/api_service.dart';
import '../services/payment_service.dart';
import '../utils/catalog.dart';
import '../models/app_models.dart';

class AppStore extends ChangeNotifier {
  final SharedPreferencesAsync prefs;
  final bool localOnly;
  final ApiClient api;
  List<Course> catalog = courses;
  Map<String, dynamic>? user;
  Map<String, dynamic> teacherAnalytics = {};
  bool paymentsConfigured = false;
  DateTime? planExpires;
  List<Map<String, dynamic>> paymentHistory = [];
  String? paymentMessage;
  bool _serverAccess = false;
  bool busy = false;
  bool initializing = true;
  bool get signedIn => localOnly || user != null;
  AppStore({
    SharedPreferencesAsync? preferences,
    this.localOnly = false,
    ApiClient? api,
  }) : prefs = preferences ?? SharedPreferencesAsync(),
       api = api ?? ApiClient() {
    if (!localOnly) {
      projects = [];
      members.clear();
    }
    _trialTicker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!_alive) return;
      if (!localOnly && !busy) {
        unawaited(refresh());
      } else if (trialStarted != null && plan == null) {
        notifyListeners();
      }
    });
  }
  late final Timer _trialTicker;
  final saved = <String>{};
  final enrolled = <String>{};
  final completed = <String, Set<int>>{};
  final bookings = <String>{};
  final downloads = <String, Map<String, dynamic>>{};
  final downloading = <String, double>{};
  final downloadErrors = <String, String>{};
  final members = <String>['You • Team owner'];
  final teacherCourses = <Map<String, String>>[];
  List<Project> projects = seedProjects();
  List<Workshop> workshops = [];
  DateTime? trialStarted;
  String? plan;
  String? persistenceError;
  int storageLimitMb = 250;
  Future<void> _writeQueue = Future.value();
  bool _alive = true;

  bool get hasAccess =>
      localOnly ? plan != null || trialDays > 0 : signedIn && _serverAccess;
  int get trialDays {
    if (trialStarted == null) return 0;
    final seconds = trialStarted!
        .add(const Duration(days: 7))
        .difference(DateTime.now())
        .inSeconds;
    return (seconds / 86400).ceil().clamp(0, 7);
  }

  int get usedBytes =>
      downloads.values.fold(0, (sum, d) => sum + (d['bytes'] as int));
  double progress(Course course) => course.lessons.isEmpty
      ? 0
      : (completed[course.id]?.length ?? 0) / course.lessons.length;
  Course course(String id) =>
      catalog.firstWhere((c) => c.id == id, orElse: () => catalog.first);

  Future<void> load() async {
    try {
      final text = await prefs.getString(
        localOnly ? 'skillshare_state_v1' : 'skillshare_cloud_cache_v1',
      );
      if (text != null) {
        final j = jsonDecode(text) as Map<String, dynamic>;
        if (!localOnly && j['userId'] != null) {
          user = j['user'] == null
              ? {'id': j['userId']}
              : Map<String, dynamic>.from(j['user']);
        }
        saved.addAll(List<String>.from(j['saved'] ?? []));
        enrolled.addAll(List<String>.from(j['enrolled'] ?? []));
        bookings.addAll(List<String>.from(j['bookings'] ?? []));
        (j['completed'] as Map<String, dynamic>? ?? {}).forEach((key, value) {
          completed[key] = Set<int>.from(value);
        });
        (j['downloads'] as Map<String, dynamic>? ?? {}).forEach((key, value) {
          downloads[key] = Map<String, dynamic>.from(value);
        });
        if (j['projects'] != null) {
          projects = (j['projects'] as List)
              .map((p) => Project.fromJson(Map<String, dynamic>.from(p)))
              .toList();
        }
        trialStarted = DateTime.tryParse(j['trialStarted'] ?? '');
        plan = j['plan'];
        storageLimitMb = j['storageLimitMb'] ?? 250;
        if (j['members'] != null) {
          members
            ..clear()
            ..addAll(List<String>.from(j['members']));
        }
        teacherCourses.addAll(
          (j['teacherCourses'] as List? ?? []).map(
            (e) => Map<String, String>.from(e),
          ),
        );
      }
      // Keep demo workshop dates stable across restarts.
      var epoch = await prefs.getString('workshop_epoch');
      if (epoch == null) {
        epoch = DateTime.now().toUtc().toIso8601String();
        await prefs.setString('workshop_epoch', epoch);
      }
      workshops = upcomingWorkshops(DateTime.parse(epoch));
      for (final id in downloads.keys.toList()) {
        if (!await offline.hasVideo(downloads[id]!['path'])) {
          downloads.remove(id);
        }
      }
    } catch (_) {
      persistenceError =
          'Local data could not be loaded. Your changes may not be saved.';
      workshops = upcomingWorkshops(DateTime.now().toUtc());
    }
    if (!localOnly) {
      // Cached data is never used to grant access before server validation.
      try {
        await api.restore();
      } catch (_) {
        persistenceError =
            'Your saved session could not be opened. Sign in again.';
      }
      if (api.token == null) _clearAccount();
      await refresh();
    }
    initializing = false;
    if (_alive) notifyListeners();
  }

  Future<void> refresh() async {
    if (localOnly) return;
    try {
      final data = Map<String, dynamic>.from(
        await api.request('GET', '/state'),
      );
      _apply(data);
      persistenceError = null;
      await persist();
    } on ApiException catch (e) {
      if (e.status == 401) {
        await api.setToken(null);
        _clearAccount();
      }
      persistenceError = e.message;
    }
    if (_alive) notifyListeners();
  }

  void _clearAccount() {
    user = null;
    _serverAccess = false;
    plan = null;
    trialStarted = null;
    saved.clear();
    enrolled.clear();
    completed.clear();
    bookings.clear();
    members.clear();
    teacherCourses.clear();
    downloads.clear();
    teacherAnalytics.clear();
    paymentHistory.clear();
    paymentMessage = null;
    planExpires = null;
  }

  void _apply(Map<String, dynamic> j) {
    final previousId = user?['id'];
    user = j['user'] == null ? null : Map<String, dynamic>.from(j['user']);
    if (previousId != user?['id']) downloads.clear();
    catalog = (j['courses'] as List)
        .map((c) => Course.fromJson(Map<String, dynamic>.from(c)))
        .toList();
    saved
      ..clear()
      ..addAll(List<String>.from(j['saved']));
    enrolled
      ..clear()
      ..addAll(List<String>.from(j['enrolled']));
    bookings
      ..clear()
      ..addAll(List<String>.from(j['bookings']));
    completed.clear();
    (j['completed'] as Map<String, dynamic>).forEach(
      (k, v) => completed[k] = Set<int>.from(v),
    );
    // Preserve references held by an open feedback dialog.
    final existing = previousId == user?['id']
        ? {for (final p in projects) p.id: p}
        : <String, Project>{};
    projects = (j['projects'] as List).map((data) {
      final json = Map<String, dynamic>.from(data);
      if (json['uploaded'] == true &&
          (json['image'] as String).startsWith('/api/')) {
        json['image'] = '${api.origin}${json['image']}';
      }
      final next = Project.fromJson(json);
      final old = existing[next.id];
      if (old == null) return next;
      old.likes = next.likes;
      old.liked = next.liked;
      old.comments
        ..clear()
        ..addAll(next.comments);
      return old;
    }).toList();
    workshops = (j['workshops'] as List)
        .map((w) => Workshop.fromJson(Map<String, dynamic>.from(w)))
        .toList();
    trialStarted = DateTime.tryParse(j['trialStarted'] ?? '');
    plan = j['plan'];
    _serverAccess = j['hasAccess'];
    paymentsConfigured = j['paymentsConfigured'];
    planExpires = DateTime.tryParse(j['planExpires'] ?? '');
    members
      ..clear()
      ..addAll(List<String>.from(j['members']));
    teacherCourses
      ..clear()
      ..addAll(
        (j['teacherCourses'] as List).map((c) => Map<String, String>.from(c)),
      );
  }

  Future<bool> authenticate(
    String email,
    String password, {
    String? name,
  }) async {
    busy = true;
    notifyListeners();
    try {
      final data = await api.request(
        'POST',
        name == null ? '/auth/login' : '/auth/register',
        {
          'email': email.trim(),
          'password': password,
          if (name != null) 'name': name.trim(),
        },
      );
      await api.setToken(data['token']);
      _clearAccount();
      await refresh();
      return user != null;
    } catch (e) {
      persistenceError = e.toString();
      return false;
    } finally {
      busy = false;
      if (_alive) notifyListeners();
    }
  }

  Future<bool> logout() async {
    try {
      await api.request('POST', '/auth/logout');
      await api.setToken(null);
      _clearAccount();
      await refresh();
      return true;
    } catch (e) {
      persistenceError = e.toString();
      if (_alive) notifyListeners();
      return false;
    }
  }

  Future<bool> _mutate(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (busy) return false;
    busy = true;
    notifyListeners();
    try {
      await api.request(method, path, body);
      await refresh();
      return persistenceError == null;
    } on ApiException catch (e) {
      persistenceError = e.message;
      if (e.status == 401) {
        await api.setToken(null);
        _clearAccount();
      }
      return false;
    } finally {
      busy = false;
      if (_alive) notifyListeners();
    }
  }

  Future<void> loadTeacherAnalytics() async {
    if (localOnly || !signedIn) return;
    try {
      teacherAnalytics = Map<String, dynamic>.from(
        await api.request('GET', '/teacher/analytics'),
      );
      if (_alive) notifyListeners();
    } catch (e) {
      persistenceError = e.toString();
    }
  }

  Future<bool> editTeacherCourse(String id, Map<String, dynamic> body) =>
      _mutate('PUT', '/teacher/courses/$id', body);

  Future<bool> publishCourse(String id) =>
      _mutate('POST', '/teacher/courses/$id/publish');

  Future<void> loadPayments() async {
    if (localOnly || !signedIn) return;
    try {
      paymentHistory = (await api.request('GET', '/payments/history') as List)
          .map((p) => Map<String, dynamic>.from(p))
          .toList();
      if (_alive) notifyListeners();
    } catch (e) {
      persistenceError = e.toString();
    }
  }

  Future<bool> purchasePlan(String name) async {
    if (busy) return false;
    busy = true;
    paymentMessage = null;
    notifyListeners();
    try {
      final order = Map<String, dynamic>.from(
        await api.request('POST', '/payments/orders', {'plan': name}),
      );
      final response = await openPayment({
        'key': order['keyId'],
        'order_id': order['orderId'],
        'amount': order['amount'],
        'currency': 'INR',
        'name': 'Skillshare India',
        'description': '$name creative membership',
        'prefill': {'name': user?['name'], 'email': user?['email']},
        'theme': {'color': '#102D35'},
        'timeout': 300,
      });
      await api.request('POST', '/payments/verify', response);
      await refresh();
      if (persistenceError != null) {
        paymentMessage = 'Payment verified. Refresh to load your membership.';
        return false;
      }
      paymentMessage = 'Payment verified. Your $name membership is active.';
      return true;
    } catch (e) {
      paymentMessage = e.toString();
      return false;
    } finally {
      await loadPayments();
      busy = false;
      if (_alive) notifyListeners();
    }
  }

  Future<bool> reconcilePayment(String id) async {
    if (busy) return false;
    busy = true;
    notifyListeners();
    try {
      final result = await api.request(
        'POST',
        '/payments/orders/$id/reconcile',
      );
      if (result['status'] != 'paid') {
        paymentMessage = result['message'];
        return false;
      }
      await refresh();
      await loadPayments();
      paymentMessage = 'Payment verified. Membership is active.';
      return true;
    } catch (e) {
      paymentMessage = e.toString();
      return false;
    } finally {
      busy = false;
      if (_alive) notifyListeners();
    }
  }

  Future<void> persist() {
    final snapshot = jsonEncode({
      'userId': user?['id'],
      'user': user,
      'saved': saved.toList(),
      'enrolled': enrolled.toList(),
      'bookings': bookings.toList(),
      'completed': completed.map((k, v) => MapEntry(k, v.toList())),
      'downloads': downloads,
      'projects': projects.map((p) => p.toJson()).toList(),
      'trialStarted': trialStarted?.toIso8601String(),
      'plan': plan,
      'members': members,
      'teacherCourses': teacherCourses,
      'storageLimitMb': storageLimitMb,
    });
    _writeQueue = _writeQueue.then((_) async {
      try {
        await prefs.setString(
          localOnly ? 'skillshare_state_v1' : 'skillshare_cloud_cache_v1',
          snapshot,
        );
        if (localOnly) persistenceError = null;
      } catch (_) {
        persistenceError = 'Storage is full or unavailable. This change is only saved for this session.';
      }
      if (_alive) notifyListeners();
    });
    return _writeQueue;
  }

  void _change() {
    notifyListeners();
    unawaited(persist());
  }

  Future<bool> toggleSaved(String id) async {
    if (!localOnly) {
      return _mutate(
        saved.contains(id) ? 'DELETE' : 'PUT',
        '/courses/$id/saved',
      );
    }
    if (!saved.add(id)) saved.remove(id);
    _change();
    return true;
  }

  Future<bool> enroll(String id) async {
    if (!localOnly) return _mutate('PUT', '/courses/$id/enrollment');
    enrolled.add(id);
    _change();
    return true;
  }

  Future<bool> complete(String id, int index) async {
    if (!localOnly) {
      return _mutate('PUT', '/courses/$id/chapters/$index/completion');
    }
    final c = course(id);
    if (index < 0 || index >= c.lessons.length) return false;
    enrolled.add(id);
    completed.putIfAbsent(id, () => {}).add(index);
    _change();
    return true;
  }

  Future<bool> startTrial() async {
    if (!localOnly) return _mutate('POST', '/membership/trial');
    if (trialStarted != null) return false;
    trialStarted = DateTime.now();
    _change();
    return true;
  }

  Future<bool> selectPlan(String value) async {
    if (!localOnly) return purchasePlan(value);
    plan = value;
    _change();
    return true;
  }

  Future<bool> cancelPlan() async {
    if (!localOnly) return false;
    plan = null;
    _change();
    return true;
  }

  Future<bool> toggleBooking(String id) async {
    if (!localOnly) {
      return _mutate(
        bookings.contains(id) ? 'DELETE' : 'PUT',
        '/workshops/$id/booking',
      );
    }
    if (!bookings.add(id)) bookings.remove(id);
    _change();
    return true;
  }

  Future<bool> like(Project p) async {
    if (!localOnly) {
      return _mutate(p.liked ? 'DELETE' : 'PUT', '/projects/${p.id}/like');
    }
    p.liked = !p.liked;
    p.likes += p.liked ? 1 : -1;
    _change();
    return true;
  }

  Future<bool> comment(Project p, String value) async {
    if (!localOnly) {
      return _mutate('POST', '/projects/${p.id}/comments', {'text': value});
    }
    if (value.trim().isEmpty) return false;
    p.comments.add('You: ${value.trim()}');
    _change();
    return true;
  }

  Future<bool> submit(Project p) async {
    if (!localOnly) {
      return _mutate('POST', '/projects', {
        'title': p.title,
        'description': p.description,
        'courseId': p.courseId,
        'image': p.image,
        'uploaded': p.uploaded,
      });
    }
    projects.insert(0, p);
    _change();
    return true;
  }

  Future<String?> addMember(String email) async {
    if (!localOnly) {
      return await _mutate('POST', '/team/members', {
            'email': email.trim().toLowerCase(),
          })
          ? null
          : persistenceError ?? 'Please wait and try again.';
    }
    if (plan != 'Team') return 'Choose the Team plan to add members.';
    if (members.length >= 5) return 'Your team has reached its 5-member limit.';
    final value = email.trim().toLowerCase();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
      return 'Enter a valid email address.';
    }
    if (members.contains(value)) {
      return 'This member already belongs to your team.';
    }
    members.add(value);
    _change();
    return null;
  }

  Future<bool> removeMember(String email) async {
    if (!localOnly) {
      return _mutate('DELETE', '/team/members/${Uri.encodeComponent(email)}');
    }
    if (email != members.first) members.remove(email);
    _change();
    return true;
  }

  Future<bool> createTeacherCourse(Map<String, dynamic> value) async {
    if (!localOnly) return _mutate('POST', '/teacher/courses', value);
    teacherCourses.add(value.map((k, v) => MapEntry(k, v.toString())));
    _change();
    return true;
  }

  void setStorageLimit(int value) {
    storageLimitMb = value;
    _change();
  }

  Future<void> download(Course course) async {
    if (downloading.containsKey(course.id) ||
        downloads.containsKey(course.id)) {
      return;
    }
    if (!hasAccess) {
      throw StateError(
        'Start your free trial or select a plan to download classes.',
      );
    }
    if (course.isExternal) {
      throw StateError(
        'This course is hosted by ${course.sourceName}. Use the provider’s official offline options instead.',
      );
    }
    if (!localOnly && !await enroll(course.id)) {
      downloadErrors[course.id] =
          persistenceError ?? 'Could not verify membership.';
      return;
    }
    final client = http.Client();
    downloading[course.id] = 0;
    downloadErrors.remove(course.id);
    notifyListeners();
    try {
      final response = await client
          .send(http.Request('GET', Uri.parse(course.lessons.first.videoUrl)))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw StateError('The video server is unavailable.');
      }
      final total = response.contentLength ?? 0;
      if (total + usedBytes > storageLimitMb * 1024 * 1024) {
        throw StateError(
          'Storage limit reached. Remove a download or increase your limit.',
        );
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 30),
      )) {
        builder.add(chunk);
        if (builder.length + usedBytes > storageLimitMb * 1024 * 1024) {
          throw StateError(
            'Storage limit reached. Remove a download or increase your limit.',
          );
        }
        downloading[course.id] = total > 0 ? builder.length / total : 0;
        if (_alive) notifyListeners();
      }
      final bytes = builder.takeBytes();
      final extension =
          Uri.parse(course.lessons.first.videoUrl).path
              .toLowerCase()
              .endsWith('.webm')
          ? 'webm'
          : 'mp4';
      final path = await offline.saveVideo(
        course.id,
        bytes,
        extension: extension,
      );
      downloads[course.id] = {'path': path, 'bytes': bytes.length};
      enrolled.add(course.id);
      await persist();
    } catch (e) {
      downloadErrors[course.id] = e is StateError
          ? e.message.toString()
          : 'Download failed. Check your internet connection and try again.';
    } finally {
      client.close();
      downloading.remove(course.id);
      if (_alive) notifyListeners();
    }
  }

  Future<void> removeDownload(String id) async {
    final d = downloads[id];
    if (d == null) return;
    await offline.deleteVideo(d['path']);
    downloads.remove(id);
    _change();
  }

  @override
  void dispose() {
    _trialTicker.cancel();
    _alive = false;
    api.close();
    super.dispose();
  }
}
