import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/task_model.dart';

class DashboardScreen extends StatefulWidget {
  final List<Task> tasks;
  final Function(String, bool) onUpdate;
  final String lastSyncText; // Info waktu sync terakhir dari main_navigation

  const DashboardScreen({
    super.key,
    required this.tasks,
    required this.onUpdate,
    required this.lastSyncText,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Variabel buat kalender
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // Variabel nyimpen namaku
  String _userName = 'Jadwal Tugas';

  // Warna tema (Biar gampang kalau mau ubah warna)
  static const Color _primary = Color(0xFF102A43);
  static const Color _surface = Colors.white;
  static const Color _border = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay; // Default: kalender milih hari ini
    _loadUserName(); // Ambil namaku dari memori lokal HP
  }

  // Ambil nama dari memori HP buat ditampilin di AppBar
  Future<void> _loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('user_name') ?? 'Jadwal Tugas';
    });
  }

  // Filter biar list cuma nampilin tugas di hari yang aku klik di kalender (dan belum selesai)
  List<Task> _getTasksForDay(DateTime day) {
    return widget.tasks.where((task) {
      return task.date.year == day.year &&
          task.date.month == day.month &&
          task.date.day == day.day &&
          !task.isDone;
    }).toList();
  }

  // Munculin pop-up peringatan dari bawah buat tugas yang telat
  void _showOverdueTasksBottomSheet(
      BuildContext context, List<Task> overdueTasks) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _surface,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFC62828),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Tugas Terlewat (${overdueTasks.length})",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFC62828),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                "Daftar tugas yang sudah melewati batas deadline pengumpulan:",
                style: TextStyle(fontSize: 12, color: Color(0xFF627D98)),
              ),
              const SizedBox(height: 16),
              const Divider(color: _border),
              const SizedBox(height: 8),
              Flexible(
                child: overdueTasks.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: Center(
                          child: Text(
                            "Hebat! Tidak ada tugas yang terlewat.",
                            style: TextStyle(
                              color: Color(0xFF2E7D32),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: overdueTasks.length,
                        itemBuilder: (context, index) {
                          final task = overdueTasks[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEBEE),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFFFCDD2)),
                            ),
                            child: ListTile(
                              title: Text(
                                task.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFC62828),
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: Text(
                                "Mestinya: ${task.date.day}/${task.date.month} pukul ${task.date.hour.toString().padLeft(2, '0')}:${task.date.minute.toString().padLeft(2, '0')}",
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFFB71C1C),
                                ),
                              ),
                              // Tombol centang buat nyelesain tugas telat
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  color: Color(0xFF2E7D32),
                                ),
                                tooltip: "Tandai Selesai",
                                onPressed: () {
                                  Navigator.pop(context);
                                  _showConfirmDoneDialog(context, task);
                                },
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "Tutup",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Bikin label warna-warni buat nandain status waktu deadline (Misal: H-3 Jam, H-1 Hari)
  Widget _buildDeadlineBadge(Task task) {
    final diff = task.date.difference(DateTime.now());
    Color bgColor;
    Color textColor;
    String label;

    // Logika warna badge
    if (diff.isNegative) {
      bgColor = const Color(0xFFFFEBEE);
      textColor = const Color(0xFFC62828);
      label = "Terlewat";
    } else if (diff.inHours <= 3) {
      bgColor = const Color(0xFFFFEBEE);
      textColor = const Color(0xFFC62828);
      label = "H-3 Jam";
    } else if (diff.inHours <= 12) {
      bgColor = const Color(0xFFFFF8E1);
      textColor = const Color(0xFFF57F17);
      label = "H-12 Jam";
    } else if (diff.inHours <= 24) {
      bgColor = const Color(0xFFFFF8E1);
      textColor = const Color(0xFFF57F17);
      label = "H-24 Jam";
    } else {
      bgColor = const Color(0xFFE8F5E9);
      textColor = const Color(0xFF2E7D32);
      label = "${diff.inDays}H lagi";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: textColor.withOpacity(0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  // Pop-up nanya "Beneran udah kelar?" pas aku ngeklik checkbox tugas
  void _showConfirmDoneDialog(BuildContext context, Task task) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            "Konfirmasi Selesai",
            style: TextStyle(color: _primary, fontWeight: FontWeight.w600),
          ),
          content: Text(
            "Apakah kamu yakin tugas '${task.title}' sudah selesai?",
            style: const TextStyle(color: Color(0xFF486581)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Belum",
                style: TextStyle(color: Color(0xFF829AB1)),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                // Lapor ke main_navigation kalau task ini beres (Terus memicu Smart Sync)
                widget.onUpdate(task.id, true);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Tugas '${task.title}' berhasil diselesaikan!"),
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                );
              },
              child: const Text(
                "Ya, Selesai",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  // Pop-up baca deskripsi tugas pas aku klik card-nya
  void _showTaskDetail(Task task) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _surface,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                task.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: _primary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 16, color: _primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      "Deadline: ${task.date.day}/${task.date.month}/${task.date.year} pukul ${task.date.hour.toString().padLeft(2, '0')}:${task.date.minute.toString().padLeft(2, '0')} WIB",
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF486581),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: _border),
              const SizedBox(height: 12),
              const Text(
                "Deskripsi",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _primary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                task.description.isEmpty
                    ? "Tidak ada deskripsi."
                    : task.description,
                style: const TextStyle(color: Color(0xFF627D98), fontSize: 13),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    "Tutup",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // TAMPILAN UTAMA DASHBOARD
  @override
  Widget build(BuildContext context) {
    final sekarang = DateTime.now();
    
    // Data buat summary statistik di atas
    final selectedTasks = _getTasksForDay(_selectedDay ?? _focusedDay);
    final overdueTasks = widget.tasks
        .where((t) => !t.isDone && t.date.isBefore(sekarang))
        .toList();
    final totalAktif = widget.tasks.where((t) => !t.isDone).length;
    final totalDekat = widget.tasks
        .where((t) =>
            !t.isDone &&
            t.date.difference(sekarang).inHours <= 24 &&
            t.date.difference(sekarang).inHours > 0)
        .toList()
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  // Bagian Header (Nampilin Namaku & Info Sync Terakhir)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Selamat datang,",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            Text(
                              _userName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: _primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            // Indikator kapan terakhir kali data Moodle masuk
                            Row(
                              children: [
                                const Icon(
                                  Icons.access_time_filled_rounded,
                                  size: 11,
                                  color: Color(0xFF829AB1),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  widget.lastSyncText, // Nerima tulisan otomatis dari main_navigation
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF627D98),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        // Icon lonceng (notifikasi tugas lewat)
                        InkWell(
                          onTap: () =>
                              _showOverdueTasksBottomSheet(context, overdueTasks),
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: _surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _border),
                                ),
                                child: const Icon(
                                  Icons.notifications_outlined,
                                  color: _primary,
                                  size: 20,
                                ),
                              ),
                              // Munculin titik merah kalau ada tugas yang telat
                              if (overdueTasks.isNotEmpty)
                                Positioned(
                                  top: 10,
                                  right: 11,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFD32F2F),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                )
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Kotak ringkasan tugas
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildSummaryCard(
                            "Total Tugas",
                            widget.tasks.length.toString(),
                            "$totalAktif aktif",
                            _primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildSummaryCard(
                            "Mendekati",
                            totalDekat.toString(),
                            "Deadline < 24 jam",
                            const Color(0xFFD32F2F),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Kalender Utama
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _border),
                      ),
                      child: TableCalendar(
                        firstDay: DateTime.utc(2020, 1, 1),
                        lastDay: DateTime.utc(2030, 12, 31),
                        focusedDay: _focusedDay,
                        selectedDayPredicate: (day) =>
                            isSameDay(_selectedDay, day),
                        onDaySelected: (selectedDay, focusedDay) {
                          setState(() {
                            _selectedDay = selectedDay;
                            _focusedDay = focusedDay;
                          });
                        },
                        eventLoader: _getTasksForDay, // Pasang titik di tanggal yang ada tugasnya
                        rowHeight: 38,
                        daysOfWeekHeight: 22,
                        // Custom tampilan header kalender
                        headerStyle: const HeaderStyle(
                          formatButtonVisible: false,
                          titleCentered: true,
                          titleTextStyle: TextStyle(
                            color: _primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          leftChevronIcon: Icon(
                            Icons.chevron_left,
                            color: Color(0xFF486581),
                            size: 20,
                          ),
                          rightChevronIcon: Icon(
                            Icons.chevron_right,
                            color: Color(0xFF486581),
                            size: 20,
                          ),
                          headerPadding: EdgeInsets.symmetric(vertical: 4),
                        ),
                        daysOfWeekStyle: const DaysOfWeekStyle(
                          weekdayStyle: TextStyle(
                            color: Color(0xFF486581),
                            fontSize: 11,
                          ),
                          weekendStyle: TextStyle(
                            color: Color(0xFF486581),
                            fontSize: 11,
                          ),
                        ),
                        calendarStyle: CalendarStyle(
                          defaultTextStyle: const TextStyle(
                            color: Color(0xFF102A43),
                            fontSize: 12,
                          ),
                          weekendTextStyle: const TextStyle(
                            color: Color(0xFF102A43),
                            fontSize: 12,
                          ),
                          outsideTextStyle: const TextStyle(
                            color: Color(0xFFBCCCDC),
                            fontSize: 12,
                          ),
                          todayDecoration: const BoxDecoration(
                            color: _primary,
                            shape: BoxShape.circle,
                          ),
                          selectedDecoration: BoxDecoration(
                            color: const Color(0xFF102A43).withAlpha(38),
                            shape: BoxShape.circle,
                            border: Border.all(color: _primary, width: 1.5),
                          ),
                          selectedTextStyle: const TextStyle(
                            color: _primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          // Warna titik merah di bawah tanggal
                          markerDecoration: const BoxDecoration(
                            color: Color(0xFFD32F2F),
                            shape: BoxShape.circle,
                          ),
                          markerSize: 4,
                          cellPadding: const EdgeInsets.all(2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Label pemisah untuk nampilin daftar tugas di bawah
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "TUGAS HARI INI",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF627D98),
                            letterSpacing: 1,
                          ),
                        ),
                        Text(
                          "${selectedTasks.length} tugas",
                          style: const TextStyle(
                            fontSize: 11,
                            color: _primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),

            // List tugas buat tanggal yang lagi diklik
            selectedTasks.isEmpty
                ? SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 44,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "Tidak ada tugas hari ini",
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final task = selectedTasks[index];
                          return _buildTaskCard(task); // Render kartunya di sini
                        },
                        childCount: selectedTasks.length,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  // Template bikin UI buat summary jumlah tugas (Kotak kecil di atas kalender)
  Widget _buildSummaryCard(
      String label, String value, String sub, Color accentColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF627D98),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: _primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: TextStyle(
              fontSize: 11,
              color: accentColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // Template bikin UI buat satu kartu tugas di daftar bawah
  Widget _buildTaskCard(Task task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        
        // Kalau aku ngeklik cardnya (bukan checkboxnya), munculin detail
        onTap: () => _showTaskDetail(task),
        
        // Kotak centang buat nyelesain tugas
        leading: Checkbox(
          value: task.isDone,
          onChanged: (val) => _showConfirmDoneDialog(context, task),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        title: Text(
          task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: _primary,
            fontSize: 14,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 12,
                color: Color(0xFF627D98),
              ),
              const SizedBox(width: 4),
              Text(
                "${task.date.day}/${task.date.month}/${task.date.year}",
                style: const TextStyle(fontSize: 12, color: Color(0xFF627D98)),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.access_time,
                size: 12,
                color: Color(0xFF627D98),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  "${task.date.hour.toString().padLeft(2, '0')}:${task.date.minute.toString().padLeft(2, '0')} WIB",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF627D98)),
                ),
              ),
            ],
          ),
        ),
        
        // Nampilin badge H-24/H-12 jam di kanan
        trailing: _buildDeadlineBadge(task),
      ),
    );
  }
}