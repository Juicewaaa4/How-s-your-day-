import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

/// Handles all Firebase Storage operations for PixelDay.
///
/// Follows the Repository Pattern — the UI layer never touches
/// [FirebaseStorage] directly.
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  final FirebaseStorage _storage = FirebaseStorage.instance;

  // ── Profile Picture ───────────────────────────────────────────────────────

  /// Uploads a profile picture to Firebase Storage and returns the
  /// public download URL.
  ///
  /// The image is stored at `profile_pictures/{uid}/avatar.jpg`.
  /// Using a fixed filename means repeated uploads cleanly overwrite
  /// the old photo without creating orphaned files.
  ///
  /// Throws a [StorageException] (wrapped in [Exception]) on failure.
  Future<String> uploadProfilePicture(String uid, File imageFile) async {
    try {
      // Reference: profile_pictures/{uid}/avatar.jpg
      final ref = _storage
          .ref()
          .child('profile_pictures')
          .child(uid)
          .child('avatar.jpg');

      // Set content type for correct browser/CDN handling
      final metadata = SettableMetadata(contentType: 'image/jpeg');

      // Upload and await completion
      final uploadTask = await ref.putFile(imageFile, metadata);

      // Verify the upload succeeded
      if (uploadTask.state != TaskState.success) {
        throw Exception('Upload did not complete successfully.');
      }

      // Return the permanent download URL
      final downloadUrl = await ref.getDownloadURL();
      return downloadUrl;
    } on FirebaseException catch (e) {
      throw Exception(
          '[StorageService] Firebase upload failed (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception('[StorageService] Unexpected error during upload: $e');
    }
  }

  // ── Generic File Upload ───────────────────────────────────────────────────

  /// Generic file upload to any [storagePath].
  ///
  /// Returns the download URL on success.
  /// Used internally — prefer [uploadProfilePicture] for profile photos.
  Future<String> uploadFile({
    required String storagePath,
    required File file,
    String contentType = 'application/octet-stream',
  }) async {
    try {
      final ref = _storage.ref().child(storagePath);
      final metadata = SettableMetadata(contentType: contentType);
      final task = await ref.putFile(file, metadata);

      if (task.state != TaskState.success) {
        throw Exception('Upload failed with state: ${task.state}');
      }

      return await ref.getDownloadURL();
    } on FirebaseException catch (e) {
      throw Exception(
          '[StorageService] Firebase error (${e.code}): ${e.message}');
    } catch (e) {
      throw Exception('[StorageService] Unexpected error: $e');
    }
  }

  // ── Delete ────────────────────────────────────────────────────────────────

  /// Deletes a file at the given [storagePath].
  ///
  /// Silently ignores "object not found" errors (safe to call on clean-up
  /// even if the file was never uploaded).
  Future<void> deleteFile(String storagePath) async {
    try {
      await _storage.ref().child(storagePath).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') {
        throw Exception(
            '[StorageService] Delete failed (${e.code}): ${e.message}');
      }
      // Silently ignore if file doesn't exist
    } catch (e) {
      throw Exception('[StorageService] Unexpected error during delete: $e');
    }
  }
}
