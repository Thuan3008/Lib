import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart'; // MỚI
import 'package:todoapp/services/notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:todoapp/firebase_options.dart';
import 'package:todoapp/screens/home_screen.dart';
import 'package:todoapp/screens/login_screen.dart';
import 'package:todoapp/services/todo_provider.dart';
import 'package:intl/date_symbol_data_local.dart';


// MỚI: Xử lý thông báo khi app chạy ngầm
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print("Đã nhận thông báo ngầm: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  // Thêm vào hàm main() sau khi Firebase.initializeApp()
await FirebaseAppCheck.instance.activate(
  // Sử dụng debugProvider khi đang chạy máy ảo hoặc test máy thật
  androidProvider: AndroidProvider.debug,
);

await requestNotificationPermission();

  // MỚI: Khởi tạo Firebase Cloud Messaging (Push Notification)
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  // Xin quyền hiển thị thông báo (iOS & Android 13+)
  await messaging.requestPermission();
  
  // Đăng ký nhận thông báo background
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  
  // Xử lý khi đang mở app mà có thông báo tới
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    print('Nhận được thông báo khi đang mở app!');
    // Nếu muốn app tự hiện banner lên (vì mặc định Firebase không hiện khi đang mở app), 
    // bạn có thể gọi NotificationService của bạn ở đây.
    if (message.notification != null) {
      // NotificationService().showNotification(message.notification!.title, message.notification!.body);
    }
  });

  // Lấy FCM Token để test trên Firebase Console
  String? token = await FirebaseMessaging.instance.getToken();
  print("FCM Token (Dùng để test gửi push): $token");

  // Khởi tạo notification service (Local)
  await NotificationService().init();

  await initializeDateFormatting('vi');

  runApp(
    ChangeNotifierProvider(
      create: (_) => TodoProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // StreamBuilder sẽ tự động lắng nghe trạng thái đăng nhập của Firebase
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Đang chờ kết nối Firebase
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          // Đã đăng nhập -> Vào Home
          if (snapshot.hasData) {
            return const HomeScreen();
          }
          // Chưa đăng nhập -> Vào Login
          return const LoginScreen();
        },
      ),
    );
  }
}
Future<void> requestNotificationPermission() async {
  FirebaseMessaging messaging = FirebaseMessaging.instance;

  NotificationSettings settings = await messaging.requestPermission(
    alert: true,
    announcement: false,
    badge: true,
    carPlay: false,
    criticalAlert: false,
    provisional: false,
    sound: true,
  );

  if (settings.authorizationStatus == AuthorizationStatus.authorized) {
    print('Ngon! Người dùng đã cho phép.');
  } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
    print('Người dùng cho phép tạm thời (provisional).');
  } else {
    print('Người dùng từ chối rồi, hèn gì không thấy push!');
  }
}