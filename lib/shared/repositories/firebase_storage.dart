import 'dart:io';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

final firebaseStorageRepoProvider = Provider((ref) => FirebaseStorageRepo());

class FakeReference {
  final String publicUrl;
  FakeReference(this.publicUrl);
  Future<String> getDownloadURL() async => publicUrl;
}

class FakeTaskSnapshot {
  final FakeReference ref;
  FakeTaskSnapshot(this.ref);
}

class FakeUploadTask {
  final Future<FakeTaskSnapshot> _future;
  FakeUploadTask(this._future);

  Future<FakeTaskSnapshot> then<R>(FutureOr<R> Function(FakeTaskSnapshot) onValue, {Function? onError}) async {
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
  Stream<FakeTaskSnapshot>? get snapshotEvents => null;
}

class FirebaseStorageRepo {
  static const String _supabaseUrl = 'https://supabase.co';
  static const String _supabaseKey = 'sb_publishable_AIAwp8yLix1El8khEuv8Pg_kodHlyCe';
  static const String _bucket = 'media';

  Future<FakeUploadTask> uploadFileToFirebase(File file, String path) async {
    final future = _uploadToSupabase(file, path);
    return FakeUploadTask(future);
  }

  Future<FakeTaskSnapshot> _uploadToSupabase(File file, String path) async {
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
    return FakeTaskSnapshot(FakeReference(publicUrl));
  }
}
