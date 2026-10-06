import 'dart:js_interop';
import 'dart:typed_data';

import 'package:video_player/video_player.dart';
import 'package:web/web.dart' as web;

const cacheName = 'skillshare-india-videos-v1';
final _objectUrls = <VideoPlayerController, String>{};
Future<String> saveVideo(
  String id,
  Uint8List bytes, {
  String extension = 'mp4',
}) async {
  final cache = await web.window.caches.open(cacheName).toDart;
  final key = '${web.window.location.origin}/offline/$id.$extension';
  final contentType = extension == 'webm' ? 'video/webm' : 'video/mp4';
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: contentType),
  );
  await cache.put(key.toJS, web.Response(blob)).toDart;
  return key;
}

Future<void> deleteVideo(String path) async {
  final cache = await web.window.caches.open(cacheName).toDart;
  await cache.delete(path.toJS).toDart;
}

Future<bool> hasVideo(String path) async {
  final cache = await web.window.caches.open(cacheName).toDart;
  return await cache.match(path.toJS).toDart != null;
}

Future<VideoPlayerController> offlineController(String path) async {
  final cache = await web.window.caches.open(cacheName).toDart;
  final response = await cache.match(path.toJS).toDart;
  if (response == null) {
    throw StateError(
      'Download has been removed by the browser. Download it again.',
    );
  }
  final blob = await response.blob().toDart;
  final url = web.URL.createObjectURL(blob);
  final controller = VideoPlayerController.networkUrl(Uri.parse(url));
  _objectUrls[controller] = url;
  return controller;
}

void releaseVideo(VideoPlayerController controller) {
  final url = _objectUrls.remove(controller);
  if (url != null) web.URL.revokeObjectURL(url);
}
