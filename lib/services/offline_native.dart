import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

Future<String> saveVideo(
  String id,
  Uint8List bytes, {
  String extension = 'mp4',
}) async {
  final root = await getApplicationSupportDirectory();
  final dir = Directory('${root.path}/offline');
  await dir.create(recursive: true);
  final file = File('${dir.path}/$id.$extension');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

Future<void> deleteVideo(String path) async {
  final file = File(path);
  if (await file.exists()) await file.delete();
}

Future<bool> hasVideo(String path) => File(path).exists();
Future<VideoPlayerController> offlineController(String path) async =>
    VideoPlayerController.file(File(path));
void releaseVideo(VideoPlayerController controller) {}
