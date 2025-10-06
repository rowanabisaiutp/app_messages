import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;
import 'notification_service.dart';

class ScheduledNotificationService {
  // Programar notificación para un tiempo específico
  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'hacker_contacts_scheduled',
      'Scheduled Hacker Notifications',
      channelDescription: 'Scheduled notifications for Hacker Contacts app',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@drawable/ic_notification',
      color: Color(0xFF00FF00),
      ledColor: Color(0xFF00FF00),
      ledOnMs: 1000,
      ledOffMs: 500,
      enableVibration: true,
      playSound: true,
      showWhen: true,
      autoCancel: true,
      ongoing: false,
      silent: false,
      largeIcon: DrawableResourceAndroidBitmap('@drawable/ic_notification'),
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await NotificationService.notifications.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      notificationDetails,
      payload: payload,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // Programar notificación recurrente (cada día a una hora específica)
  static Future<void> scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime time,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'hacker_contacts_daily',
      'Daily Hacker Notifications',
      channelDescription: 'Daily notifications for Hacker Contacts app',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@drawable/ic_notification',
      color: Color(0xFF00FF00),
      ledColor: Color(0xFF00FF00),
      ledOnMs: 1000,
      ledOffMs: 500,
      enableVibration: true,
      playSound: true,
      showWhen: true,
      autoCancel: true,
      ongoing: false,
      silent: false,
      largeIcon: DrawableResourceAndroidBitmap('@drawable/ic_notification'),
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await NotificationService.notifications.zonedSchedule(
      id,
      title,
      body,
      time,
      notificationDetails,
      payload: payload,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // Programar notificación de recordatorio de contacto
  static Future<void> scheduleContactReminder({
    required int contactId,
    required String contactName,
    required tz.TZDateTime reminderDate,
  }) async {
    await scheduleNotification(
      id: contactId + 1000, // ID único para recordatorios
      title: '> CONTACT_REMINDER.exe',
      body: 'Don\'t forget to follow up with: $contactName',
      scheduledDate: reminderDate,
      payload: 'contact_reminder_$contactId',
    );
  }

  // Programar notificación de backup diario
  static Future<void> scheduleDailyBackupReminder() async {
    final time = tz.TZDateTime.now(tz.local).add(const Duration(hours: 1)); // 1 hora desde ahora
    
    await scheduleDailyNotification(
      id: 888,
      title: '> DAILY_BACKUP.exe',
      body: 'Time to backup your hacker contacts!',
      time: time,
      payload: 'daily_backup',
    );
  }

  // Cancelar notificación programada
  static Future<void> cancelScheduledNotification(int id) async {
    await NotificationService.notifications.cancel(id);
  }

  // Cancelar todas las notificaciones programadas
  static Future<void> cancelAllScheduledNotifications() async {
    await NotificationService.notifications.cancelAll();
  }

  // Obtener notificaciones pendientes
  static Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await NotificationService.notifications.pendingNotificationRequests();
  }
}
