import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_failure.dart';

/// A file picked on device, ready to upload.
class UploadFile {
  const UploadFile({required this.bytes, required this.extension, required this.contentType});
  final Uint8List bytes;
  final String extension; // jpg | png | webp | pdf
  final String contentType;

  static const maxBytes = 5 * 1024 * 1024;
  bool get tooLarge => bytes.lengthInBytes >= maxBytes;

  /// SHA-256 of the content, used to spot the same prescription re-used
  /// across requests.
  String get sha256Hex => sha256.convert(bytes).toString();

  static UploadFile? fromNameAndBytes(String name, Uint8List bytes) {
    final ext = name.split('.').last.toLowerCase();
    // Validate by magic bytes, not just by extension.
    final type = _sniff(bytes);
    if (type == null) return null;
    final normalized = switch (type) {
      'image/jpeg' => 'jpg',
      'image/png' => 'png',
      'image/webp' => 'webp',
      'application/pdf' => 'pdf',
      _ => ext,
    };
    return UploadFile(bytes: bytes, extension: normalized, contentType: type);
  }

  static String? sniff(Uint8List b) => _sniff(b);

  static String? _sniff(Uint8List b) {
    if (b.length < 12) return null;
    if (b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
    if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
    if (b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 &&
        b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) {
      return 'image/webp';
    }
    if (b[0] == 0x25 && b[1] == 0x50 && b[2] == 0x44 && b[3] == 0x46) return 'application/pdf';
    return null;
  }
}

class StorageRepository {
  StorageRepository(this._storage, {this.onPrivateRead});
  final SupabaseStorageClient _storage;

  /// Called after someone other than the owner opened a medical/identity
  /// file, with (kind, refId): the server records it in the audit log
  /// (log_document_access). Best effort: never blocks or fails the view.
  final Future<void> Function(String kind, String refId)? onPrivateRead;
  final _logged = <String>{};

  void _audit(String bucket, String name) {
    final cb = onPrivateRead;
    if (cb == null) return;
    final parts = name.split('/'); // <owner>/<ref>/<i>  or  <owner>/<i>
    final (kind, ref) = switch (bucket) {
      'prescriptions' when parts.length == 3 => ('prescription', parts[1]),
      'donation-photos' when parts.length == 3 => ('donation_photo', parts[1]),
      'licenses' when parts.length == 2 => ('license', parts[0]),
      _ => ('', ''),
    };
    if (kind.isEmpty || !_logged.add('$kind:$ref')) return;
    cb(kind, ref).catchError((Object _) {});
  }

  /// Splits `bucket/rest/of/path` into the bucket id and the object path.
  static (String, String) _split(String path) {
    final i = path.indexOf('/');
    if (i <= 0) throw const AppFailure(FailureKind.generic, 'storage/bad-path');
    return (path.substring(0, i), path.substring(i + 1));
  }

  /// Uploads [files] as `{folder}/{index}` (folder starts with the bucket id,
  /// e.g. `prescriptions/<uid>/<requestId>`). The storage policies only allow
  /// these exact names, so the app never needs to list folders.
  Future<void> uploadAll(String folder, List<UploadFile> files) async {
    final (bucket, prefix) = _split('$folder/');
    // Prescriptions and licenses may be replaced (needs-info / re-submit);
    // donation photos are write-once.
    final upsert = bucket != 'donation-photos';
    try {
      for (var i = 0; i < files.length; i++) {
        final f = files[i];
        await _storage.from(bucket).uploadBinary(
              '$prefix$i',
              f.bytes,
              fileOptions: FileOptions(contentType: f.contentType, upsert: upsert, cacheControl: '0'),
            );
      }
    } catch (e, st) {
      throw AppFailure.from(e, st);
    }
  }

  /// Downloads a private file through the API; every read is checked by the
  /// storage policies. No public or long-lived link is ever created.
  Future<StoredFile> read(String path) async {
    try {
      final (bucket, name) = _split(path);
      final data = await _storage.from(bucket).download(name);
      _audit(bucket, name);
      return StoredFile(bytes: data, contentType: UploadFile.sniff(data) ?? '');
    } catch (e, st) {
      throw AppFailure.from(e, st);
    }
  }
}

class StoredFile {
  const StoredFile({required this.bytes, required this.contentType});
  final Uint8List bytes;
  final String contentType;
  bool get isPdf => contentType == 'application/pdf';
}
