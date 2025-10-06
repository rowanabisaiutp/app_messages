import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications = 
      FlutterLocalNotificationsPlugin();
  
  // Getter público para acceder desde otros servicios
  static FlutterLocalNotificationsPlugin get notifications => _notifications;

  // Inicializar el servicio de notificaciones
  static Future<void> initialize() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _notifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Solicitar permisos en Android 13+
    await _requestPermissions();
  }

  // Solicitar permisos de notificación
  static Future<void> _requestPermissions() async {
    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // Manejar cuando se toca una notificación
  static void _onNotificationTapped(NotificationResponse response) {
    print('Notification tapped: ${response.payload}');
  }

  // Mostrar notificación inmediata
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'hacker_contacts_channel',
      'Hacker Contacts Notifications',
      channelDescription: 'Notifications for Hacker Contacts app',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@drawable/ic_notification',
      color: Color(0xFF00FF00), // Verde hacker
      ledColor: Color(0xFF00FF00),
      ledOnMs: 1000,
      ledOffMs: 500,
      enableVibration: true,
      playSound: true,
      showWhen: true,
      when: null,
      usesChronometer: false,
      autoCancel: true,
      ongoing: false,
      silent: false,
      largeIcon: DrawableResourceAndroidBitmap('@drawable/ic_notification'),
      styleInformation: BigTextStyleInformation(''),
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

    await _notifications.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  // Mostrar notificación de prueba
  static Future<void> showTestNotification() async {
    await showNotification(
      id: 999,
      title: '> HACKER_NOTIFICATION.exe',
      body: 'System notification test successful!',
      payload: 'test_notification',
    );
  }

  // Mostrar notificación de nuevo contacto
  static Future<void> showNewContactNotification(String contactName) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '> NEW_CONTACT_DETECTED',
      body: 'New contact: $contactName',
      payload: 'new_contact',
    );
  }

  // Mostrar notificación detallada de nuevo contacto
  static Future<void> showDetailedContactNotification({
    required int id,
    required String name,
    required String email,
    required String message,
    required String subject,
    required String createdAt,
  }) async {
    final shortMessage = message.length > 40 ? '${message.substring(0, 40)}...' : message;
    final formattedDate = _formatNotificationDate(createdAt);
    
    await showNotification(
      id: id + 3000, // ID único para notificaciones WebSocket
      title: '> NEW_MESSAGE_RECEIVED.exe',
      body: 'ID: $id\nName: $name\nEmail: $email\nSubject: $subject\nMessage: $shortMessage\nTime: $formattedDate',
      payload: 'detailed_contact_$id',
    );
  }

  // Formatear fecha para notificación
  static String _formatNotificationDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Unknown time';
    }
  }

  // Mostrar notificación de contacto actualizado
  static Future<void> showUpdatedContactNotification(String contactName) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '> CONTACT_UPDATED',
      body: 'Contact updated: $contactName',
      payload: 'updated_contact',
    );
  }

  // Mostrar notificación de contacto eliminado
  static Future<void> showDeletedContactNotification(String contactName) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: '> CONTACT_DELETED',
      body: 'Contact deleted: $contactName',
      payload: 'deleted_contact',
    );
  }

  // Cancelar todas las notificaciones
  static Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  // Cancelar notificación específica
  static Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }
}
