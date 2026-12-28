import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';

/// Clips of saved form checks, one MP4 per KET_QUA_PHAN_TICH_AI row, on this device only.
/// A member only ever gets the ids of their own checks from the API, so the id is enough
/// to keep two members of one device apart.
class ClipStore {
  const ClipStore({this.root});

  /// Test override of the app's own folder.
  final Directory? root;

  static const keepFor = Duration(days: 14);

  Future<Directory> _dir() async => Directory(
    '${(root ?? await getApplicationSupportDirectory()).path}/form_clips',
  );

  /// Copies [path] into the store as the clip of check [id].
  Future<void> save(String path, int id) async {
    final dir = await _dir();
    await dir.create(recursive: true);
    final copy = await File(path).copy('${dir.path}/$id.mp4');
    // A copy keeps the date of the original; the 14 days count from the day it was saved.
    await copy.setLastModified(DateTime.now());
  }

  Future<File?> find(int id) async {
    if (kIsWeb) return null;
    final file = File('${(await _dir()).path}/$id.mp4');
    return await file.exists() ? file : null;
  }

  /// Ids that still have a clip here.
  Future<Set<int>> ids() async {
    if (kIsWeb) return const {};
    final dir = await _dir();
    if (!await dir.exists()) return const {};
    return {
      await for (final f in dir.list())
        ?int.tryParse(f.uri.pathSegments.last.replaceFirst('.mp4', '')),
    };
  }

  /// Copies the clip of [id] into the device's Downloads folder and returns where it went.
  Future<String> export(int id, String name) async {
    final file = await find(id);
    if (file == null) {
      throw const FileSystemException('Clip không còn trên máy');
    }
    final to = await getDownloadsDirectory() ?? await _dir();
    await to.create(recursive: true);
    return (await file.copy('${to.path}${Platform.pathSeparator}$name')).path;
  }

  /// Deletes clips older than [keepFor], and recordings a crash left in the temp folder.
  Future<void> clean({DateTime? now, Directory? temp}) async {
    if (kIsWeb) return;
    final limit = (now ?? DateTime.now()).subtract(keepFor);
    final dir = await _dir();
    if (await dir.exists()) {
      await for (final f in dir.list()) {
        if (f is File && (await f.stat()).modified.isBefore(limit)) {
          await f.delete();
        }
      }
    }
    await for (final f in (temp ?? Directory.systemTemp).list()) {
      if (f is File && isRecording(f.path)) await deleteQuietly(f.path);
    }
  }

  /// camera_desktop's name for a recording; nothing else in the temp folder may be touched.
  static bool isRecording(String path) =>
      RegExp(r'[\\/]camera_desktop_video_\d+\.mp4$').hasMatch(path);
}

/// Deletes a recording nobody kept; a file still in use is picked up by the next [ClipStore.clean].
Future<void> deleteQuietly(String path) async {
  try {
    await File(path).delete();
  } on FileSystemException {
    // Left for the next clean.
  }
}
