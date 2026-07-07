import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

// File screen dan model punyaku
import '../models/task_model.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  // Variabel state buat nyimpen data sementara
  int _selectedIndex = 0;
  List<Task> _tasks = [];
  bool _isLoading = false;
  String _lastSyncText = "Belum pernah sinkronisasi";

  // Setup plugin notifikasi lokal
  final FlutterLocalNotificationsPlugin flutterNotifications =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    // Jalanin ini pertama kali pas aplikasi dibuka
    _initSystem();
    _loadTasks();
    _loadLastSyncTime();
  }

  Future<void> _initSystem() async {
    await _initNotification();
    _initTimezone();
  }

  // Bikin channel notif dan minta izin ke user (wajib buat Android baru)
  Future<void> _initNotification() async {
    const androidInit = AndroidInitializationSettings('app_logo');
    const settings = InitializationSettings(android: androidInit);

    await flutterNotifications.initialize(settings);

    final androidPlugin = flutterNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'task_channel_baru',
          'Pengingat Tugas Moodle',
          description: 'Channel untuk alarm deadline tugas',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
    }
  }

  // Kunci zona waktu ke WIB biar alarm gak ngaco
  void _initTimezone() {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
  }

  // Ambil data task dari memori HP (Offline-first)
  Future<void> _loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final String? tasksJson = prefs.getString('tasks_data');

    if (tasksJson != null) {
      final List<dynamic> decoded = json.decode(tasksJson);
      setState(() {
        _tasks = decoded.map((item) => Task.fromJson(item)).toList();
      });
    }
  }

  // Cek kapan terakhir kali aku mencet tombol sync
  Future<void> _loadLastSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final String? lastSyncIso = prefs.getString('last_sync_time');

    if (lastSyncIso != null) {
      final DateTime lastSyncDate = DateTime.parse(lastSyncIso);
      setState(() {
        _lastSyncText = _hitungSelisihWaktu(lastSyncDate);
      });
    }
  }

  // Konversi selisih waktu biar tampilannya "X menit/jam yang lalu" di dashboard
  String _hitungSelisihWaktu(DateTime waktuSync) {
    final diff = DateTime.now().difference(waktuSync);

    if (diff.inMinutes < 1) {
      return "Baru saja di-sync";
    } else if (diff.inMinutes < 60) {
      return "Di-sync ${diff.inMinutes} menit lalu";
    } else if (diff.inHours < 24) {
      return "Di-sync ${diff.inHours} jam lalu";
    } else {
      return "Di-sync ${diff.inDays} hari lalu";
    }
  }

  // Simpan list task terbaru ke lokal
  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = json.encode(_tasks.map((t) => t.toJson()).toList());

    await prefs.setString('tasks_data', encoded);
  }

  // FUNGSI UTAMA: Tarik data dari link ICS Moodle
  Future<void> _syncData() async {
    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString('user_url') ?? '';

    // Stop kalau user belum input link ICS
    if (url.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Link Moodle tidak ditemukan!")),
      );
      setState(() => _isLoading = false);
      return;
    }

    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final lines = response.body.split('\n');
        List<Task> newTasks = [];
        String currentTitle = '';
        String currentDesc = '';

        // Parsing file .ics manual baris demi baris
        for (var line in lines) {
          String cleanLine = line.trim();

          if (cleanLine.startsWith('SUMMARY:')) {
            currentTitle = cleanLine.replaceFirst('SUMMARY:', '').trim();
          } else if (cleanLine.startsWith('DESCRIPTION:')) {
            currentDesc = cleanLine.replaceFirst('DESCRIPTION:', '').trim();
          } else if (cleanLine.startsWith('DTSTART:')) {
            // Potong string tanggal dan konversi ke DateTime
            final dateStr = cleanLine.replaceFirst('DTSTART:', '').trim();
            final year = int.parse(dateStr.substring(0, 4));
            final month = int.parse(dateStr.substring(4, 6));
            final day = int.parse(dateStr.substring(6, 8));
            final hour = int.parse(dateStr.substring(9, 11));
            final minute = int.parse(dateStr.substring(11, 13));
            final deadline = DateTime(year, month, day, hour, minute);

            // Cek duplikat, jangan sampai task yang sama masuk 2 kali
            if (!_tasks.any((t) =>
                t.title == currentTitle &&
                t.date.toIso8601String() == deadline.toIso8601String())) {
              newTasks.add(
                Task(
                  id: (DateTime.now().millisecondsSinceEpoch + newTasks.length)
                      .toString(),
                  title: currentTitle,
                  description: currentDesc,
                  date: deadline,
                ),
              );
            }
          }
        }

        setState(() => _tasks.addAll(newTasks));
        await _saveTasks();
        await _rescheduleNotifs();

        // Catat jam sekarang sebagai waktu sync terakhir
        final waktuSekarang = DateTime.now();
        await prefs.setString(
            'last_sync_time', waktuSekarang.toIso8601String());

        setState(() {
          _lastSyncText = _hitungSelisihWaktu(waktuSekarang);
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Sync berhasil! ${newTasks.length} tugas baru."),
            backgroundColor: const Color(0xFF102A43),
          ),
        );
      }
    } catch (e) {
      debugPrint("SYNC ERROR: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Atur ulang jadwal semua alarm
  Future<void> _rescheduleNotifs() async {
    await flutterNotifications.cancelAll(); // Reset alarm lama biar gak tumpang tindih

    // Test notif nyala 10 detik habis sync (Bisa aku hapus nanti)
    await _createNotification(
      1,
      "✅ Sistem Pengingat Aktif!",
      "Notifikasi berhasil dijadwalkan.",
      DateTime.now().add(const Duration(seconds: 10)),
    );

    // Filter task yang belum kelar aja buat dipasangin alarm
    final taskValid = _tasks.where((t) => !t.isDone).toList();

    if (taskValid.isEmpty) return;

    final DateTime sekarang = DateTime.now();
    int scheduledCount = 0;

    for (int i = 0; i < taskValid.length; i++) {
      final task = taskValid[i];
      // Bikin ID notif unik, dikali 3 karena tiap task punya 3 jadwal alarm
      final int baseId = (i * 3) + 10;

      final DateTime timeH24 = task.date.subtract(const Duration(hours: 24));
      if (timeH24.isAfter(sekarang)) {
        await _createNotification(
          baseId,
          "⏰ H-24 Jam: ${task.title}",
          "Deadline besok! Segera kerjakan.",
          timeH24,
        );
        scheduledCount++;
      }

      final DateTime timeH12 = task.date.subtract(const Duration(hours: 12));
      if (timeH12.isAfter(sekarang)) {
        await _createNotification(
          baseId + 1,
          "⏰ H-12 Jam: ${task.title}",
          "Deadline semakin dekat!",
          timeH12,
        );
        scheduledCount++;
      }

      final DateTime timeH3 = task.date.subtract(const Duration(hours: 3));
      if (timeH3.isAfter(sekarang)) {
        await _createNotification(
          baseId + 2,
          "⏰ H-3 Jam: ${task.title}",
          "Deadline tinggal 3 jam lagi!",
          timeH3,
        );
        scheduledCount++;
      }
    }

    debugPrint("TOTAL NOTIF: $scheduledCount");
  }

  // Settingan bawaan dari package notif biar notifnya muncul pop-up di atas layar
  Future<void> _createNotification(
    int id,
    String title,
    String body,
    DateTime scheduledTime,
  ) async {
    final tz.TZDateTime tzTime = tz.TZDateTime.from(scheduledTime, tz.local);

    await flutterNotifications.zonedSchedule(
      id,
      title,
      body,
      tzTime,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'task_channel_baru',
          'Pengingat Tugas Moodle',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          visibility: NotificationVisibility.public,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.alarm,
          timeoutAfter: 60000,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exact,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // FUNGSI PAS CHECKBOX DICENTANG
  void _handleUpdate(String id, bool status) async {
    // 1. Update status task lokal (Biar tetep lancar walau offline)
    setState(() {
      final index = _tasks.indexWhere((t) => t.id == id);
      if (index != -1) {
        _tasks[index].isDone = status;
        _saveTasks();
        _rescheduleNotifs();
      }
    });

    // 2. Smart Auto-Sync (Tameng pas ditanya dosen "Gimana kalau user lupa sync?")
    try {
      List<ConnectivityResult> hasilKoneksi =
          await (Connectivity().checkConnectivity());

      // Kalau ada internet, diam-diam jalanin sync di background
      if (!hasilKoneksi.contains(ConnectivityResult.none)) {
        debugPrint("Koneksi Aktif: Menjalankan Smart Auto-Sync...");
        await _syncData();
      } else {
        // Kalau lagi offline, biarin aja update lokal gak usah keluarin error
        debugPrint(
            "Perangkat Luring: Lewati Auto-Sync, data sukses diperbarui secara lokal.");
      }
    } catch (e) {
      debugPrint("Sistem mengabaikan sinkronisasi latar belakang karena: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      DashboardScreen(
        tasks: _tasks,
        onUpdate: _handleUpdate,
        lastSyncText: _lastSyncText,
      ),
      HistoryScreen(
        tasks: _tasks,
        onUpdate: _handleUpdate,
      ),
      ProfileScreen(
        tasks: _tasks,
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF102A43),
              ),
            )
          : screens[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (i) {
            // Index 3 itu khusus tombol sync, jangan diubah halamannya
            if (i == 3) {
              _syncData();
            } else {
              setState(() => _selectedIndex = i);
            }
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF102A43),
          unselectedItemColor: const Color(0xFF9FB3C8),
          selectedLabelStyle: const TextStyle(fontSize: 10),
          unselectedLabelStyle: const TextStyle(fontSize: 10),
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month),
              label: 'Kalender',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.history_outlined),
              activeIcon: Icon(Icons.history),
              label: 'Riwayat',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
            BottomNavigationBarItem(
              icon: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF102A43),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.sync, color: Colors.white, size: 22),
              ),
              label: 'Sync',
            ),
          ],
        ),
      ),
    );
  }
}