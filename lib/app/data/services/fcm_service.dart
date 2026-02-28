import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'auth_service.dart'; // untuk cek login saat navigasi

// Handler untuk notifikasi ketika app dalam keadaan background/terminated
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print("=== BACKGROUND MESSAGE ===");
  await FcmService.showLocalNotification(message);
}

class FcmService extends GetxService {
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  // Observable
  var fcmToken = ''.obs;
  var lastMessage = Rx<RemoteMessage?>(null);

  static const String _channelId = 'my_notes_channel';
  static const String _channelName = 'My Notes Notifications';
  static const String _channelDescription =
      'Channel untuk notifikasi My Notes App';

  @override
  void onInit() {
    super.onInit();
    _initializeFCM();
  }

  // --------------------------------------------------------------
  // Inisialisasi semua komponen FCM
  // --------------------------------------------------------------
  Future<void> _initializeFCM() async {
    try {
      await _initializeLocalNotifications();
      await _requestPermissions();
      await _setupFCM();
      _setupListeners();
      await _handleInitialMessage();
      print("✅ FCM Service berhasil diinisialisasi");
    } catch (e) {
      print("❌ Error inisialisasi FCM: $e");
    }
  }

  // --------------------------------------------------------------
  // Notifikasi Lokal (Flutter Local Notifications)
  // --------------------------------------------------------------
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
      onDidReceiveBackgroundNotificationResponse: _onNotificationTapBackground,
    );

    await _createNotificationChannel();
  }

  Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.max,
      showBadge: true,
      enableLights: true,
      enableVibration: true,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  static Future<void> showLocalNotification(RemoteMessage message) async {
    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          ticker: 'ticker',
          styleInformation: const BigTextStyleInformation(''),
          enableVibration: true,
          playSound: true,
          enableLights: true,
          color: const Color(0xFF2196F3),
          ledColor: const Color(0xFF2196F3),
          ledOnMs: 1000,
          ledOffMs: 500,
        );

    final DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      badgeNumber: 1,
    );

    final NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      message.messageId?.hashCode ?? DateTime.now().millisecond,
      message.notification?.title ?? 'My Notes App',
      message.notification?.body ?? 'Anda memiliki notifikasi baru',
      notificationDetails,
      payload: jsonEncode({...message.data, 'messageId': message.messageId}),
    );
  }

  // --------------------------------------------------------------
  // Izin dan Token
  // --------------------------------------------------------------
  Future<void> _requestPermissions() async {
    // Izin untuk iOS
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
    print('📱 Izin notifikasi: ${settings.authorizationStatus}');

    // Izin untuk Android 13+
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  Future<void> _getToken() async {
    try {
      String? token = await _fcm.getToken();
      if (token != null) {
        fcmToken.value = token;
        print('📱 FCM Token: $token');
      }
    } catch (e) {
      print('❌ Gagal mendapatkan token: $e');
    }
  }

  // --------------------------------------------------------------
  // Setup Listener
  // --------------------------------------------------------------
  Future<void> _setupFCM() async {
    await _getToken();
    await _fcm.setAutoInitEnabled(true);
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  void _setupListeners() {
    // Token refresh
    _fcm.onTokenRefresh.listen((newToken) {
      print('🔄 Token diperbarui: $newToken');
      fcmToken.value = newToken;
    });

    // Foreground message
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    // Notifikasi dibuka saat app di background
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);
  }

  // --------------------------------------------------------------
  // Handler untuk berbagai skenario
  // --------------------------------------------------------------
  Future<void> _onForegroundMessage(RemoteMessage message) async {
    print("=== FOREGROUND MESSAGE ===");
    lastMessage.value = message;
    await showLocalNotification(message);
    _showInAppNotification(message);
  }

  void _showInAppNotification(RemoteMessage message) {
    Get.snackbar(
      message.notification?.title ?? 'Notifikasi Baru',
      message.notification?.body ?? '',
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 4),
      backgroundColor: Colors.blue,
      colorText: Colors.white,
      borderRadius: 10,
      margin: const EdgeInsets.all(10),
      mainButton: TextButton(
        onPressed: () {
          if (Get.isSnackbarOpen) Get.back();
          _navigateToScreen(message.data);
        },
        child: const Text(
          'Lihat',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      icon: const Icon(Icons.notifications, color: Colors.white),
      shouldIconPulse: true,
    );
  }

  void _onMessageOpenedApp(RemoteMessage message) {
    print("=== NOTIFIKASI DI BUKA (Background) ===");
    _navigateToScreen(message.data);
  }

  Future<void> _handleInitialMessage() async {
    RemoteMessage? initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      print("=== APP DIBUKA DARI TERMINATED ===");
      Future.delayed(const Duration(milliseconds: 500), () {
        _navigateToScreen(initialMessage.data);
      });
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    print("=== NOTIFIKASI LOKAL DI TAP ===");
    if (response.payload != null) {
      try {
        final data = jsonDecode(response.payload!);
        _navigateToScreen(data);
      } catch (e) {
        print('Error parsing payload: $e');
      }
    }
  }

  @pragma('vm:entry-point')
  static void _onNotificationTapBackground(NotificationResponse response) {
    print("=== NOTIFIKASI LOKAL DI TAP (BACKGROUND) ===");
    // Handle jika diperlukan
  }

  // --------------------------------------------------------------
  // Navigasi berdasarkan data notifikasi
  // --------------------------------------------------------------
  void _navigateToScreen(Map<String, dynamic> data) {
    try {
      String? screen = data['screen'];
      String? noteId = data['noteId'];

      print('📍 Navigasi ke screen: $screen, noteId: $noteId');

      // Cek apakah user masih login
      final authService = Get.find<AuthService>();
      if (authService.currentUser == null) {
        print('User belum login, navigasi dibatalkan');
        return;
      }

      if (screen == 'note_detail' && noteId != null) {
        // TODO: Ganti dengan rute yang sesuai jika ada halaman detail
        // Get.toNamed('/note-detail', arguments: noteId);
        Get.snackbar('Navigasi', 'Ke detail catatan $noteId');
      } else if (screen == 'home') {
        if (Get.currentRoute != '/home') {
          Get.offAllNamed('/home');
        }
      } else {
        // Default: ke home
        if (Get.currentRoute != '/home') {
          Get.offAllNamed('/home');
        }
      }
    } catch (e) {
      print('Error navigating: $e');
    }
  }

  // --------------------------------------------------------------
  // Method publik yang bisa dipanggil dari controller lain
  // --------------------------------------------------------------
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _fcm.subscribeToTopic(topic);
      print("✅ Subscribe ke topik '$topic' berhasil");
    } catch (e) {
      print("❌ Gagal subscribe ke topik '$topic': $e");
    }
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _fcm.unsubscribeFromTopic(topic);
      print("✅ Unsubscribe dari topik '$topic' berhasil");
    } catch (e) {
      print("❌ Gagal unsubscribe dari topik '$topic': $e");
    }
  }

  Future<void> deleteToken() async {
    try {
      await _fcm.deleteToken();
      fcmToken.value = '';
      print("✅ Token FCM dihapus");
    } catch (e) {
      print("❌ Gagal menghapus token FCM: $e");
    }
  }
}
