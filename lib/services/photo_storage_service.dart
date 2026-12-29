import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class LocalPhotoStats {
  const LocalPhotoStats({
    required this.count,
    required this.totalBytes,
  });

  final int count;
  final int totalBytes;

  String get formattedSize {
    if (totalBytes < 1024) return '$totalBytes B';
    if (totalBytes < 1024 * 1024) {
      return '${(totalBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Stores warranty cards & receipt photos exclusively inside the app's local
/// documents directory (never uploaded to any server).
class PhotoStorageService {
  PhotoStorageService._();

  static const String _folderName = 'iemaint_photos';

  static Future<Directory> _photoDir() async {
    final doc = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(doc.path, _folderName));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<String?> pickAndSave(ImageSource source) async {
    if (kIsWeb) return null;
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final dir = await _photoDir();
    final ext = p.extension(picked.path).toLowerCase();
    final safeExt = (ext == '.png' || ext == '.jpg' || ext == '.jpeg')
        ? ext
        : '.jpg';
    final fileName = 'memo_${DateTime.now().microsecondsSinceEpoch}$safeExt';
    final target = File(p.join(dir.path, fileName));
    final bytes = await picked.readAsBytes();
    await target.writeAsBytes(bytes);
    return target.path;
  }

  static Future<void> deleteLocalFile(String path) async {
    if (kIsWeb || path.trim().isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors.
    }
  }

  static Future<LocalPhotoStats> computeStats(Iterable<String> paths) async {
    if (kIsWeb) {
      return const LocalPhotoStats(count: 0, totalBytes: 0);
    }
    var count = 0;
    var totalBytes = 0;
    for (final rawPath in paths) {
      if (rawPath.trim().isEmpty) continue;
      try {
        final f = File(rawPath);
        if (await f.exists()) {
          count++;
          totalBytes += await f.length();
        }
      } catch (_) {
        // Ignore unreadable entries.
      }
    }
    return LocalPhotoStats(count: count, totalBytes: totalBytes);
  }
}
