import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import '../models/user_model.dart';

class AuthService extends GetxService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Rx<User?> firebaseUser = Rx<User?>(null);

  User? get currentUser => _auth.currentUser;

  @override
  void onInit() {
    super.onInit();

    firebaseUser.bindStream(_auth.authStateChanges());
  }

  Future<UserModel?> registerWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = result.user;
      return UserModel.fromFirebase(user!);
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        'Registrasi Gagal',
        e.message ?? 'Terjadi kesalahan',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    }
  }

  Future<UserModel?> loginWithEmail(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = result.user;
      return UserModel.fromFirebase(user!);
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        'Login Gagal',
        e.message ?? 'Terjadi kesalahan',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    }
  }

  Future<void> sendEmailVerification() async {
    User? user = _auth.currentUser;
    if (user != null && !user.emailVerified) {
      await user.sendEmailVerification();
      Get.snackbar(
        'Info',
        'Email verifikasi telah dikirim. Cek inbox Anda.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<bool> isEmailVerified() async {
    User? user = _auth.currentUser;
    if (user != null) {
      await user.reload();
      user = _auth.currentUser;
      return user!.emailVerified;
    }
    return false;
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      Get.snackbar(
        'Sukses',
        'Email reset password telah dikirim.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        'Gagal',
        e.message ?? 'Terjadi kesalahan',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
