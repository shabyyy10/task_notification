import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_application_1/models/task_model.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  // Memakai class 'Task' bukan 'TaskModel'
  Future<void> aturAlarmTugas(Task task) async {
    final waktuLokalHP = tz.TZDateTime.from(task.date, tz.local);

    const detailAndroid = AndroidNotificationDetails(
      'task_channel_baru', 
      'Pengingat Tugas Moodle',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const platformDetails = NotificationDetails(android: detailAndroid);

    await _notificationsPlugin.zonedSchedule(
      task.id.hashCode, 
      'Pengingat Tugas: ${task.title}', 
      task.description, 
      waktuLokalHP, 
      platformDetails,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.wallClockTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, 
    );
  }
}