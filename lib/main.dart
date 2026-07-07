import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Import layar buat nentuin halaman pertama pas buka app
import 'screens/login_screen.dart';
import 'screens/main_navigation.dart';

// Bikin plugin notifikasi global biar bisa dipanggil di mana aja
final FlutterLocalNotificationsPlugin flutterNotifications =
    FlutterLocalNotificationsPlugin();

void main() async {
  // Wajib dipanggil kalau fungsi main() pakai 'async'
  WidgetsFlutterBinding.ensureInitialized();

  // Set zona waktu ke WIB biar alarm aplikasi gak ngaco ngikutin jam server
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

  // Setup awal notifikasi khusus buat HP Android
  const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('app_logo');
  const InitializationSettings initializationSettings =
      InitializationSettings(android: initializationSettingsAndroid);

  await flutterNotifications.initialize(
    initializationSettings,
    onDidReceiveNotificationResponse: (NotificationResponse details) {
      // Aksi kalau notifnya diklik sama aku (bisa ditambahin pindah halaman nanti)
      debugPrint("Notifikasi diklik");
    },
  );

  // Bikin channel/saluran notif (wajib ada buat HP Android versi baru)
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'task_channel_baru', // ID Channel ini harus sama persis kayak yang di layanan notif
    'Pengingat Tugas Moodle',
    description: 'Channel untuk alarm deadline tugas',
    importance: Importance.max, // Biar notifnya pop-up ke bawah (heads-up)
    playSound: true,
    enableVibration: true,
  );

  await flutterNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  // Minta izin ke user buat nampilin notifikasi (Biar gak diblokir sistem)
  final androidPlugin = flutterNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
  if (androidPlugin != null) {
    await androidPlugin.requestNotificationsPermission();
  }

  // Cek ke memori HP, apakah aku sebelumnya udah pernah login?
  final prefs = await SharedPreferences.getInstance();
  final String? user = prefs.getString('user_name');

  // Jalanin aplikasinya
  runApp(MyApp(
    // Kalau nama user udah ada, langsung lompat ke MainNavigation. Kalau kosong, suruh Login.
    startPage: user != null ? const MainNavigation() : const LoginScreen(),
  ));
}

class MyApp extends StatelessWidget {
  final Widget startPage;

  const MyApp({super.key, required this.startPage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Reminder',
      debugShowCheckedModeBanner: false, // Ilangin pita tulisan "DEBUG" di pojok kanan atas
      
      // PENGATURAN TEMA APLIKASI (Biar gampang kalau mau ganti warna sekalian)
      themeMode: ThemeMode.light, // Kunci ke tema terang
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        
        // Warna dasar latar belakang aplikasi (abu-abu super muda)
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        
        // Pakai font Poppins buat semua teks biar estetik
        textTheme: GoogleFonts.poppinsTextTheme(
          ThemeData(brightness: Brightness.light).textTheme,
        ),
        
        // Kombinasi palet warna Navy-Biru
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF102A43),
          brightness: Brightness.light,
        ).copyWith(
          surface: Colors.white, // Putih bersih untuk background Card / Modal
          primary: const Color(0xFF102A43), // Navy pekat untuk tombol & komponen utama
          secondary: const Color(0xFF1F3A52), // Navy medium
        ),
        
        // Desain AppBar (Header atas)
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F9FA), // Menyatu sama warna latar
          foregroundColor: Color(0xFF102A43), // Teksnya jadi Navy
          centerTitle: false,
          elevation: 0, // Ilangin bayangan di bawah AppBar
        ),
        
        // Desain Card/Kotak
        cardTheme: const CardThemeData(
          color: Colors.white, // Card warna putih biar pop-out dari background abu-abu
          elevation: 2, // Shadow tipis elegan
          shadowColor: Color(0xFFE2E8F0),
        ),
        
        // Desain Kotak Centang (Checkbox)
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFF102A43); // Kalau dicentang warnanya jadi Navy
            }
            return Colors.transparent;
          }),
          checkColor: WidgetStateProperty.all(Colors.white), // Logo centangnya warna putih
          side: const BorderSide(color: Color(0xFFBCCCDC), width: 2), // Garis pinggir abu-abu kalau belum dicentang
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6), // Ujungnya sedikit membulat
          ),
        ),
        
        // Desain Navigasi Bawah
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white, // Bar bawah warnanya putih
          selectedItemColor: Color(0xFF102A43), // Menu yang lagi diklik warnanya Navy
          unselectedItemColor: Color(0xFF9FB3C8), // Menu yang nganggur warnanya abu-abu kebiruan
          elevation: 8,
        ),
      ),
      
      // Halaman pertama yang dipanggil sesuai pengecekan login di awal tadi
      home: startPage,
    );
  }
}