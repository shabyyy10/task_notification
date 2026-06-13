import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation.dart';

final FlutterLocalNotificationsPlugin flutterNotifications =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('app_logo');
  const InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);

  await flutterNotifications.initialize(
    initializationSettings,
    onDidReceiveNotificationResponse: (NotificationResponse details) {
      debugPrint("Notifikasi diklik");
    },
  );

  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'task_channel_baru',
    'Pengingat Tugas Moodle',
    description: 'Channel untuk alarm deadline tugas',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );
  await flutterNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  final androidPlugin = flutterNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  if (androidPlugin != null) {
    await androidPlugin.requestNotificationsPermission();
  }

  final prefs = await SharedPreferences.getInstance();
  final String? user = prefs.getString('user_name');

  runApp(MyApp(
      startPage:
          user != null ? const MainNavigation() : const LoginScreen()));
}

class MyApp extends StatelessWidget {
  final Widget startPage;
  const MyApp({super.key, required this.startPage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Reminder',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light, // Diubah ke tema terang
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        // Dasar abu-abu yang mudaaa banget
        scaffoldBackgroundColor: const Color(0xFFF8F9FA), 
        textTheme: GoogleFonts.poppinsTextTheme(
          ThemeData(brightness: Brightness.light).textTheme,
        ),
        // Kombinasi warna Navy
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF102A43),
          brightness: Brightness.light,
        ).copyWith(
          surface: Colors.white,               // Putih bersih untuk Card / Modal
          primary: const Color(0xFF102A43),   // Navy pekat untuk komponen utama
          secondary: const Color(0xFF1F3A52), // Navy medium
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F9FA), // Menyatu dengan background dasar
          foregroundColor: Color(0xFF102A43), // Teks AppBar menjadi Navy
          centerTitle: false,
          elevation: 0,
        ),
        cardTheme: const CardThemeData(
          color: Colors.white,                // Card putih agar pop-out di atas abu-abu muda
          elevation: 2,                       // Shadow lembut khas tema terang
          shadowColor: Color(0xFFE2E8F0),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFF102A43); // Checkbox aktif jadi Navy
            }
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(Colors.white),
          side: const BorderSide(color: Color(0xFFBCCCDC), width: 2), // Border abu-abu lembut saat kosong
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,         // Bar navigasi bawah putih
          selectedItemColor: Color(0xFF102A43), // Item terpilih jadi Navy
          unselectedItemColor: Color(0xFF9FB3C8), // Item tidak terpilih abu-abu kebiruan
          elevation: 8,
        ),
      ),
      home: startPage,
    );
  }
}