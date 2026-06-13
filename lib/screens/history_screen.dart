import 'package:flutter/material.dart';
import '../models/task_model.dart';

class HistoryScreen extends StatelessWidget {
  final List<Task> tasks;
  final Function(String, bool) onUpdate;

  const HistoryScreen(
      {super.key, required this.tasks, required this.onUpdate});

  // Penyesuaian Warna Tema Terang (Navy & Abu-abu Muda)
  static const Color _surface = Colors.white;      // Putih bersih untuk Card riwayat
  static const Color _border = Color(0xFFE2E8F0);   // Abu-abu terang untuk border lembut
  static const Color _primary = Color(0xFF102A43);  // Navy pekat

  @override
  Widget build(BuildContext context) {
    final completedTasks = tasks.where((t) => t.isDone).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Latar dasar abu-abu mudaaaa banget
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F9FA),
        title: const Text("Riwayat Selesai",
            style: TextStyle(color: _primary, fontSize: 18, fontWeight: FontWeight.w600)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: const Color(0xFFE2E8F0)), // Garis pembatas terang
        ),
      ),
      body: completedTasks.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 12),
                  Text(
                    "Belum ada riwayat tugas",
                    style: TextStyle(
                        color: Colors.grey[500], fontSize: 14),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: completedTasks.length,
              itemBuilder: (context, index) {
                final task = completedTasks[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _border),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 6),
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9), // Hijau sangat muda khas tema terang
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.check,
                          color: Color(0xFF2E7D32), size: 20), // Hijau tua kontras
                    ),
                    title: Text(
                      task.title,
                      style: const TextStyle(
                        decoration: TextDecoration.lineThrough,
                        decorationColor: Color(0xFF9FB3C8), // Coretan berwarna abu kebiruan lembut
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF829AB1), // Warna teks abu-abu pudar untuk tugas selesai
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 12, color: Color(0xFF829AB1)),
                          const SizedBox(width: 4),
                          Text(
                            "${task.date.day}/${task.date.month}/${task.date.year}",
                            style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF829AB1)),
                          ),
                          const SizedBox(width: 10),
                          const Icon(Icons.access_time,
                              size: 12, color: Color(0xFF829AB1)),
                          const SizedBox(width: 4),
                          Text(
                            "${task.date.hour.toString().padLeft(2, '0')}:${task.date.minute.toString().padLeft(2, '0')} WIB",
                            style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF829AB1)),
                          ),
                        ],
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.restore,
                          color: _primary, size: 20), // Tombol restore kembali ke warna Navy
                      tooltip: "Restore Tugas",
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              backgroundColor: _surface,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20)),
                              title: const Text("Konfirmasi Restore",
                                  style: TextStyle(color: _primary, fontWeight: FontWeight.w600)),
                              content: Text(
                                "Kembalikan '${task.title}' ke daftar aktif?",
                                style: const TextStyle(
                                    color: Color(0xFF486581)),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context),
                                  child: const Text("Batal",
                                      style: TextStyle(
                                          color: Color(0xFF829AB1))),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _primary, // Menggunakan warna Navy pekat
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                  onPressed: () {
                                    onUpdate(task.id, false);
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            "'${task.title}' berhasil dikembalikan."),
                                        backgroundColor: _primary,
                                      ),
                                    );
                                  },
                                  child: const Text("Ya, Restore",
                                      style: TextStyle(
                                          color: Colors.white)),
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}