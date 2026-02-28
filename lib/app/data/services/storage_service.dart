import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;

class StorageService extends GetxService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  var uploadProgress = 0.0.obs;
  var isUploading = false.obs;

  // Pick image from gallery
  Future<File?> pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      return image != null ? File(image.path) : null;
    } catch (e) {
      print('Error picking image: $e');
      Get.snackbar('Error', 'Gagal memilih gambar: $e');
      return null;
    }
  }

  // Pick image from camera
  Future<File?> pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      return image != null ? File(image.path) : null;
    } catch (e) {
      print('Error taking picture: $e');
      Get.snackbar('Error', 'Gagal mengambil gambar: $e');
      return null;
    }
  }

  // Upload image to Firebase Storage
  Future<String?> uploadImage(
    File imageFile,
    String userId, {
    String? folderName,
  }) async {
    try {
      isUploading.value = true;
      uploadProgress.value = 0.0;

      // Create unique file name
      String fileName = '${DateTime.now().millisecondsSinceEpoch}_${path.basename(imageFile.path)}';
      
      // Define storage path
      String storagePath = folderName != null
          ? 'notes/$userId/$folderName/$fileName'
          : 'notes/$userId/$fileName';
      
      Reference ref = _storage.ref().child(storagePath);

      // Upload with progress tracking
      UploadTask uploadTask = ref.putFile(imageFile);
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        uploadProgress.value = (snapshot.bytesTransferred / snapshot.totalBytes) * 100;
      });

      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();
      
      return downloadUrl;
    } catch (e) {
      print('Upload error: $e');
      Get.snackbar('Error', 'Gagal upload gambar: $e');
      return null;
    } finally {
      isUploading.value = false;
      uploadProgress.value = 0.0;
    }
  }

  // Delete file from Storage
  Future<bool> deleteFile(String url) async {
    try {
      Reference ref = _storage.refFromURL(url);
      await ref.delete();
      return true;
    } catch (e) {
      print('Delete error: $e');
      return false;
    }
  }
}