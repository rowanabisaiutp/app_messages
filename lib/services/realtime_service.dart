import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/contact.dart';
import 'notification_service.dart';

class RealtimeService {
  static Timer? _pollingTimer;
  static List<Contact> _lastContacts = [];
  static bool _isMonitoring = false;
  static const String baseUrl = 'https://api-websocket-messages.vercel.app/api';
  static const String apiKey = 'proj_abc123def456_project1';
  static const Duration pollingInterval = Duration(seconds: 10); // Verificar cada 10 segundos

  // Iniciar monitoreo en tiempo real
  static void startMonitoring() {
    if (_isMonitoring) return;
    
    _isMonitoring = true;
    print('> REALTIME_MONITORING.exe - Started');
    
    // Verificar inmediatamente
    _checkForNewMessages();
    
    // Configurar polling periódico
    _pollingTimer = Timer.periodic(pollingInterval, (timer) {
      _checkForNewMessages();
    });
  }

  // Detener monitoreo
  static void stopMonitoring() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _isMonitoring = false;
    print('> REALTIME_MONITORING.exe - Stopped');
  }

  // Verificar nuevos mensajes
  static Future<void> _checkForNewMessages() async {
    try {
      print('> CHECKING_NEW_MESSAGES.exe - ${DateTime.now()}');
      
      final response = await http.get(
        Uri.parse('$baseUrl/contacts'),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
        },
      );

      print('> API_RESPONSE - Status: ${response.statusCode}');
      print('> API_RESPONSE - Body: ${response.body}');

      if (response.statusCode == 200) {
        final dynamic jsonData = json.decode(response.body);
        
        // Manejar diferentes estructuras de respuesta
        List<dynamic> contactsList;
        
        if (jsonData is List) {
          contactsList = jsonData;
        } else if (jsonData is Map<String, dynamic>) {
          if (jsonData.containsKey('data')) {
            contactsList = jsonData['data'] as List<dynamic>;
          } else if (jsonData.containsKey('contacts')) {
            contactsList = jsonData['contacts'] as List<dynamic>;
          } else if (jsonData.containsKey('results')) {
            contactsList = jsonData['results'] as List<dynamic>;
          } else {
            contactsList = [jsonData];
          }
        } else {
          print('> ERROR - Invalid JSON structure');
          return;
        }
        
        final currentContacts = contactsList
            .map((json) => Contact.fromJson(json as Map<String, dynamic>))
            .toList();

        print('> CONTACTS_LOADED - Current: ${currentContacts.length}, Last: ${_lastContacts.length}');

        // Verificar si hay nuevos contactos
        if (_lastContacts.isNotEmpty) {
          final newContacts = _findNewContacts(_lastContacts, currentContacts);
          print('> NEW_CONTACTS_FOUND - Count: ${newContacts.length}');
          
          for (final newContact in newContacts) {
            print('> NEW_CONTACT_DETECTED - ID: ${newContact.id}, Name: ${newContact.name}');
            await _showNewMessageNotification(newContact);
          }
        } else {
          print('> FIRST_LOAD - No previous contacts to compare');
        }

        _lastContacts = currentContacts;
        print('> CONTACTS_UPDATED - Total: ${_lastContacts.length}');
      } else {
        print('> API_ERROR - Status: ${response.statusCode}');
      }
    } catch (e) {
      print('> ERROR_CHECKING_MESSAGES - $e');
    }
  }

  // Encontrar contactos nuevos
  static List<Contact> _findNewContacts(List<Contact> oldContacts, List<Contact> newContacts) {
    final oldIds = oldContacts.map((c) => c.id).toSet();
    return newContacts.where((c) => !oldIds.contains(c.id)).toList();
  }

  // Mostrar notificación de nuevo mensaje
  static Future<void> _showNewMessageNotification(Contact contact) async {
    try {
      print('> SENDING_NOTIFICATION.exe - Contact: ${contact.name}');
      
      // Notificación principal
      await NotificationService.showNotification(
        id: contact.id + 2000, // ID único para notificaciones de nuevos mensajes
        title: '> NEW_MESSAGE.exe',
        body: 'New message from: ${contact.name}',
        payload: 'new_message_${contact.id}',
      );

      // Notificación específica de contacto
      await NotificationService.showNewContactNotification(contact.name);
      
      print('> NOTIFICATION_SENT_SUCCESS - New message from: ${contact.name}');
    } catch (e) {
      print('> NOTIFICATION_ERROR - $e');
    }
  }

  // Inicializar con contactos actuales
  static Future<void> initializeWithCurrentContacts(List<Contact> contacts) async {
    _lastContacts = contacts;
    print('> REALTIME_INIT.exe - Loaded ${contacts.length} contacts');
  }

  // Forzar verificación manual
  static Future<void> forceCheck() async {
    print('> FORCE_CHECK.exe - Manual check triggered');
    await _checkForNewMessages();
  }

  // Verificar si está monitoreando
  static bool get isMonitoring => _isMonitoring;

  // Obtener intervalo de polling
  static Duration get pollingIntervalDuration => pollingInterval;
}
