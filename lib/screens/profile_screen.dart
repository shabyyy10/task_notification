import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_screen.dart';
import '../models/task_model.dart';

class ProfileScreen extends StatefulWidget {
  final List<Task> tasks;

  const ProfileScreen({super.key, required this.tasks});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Variabel buat nampung data diriku
  String _userName = '';
  String _userUrl = '';

  static const Color _primary = Color(0xFF102A43);
  static const Color _surface = Colors.white;
  static const Color _border = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    _loadProfileData(); // Ambil data pas buka tab profil
  }

  // Fungsi baca NAMA DAN LINK moodle dari memori HP
  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('user_name') ?? 'Mahasiswa';
      _userUrl = prefs.getString('user_url') ?? '';
    });
  }

  // LOG OUT BUTTON
  void _handleLogout() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            "Konfirmasi Keluar",
            style: TextStyle(color: _primary, fontWeight: FontWeight.w600),
          ),
          content: const Text(
            "Apakah kamu yakin ingin keluar dan menghapus data sesi?",
            style: TextStyle(color: Color(0xFF486581)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Batal",
                style: TextStyle(color: Color(0xFF829AB1)),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                // HAPUS SEMUA DATA SAAT LOG OUT
                final prefs = await SharedPreferences.getInstance();
                await prefs.clear();

                if (!mounted) return; // Amanin widget
                
                // BACK TO LOGIN
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
              child: const Text("Keluar", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    //HITUNG summary stat buat kartu di tengah
    final totalSelesai = widget.tasks.where((t) => t.isDone).length;
    final totalAktif = widget.tasks.where((t) => !t.isDone).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F9FA),
        title: const Text(
          "Profil Pengguna",
          style: TextStyle(
            color: _primary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _border),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Center(
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: _primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _primary.withAlpha(51),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: const Icon(Icons.person, size: 44, color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _userName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: _primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    "Status: Mahasiswa Aktif",
                    style: TextStyle(fontSize: 13, color: Color(0xFF627D98)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Card Ringkasan Statistik Tugas
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text(
                        "TUGAS AKTIF",
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF829AB1),
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "$totalAktif",
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: _primary,
                        ),
                      ),
                    ],
                  ),
                  Container(width: 1, height: 30, color: _border),
                  Column(
                    children: [
                      const Text(
                        "TELAH SELESAI",
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF829AB1),
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "$totalSelesai",
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Card Detail Tautan Integrasi Moodle
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.link, size: 18, color: _primary),
                      SizedBox(width: 8),
                      Text(
                        "Tautan Sinkronisasi Moodle",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _primary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _userUrl.isEmpty ? 'Tautan belum diatur' : _userUrl,
                    style: const TextStyle(
                      color: Color(0xFF486581),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Tombol Keluar Akun
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFD32F2F),
                  side: const BorderSide(color: Color(0xFFFFCDD2), width: 1.5),
                  backgroundColor: const Color(0xFFFFEBEE),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.logout, size: 18),
                onPressed: _handleLogout,
                label: const Text(
                  "KELUAR DARI APLIKASI",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}