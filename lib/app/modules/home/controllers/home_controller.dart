import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../data/models/note_model.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/fcm_service.dart';
import 'dart:io';

class HomeController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final FirestoreService _firestoreService = Get.find<FirestoreService>();
  final StorageService _storageService = Get.find<StorageService>();
  final FcmService _fcmService = Get.find<FcmService>();

  var notes = <NoteModel>[].obs;
  var isLoading = true.obs;
  var isUploading = false.obs;

  final titleController = TextEditingController();
  final contentController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();
  var selectedImagePath = ''.obs;
  var selectedImageFile = Rx<File?>(null);

  @override
  void onInit() {
    super.onInit();
    _loadNotes();
    _setupFCMTopics();
  }

  void _loadNotes() {
    String? userId = _authService.currentUser?.uid;
    if (userId != null) {
      notes.bindStream(_firestoreService.getNotesForUser(userId));

      ever(notes, (_) => isLoading.value = false);
    } else {
      _authService.signOut();
      Get.offAllNamed('/auth');
    }
  }

  void _setupFCMTopics() async {
    String? userId = _authService.currentUser?.uid;
    if (userId != null) {
      await _fcmService.subscribeToTopic('user_$userId');

      await _fcmService.subscribeToTopic('all_users');
    }
  }

  Future<void> pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        selectedImagePath.value = image.path;
        selectedImageFile.value = File(image.path);
        Get.snackbar(
          'Sukses',
          'Gambar berhasil dipilih',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal memilih gambar: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void clearSelectedImage() {
    selectedImagePath.value = '';
    selectedImageFile.value = null;
  }

  Future<void> addNote() async {
    if (titleController.text.isEmpty) {
      Get.snackbar(
        'Error',
        'Judul tidak boleh kosong',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (contentController.text.isEmpty) {
      Get.snackbar(
        'Error',
        'Isi catatan tidak boleh kosong',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    String? userId = _authService.currentUser?.uid;
    if (userId == null) return;

    try {
      isLoading.value = true;

      String? imageUrl;

      if (selectedImageFile.value != null) {
        isUploading.value = true;
        imageUrl = await _storageService.uploadImage(
          selectedImageFile.value!,
          userId,
        );
        isUploading.value = false;
      }

      NoteModel newNote = NoteModel(
        title: titleController.text.trim(),
        content: contentController.text.trim(),
        imageUrl: imageUrl,
        createdAt: DateTime.now(),
        userId: userId,
      );

      await _firestoreService.addNote(newNote);

      titleController.clear();
      contentController.clear();
      clearSelectedImage();

      Get.back();

      Get.snackbar(
        'Sukses',
        'Catatan berhasil ditambahkan',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal menambah catatan: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateNote(
    NoteModel note,
    String newTitle,
    String newContent,
  ) async {
    try {
      await _firestoreService.updateNote(note.id!, {
        'title': newTitle,
        'content': newContent,
      });

      Get.snackbar(
        'Sukses',
        'Catatan berhasil diperbarui',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal memperbarui catatan: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> deleteNote(String noteId) async {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus Catatan'),
        content: const Text('Apakah Anda yakin ingin menghapus catatan ini?'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              await _firestoreService.deleteNote(noteId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> logout() async {
    Get.dialog(
      AlertDialog(
        title: const Text('Logout'),
        content: const Text('Apakah Anda yakin ingin logout?'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Get.back();

              String? userId = _authService.currentUser?.uid;

              if (userId != null) {
                await _fcmService.unsubscribeFromTopic('user_$userId');
              }

              await _fcmService.deleteToken();

              await _authService.signOut();

              Get.offAllNamed('/auth');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  Future<void> searchNotes(String query) async {
    if (query.isEmpty) {
      _loadNotes();
      return;
    }

    String? userId = _authService.currentUser?.uid;
    if (userId == null) return;

    isLoading.value = true;
    try {
      var searchResults = await _firestoreService.searchNotes(userId, query);
      notes.value = searchResults;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal mencari catatan: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    contentController.dispose();
    super.onClose();
  }
}
