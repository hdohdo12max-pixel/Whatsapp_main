import 'dart:io';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

final firebaseStorageRepoProvider = Provider((ref) => FirebaseStorageRepo());

class Reference {
  final String publicUrl;
  Reference(this.publicUrl);
  Future<String> getDownloadURL() async => publicUrl;
}

enum TaskState { paused, running, success, canceled, error }

class TaskSnapshot {
  final Reference ref;
  final int bytesTransferred;
  final int totalBytes;
  final TaskState state;
  TaskSnapshot(
    this.ref, {
    this.bytesTransferred = 100,
    this.totalBytes = 100,
    this.state = TaskState.success,
  });
}

class UploadTask {
  final Future<TaskSnapshot> _future;
  final Reference ref;
  UploadTask(this._future, this.ref);

  Future<TaskSnapshot> then<R>(FutureOr<R> Function(TaskSnapshot) onValue, {Function? onError}) async {
    try {
      final snap = await _future;
      await onValue(snap);
      return snap;
    } catch (e) {
      if (onError != null) onError(e);
      rethrow;
    }
  }

  Future<void> cancel() async {}
  Stream<TaskSnapshot>? get snapshotEvents => null;
}


class DownloadTask {
  final Future<TaskSnapshot> _future;
  DownloadTask(this._future);

  Future<TaskSnapshot> then<R>(FutureOr<R> Function(TaskSnapshot) onValue, {Function? onError}) async {
    try {
      final snap = await _future;
      await onValue(snap);
      return snap;
    } catch (e) {
      if (onError != null) onError(e);
      rethrow;
    }
  }

  Future<void> cancel() async {}
  Stream<TaskSnapshot>? get snapshotEvents => null;
}

class FirebaseStorageRepo {
  static const String _supabaseUrl = 'https://supabase.co';
  static const String _supabaseKey = 'sb_publishable_AIAwp8yLix1El8khEuv8Pg_kodHlyCe';
  static const String _bucket = 'media';

  Future<UploadTask> uploadFileToFirebase(File file, String path) async {
    final future = _uploadToSupabase(file, path);
    return UploadTask(future, Reference(_lastUrl(path)));
  }

  String _lastUrl(String path) => "$_supabaseUrl/storage/v1/object/public/$_bucket/${path.startsWith("/") ? path.substring(1) : path}";

  Future<TaskSnapshot> _uploadToSupabase(File file, String path) async {
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    final uploadUri = Uri.parse('$_supabaseUrl/storage/v1/object/$_bucket/$cleanPath');
    final bytes = await file.readAsBytes();

    final response = await http.post(
      uploadUri,
      headers: {
        'Authorization': 'Bearer $_supabaseKey',
        'apikey': _supabaseKey,
        'Content-Type': 'application/octet-stream',
        'x-upsert': 'true',
      },
      body: bytes,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Supabase upload failed: ${response.statusCode} ${response.body}');
    }

    final publicUrl = '$_supabaseUrl/storage/v1/object/public/$_bucket/$cleanPath';
    return TaskSnapshot(Reference(publicUrl));
  }

  Future<DownloadTask> downloadFileFromFirebase(String url, String path) async {
    final future = _downloadFromUrl(url, path);
    return DownloadTask(future);
  }

  Future<TaskSnapshot> _downloadFromUrl(String url, String path) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('Download failed: ${response.statusCode}');
    }
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(response.bodyBytes);
    return TaskSnapshot(
      Reference(url),
      bytesTransferred: response.bodyBytes.length,
      totalBytes: response.bodyBytes.length,
    );
  }
}
