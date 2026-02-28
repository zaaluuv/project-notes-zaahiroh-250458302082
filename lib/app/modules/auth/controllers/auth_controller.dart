import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:my_notes_app/app/data/models/user_model.dart';
import '../../../routes/app_pages.dart';
import '../../../data/services/auth_service.dart';
import '../../home/views/home_view.dart';

class AuthController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  var isLoading = false.obs;
  var isRegistering = false.obs;

Future<void> submit() async {
  isLoading.value = true;
  UserModel? user;
  if (isRegistering.value) {
    user = await _authService.registerWithEmail(
        emailController.text.trim(), passwordController.text.trim());
    if (user != null) {
      Get.offAllNamed('/home');
    }
  } else {
    user = await _authService.loginWithEmail(
        emailController.text.trim(), passwordController.text.trim());
    if (user != null) {
      Get.offAllNamed('/home');
    }
  }
  isLoading.value = false;
}

  void forgotPassword() {
    if (emailController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Masukkan email Anda terlebih dahulu.');
      return;
    }
    _authService.resetPassword(emailController.text.trim());
  }

  void toggleMode() {
    isRegistering.toggle();
  }

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}