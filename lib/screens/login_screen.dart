import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'main_navigation.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();
  bool _isLoading = false;

  // Variabel Tema Terang (Navy & Abu-abu Muda)
  static const Color _primary = Color(0xFF102A43); // Navy pekat
  static const Color _surface = Colors.white;      // Putih untuk kolom input & logo
  static const Color _border = Color(0xFFE2E8F0);   // Abu-abu terang lembut

  void _handleLogin() async {
    if (_nameController.text.isEmpty || _urlController.text.isEmpty) {
      _showMsg("Harap isi Nama dan URL!", isError: true);
      return;
    }
    setState(() => _isLoading = true);

    try {
      final res = await http
          .get(Uri.parse(_urlController.text.trim()))
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200 && res.body.contains("BEGIN:VCALENDAR")) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_name', _nameController.text.trim());
        await prefs.setString('user_url', _urlController.text.trim());
        await prefs.setInt('reminder_hours', 1);

        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainNavigation()),
        );
      } else {
        _showMsg("Link ICS tidak valid!", isError: true);
      }
    } catch (e) {
      _showMsg("Koneksi gagal! Cek internet Anda.", isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red[700] : _primary,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Latar dasar abu-abu mudaaaa banget
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30),
          child: Column(
            children: [
              // Logo Kontainer Putih Bersih
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFFE2E8F0),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    )
                  ],
                ),
                child: const Icon(Icons.alarm_on,
                    size: 48, color: _primary), // Ikon jadi Navy
              ),
              const SizedBox(height: 24),
              const Text(
                "TASK REMINDER",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 20,
                  color: _primary, // Teks judul jadi Navy
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Masuk dengan akun Moodle kamu",
                style: TextStyle(fontSize: 13, color: Color(0xFF627D98)), // Teks abu gelap kebiruan
              ),
              const SizedBox(height: 40),

              // Input Nama
              TextField(
                controller: _nameController,
                style: const TextStyle(color: _primary), // Teks input jadi Navy
                decoration: InputDecoration(
                  labelText: "Nama Mahasiswa",
                  labelStyle: const TextStyle(color: Color(0xFF829AB1)),
                  prefixIcon: const Icon(Icons.person_outline,
                      color: _primary),
                  filled: true,
                  fillColor: _surface, // Kolom input jadi putih bersih
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                        color: _primary, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Input URL
              TextField(
                controller: _urlController,
                style: const TextStyle(color: _primary),
                decoration: InputDecoration(
                  labelText: "Link ICS Moodle",
                  labelStyle: const TextStyle(color: Color(0xFF829AB1)),
                  prefixIcon: const Icon(Icons.link,
                      color: _primary),
                  filled: true,
                  fillColor: _surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                        color: _primary, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Tombol Login Navy
              _isLoading
                  ? const CircularProgressIndicator(
                      color: _primary)
                  : SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primary, // Tombol utama Navy pekat
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        onPressed: _handleLogin,
                        child: const Text(
                          "MASUK & SINKRON",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}