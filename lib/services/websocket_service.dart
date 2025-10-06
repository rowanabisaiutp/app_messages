import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;
import '../models/contact.dart';
import 'notification_service.dart';

class WebSocketService {
  static IO.Socket? _socket;
  static bool _isConnected = false;
  static bool _isAuthenticated = false;
  
  static const String socketUrl = 'https://api-websocket-messages.onrender.com/';
  static const String apiKey = 'proj_abc123def456_project1'; // project2 key for mobile app

  // Inicializar conexión WebSocket
  static Future<void> initialize() async {
    try {
      print('> WEBSOCKET_INIT.exe - Connecting to: $socketUrl');
      
      _socket = IO.io(socketUrl, IO.OptionBuilder()
        .setTransports(['websocket', 'polling']) // Add polling as fallback
        .enableAutoConnect()
        .setTimeout(10000) // Increase timeout
        .setReconnectionAttempts(10) // More reconnection attempts
        .setReconnectionDelay(2000) // Longer delay between attempts
        .enableForceNew()
        .enableReconnection()
        .setExtraHeaders({'User-Agent': 'Flutter-Desktop-App'}) // Add user agent
        .build());

      _setupEventListeners();
      
      print('> WEBSOCKET_INIT.exe - Socket created successfully');
    } catch (e) {
      print('> WEBSOCKET_ERROR - Initialization failed: $e');
      // No lanzar la excepción para evitar que crashee la app
    }
  }

  // Configurar listeners de eventos
  static void _setupEventListeners() {
    if (_socket == null) return;

    // Evento de conexión
    _socket!.onConnect((_) {
      print('> WEBSOCKET_CONNECTED.exe - Connected to server');
      print('> WEBSOCKET_CONNECTED.exe - Socket ID: ${_socket!.id}');
      _isConnected = true;
      _authenticate();
    });

    // Evento de desconexión
    _socket!.onDisconnect((_) {
      print('> WEBSOCKET_DISCONNECTED.exe - Disconnected from server');
      _isConnected = false;
      _isAuthenticated = false;
    });

    // Evento de error
    _socket!.onConnectError((error) {
      print('> WEBSOCKET_ERROR - Connection error: $error');
      print('> WEBSOCKET_ERROR - Error type: ${error.runtimeType}');
      print('> WEBSOCKET_ERROR - Error details: ${error.toString()}');
      _isConnected = false;
      _isAuthenticated = false;
    });

    // Evento de error general
    _socket!.onError((error) {
      print('> WEBSOCKET_ERROR - General error: $error');
      print('> WEBSOCKET_ERROR - Error type: ${error.runtimeType}');
    });

    // Evento de reconexión
    _socket!.onReconnect((data) {
      print('> WEBSOCKET_RECONNECT.exe - Reconnected successfully');
      print('> WEBSOCKET_RECONNECT.exe - Attempt number: $data');
    });

    // Evento de intento de reconexión
    _socket!.onReconnectAttempt((data) {
      print('> WEBSOCKET_RECONNECT_ATTEMPT.exe - Attempting reconnection: $data');
    });

    // Evento de error de reconexión
    _socket!.onReconnectError((error) {
      print('> WEBSOCKET_RECONNECT_ERROR - Reconnection failed: $error');
    });

    // Evento de fallo de reconexión
    _socket!.onReconnectFailed((data) {
      print('> WEBSOCKET_RECONNECT_FAILED.exe - All reconnection attempts failed');
    });

    // Evento de autenticación exitosa
    _socket!.on('authenticated', (data) {
      print('> WEBSOCKET_AUTHENTICATED.exe - Authentication successful');
      _isAuthenticated = true;
      
      // Join admin room for receiving web-to-mobile messages
      _joinAdminRoom();
    });

    // Evento de nuevo contacto - RECEPCIÓN AUTOMÁTICA
    _socket!.on('new-contact', (data) {
      print('> WEBSOCKET_NEW_CONTACT.exe - AUTOMATIC RECEPTION');
      print('> WEBSOCKET_NEW_CONTACT.exe - Received new contact: $data');
      print('> WEBSOCKET_NEW_CONTACT.exe - Data type: ${data.runtimeType}');
      _handleNewContact(data);
    });

    // Evento de nuevo mensaje desde web (web to mobile)
    _socket!.on('new-message', (data) {
      print('> WEBSOCKET_NEW_MESSAGE.exe - WEB TO MOBILE MESSAGE');
      print('> WEBSOCKET_NEW_MESSAGE.exe - Received message from web: $data');
      print('> WEBSOCKET_NEW_MESSAGE.exe - Data type: ${data.runtimeType}');
      _handleNewMessage(data);
    });

    // Evento de contacto eliminado
    _socket!.on('contact-deleted', (data) {
      print('> WEBSOCKET_CONTACT_DELETED.exe - Contact deleted: $data');
      _handleContactDeleted(data);
    });

    // Evento de error de autenticación
    _socket!.on('auth-error', (data) {
      print('> WEBSOCKET_AUTH_ERROR - Authentication failed: $data');
      _isAuthenticated = false;
    });

    // Listener genérico para todos los eventos
    _socket!.onAny((event, data) {
      print('> WEBSOCKET_EVENT_RECEIVED - Event: $event, Data: $data');
      
      // Manejar eventos específicos
      if (event == 'new-contact') {
        print('> WEBSOCKET_NEW_CONTACT_DETECTED.exe - Processing new contact...');
        _handleNewContact(data);
      } else if (event == 'contact-deleted') {
        print('> WEBSOCKET_CONTACT_DELETED_DETECTED.exe - Processing deleted contact...');
        _handleContactDeleted(data);
      }
    });
  }

  // Autenticar con el servidor
  static void _authenticate() {
    if (_socket == null || !_isConnected) return;

    print('> WEBSOCKET_AUTH.exe - Sending authentication...');
    print('> WEBSOCKET_AUTH.exe - API Key: $apiKey');
    print('> WEBSOCKET_AUTH.exe - Environment: LOCAL DEVELOPMENT');
    print('> WEBSOCKET_AUTH.exe - Role: admin (receives notifications)');
    
    // Autenticación según documentación de la API
    _socket!.emit('authenticate', {
      'apiKey': apiKey,
      'role': 'admin'
    });
  }

  // Unirse a la sala de administrador
  static void _joinAdminRoom() {
    if (_socket == null || !_isConnected || !_isAuthenticated) return;

    print('> WEBSOCKET_JOIN_ADMIN_ROOM.exe - Joining admin-room...');
    _socket!.emit('join-room', 'admin-room');
    print('> WEBSOCKET_JOIN_ADMIN_ROOM.exe - Mobile app ready to receive web messages');
  }

  // Manejar nuevo mensaje desde web
  static void _handleNewMessage(dynamic data) {
    try {
      print('> PROCESSING_NEW_MESSAGE.exe - Web to Mobile message received');
      print('> PROCESSING_NEW_MESSAGE.exe - Data: $data');
      print('> PROCESSING_NEW_MESSAGE.exe - Data type: ${data.runtimeType}');
      
      // Extraer información del mensaje
      String title = '> WEB_MESSAGE_RECEIVED.exe';
      String body = 'Message received from web application';
      String messageContent = '';
      
      if (data is Map<String, dynamic>) {
        messageContent = data['message']?.toString() ?? 'No message content';
        title = data['title']?.toString() ?? title;
        body = data['body']?.toString() ?? messageContent;
      } else if (data is Map) {
        final dataMap = Map<String, dynamic>.from(data);
        messageContent = dataMap['message']?.toString() ?? 'No message content';
        title = dataMap['title']?.toString() ?? title;
        body = dataMap['body']?.toString() ?? messageContent;
      } else if (data is String) {
        messageContent = data;
        body = data;
      }

      print('> NEW_MESSAGE_PARSED.exe - Title: $title');
      print('> NEW_MESSAGE_PARSED.exe - Body: $body');
      print('> NEW_MESSAGE_PARSED.exe - Content: $messageContent');
      print('> NEW_MESSAGE_PARSED.exe - SHOWING NOTIFICATION FROM WEB...');
      
      // Mostrar notificación inmediata del mensaje web
      _showWebMessageNotification(title, body, messageContent);
    } catch (e) {
      print('> NEW_MESSAGE_ERROR - Error processing web message: $e');
      print('> NEW_MESSAGE_ERROR - Stack trace: ${StackTrace.current}');
    }
  }

  // Manejar nuevo contacto
  static void _handleNewContact(dynamic data) {
    try {
      print('> PROCESSING_NEW_CONTACT.exe - Data: $data');
      print('> PROCESSING_NEW_CONTACT.exe - Data type: ${data.runtimeType}');
      
      // Convertir datos a Contact
      Contact? contact;
      
      if (data is Map<String, dynamic>) {
        print('> PROCESSING_NEW_CONTACT.exe - Processing Map<String, dynamic>');
        contact = Contact.fromJson(data);
      } else if (data is Map) {
        print('> PROCESSING_NEW_CONTACT.exe - Processing Map');
        contact = Contact.fromJson(Map<String, dynamic>.from(data));
      } else if (data is List && data.isNotEmpty) {
        print('> PROCESSING_NEW_CONTACT.exe - Processing List with ${data.length} items');
        final firstItem = data[0];
        if (firstItem is Map<String, dynamic>) {
          contact = Contact.fromJson(firstItem);
        } else if (firstItem is Map) {
          contact = Contact.fromJson(Map<String, dynamic>.from(firstItem));
        }
      } else {
        print('> PROCESSING_NEW_CONTACT.exe - Unknown data format: ${data.runtimeType}');
      }

      if (contact != null) {
        print('> NEW_CONTACT_PARSED.exe - ID: ${contact.id}, Name: ${contact.name}');
        print('> NEW_CONTACT_PARSED.exe - Email: ${contact.email}, Subject: ${contact.subject}');
        print('> NEW_CONTACT_PARSED.exe - Message: ${contact.message}');
        print('> NEW_CONTACT_PARSED.exe - RECEIVED FROM EXTERNAL FORM');
        print('> NEW_CONTACT_PARSED.exe - SHOWING NOTIFICATION AUTOMATICALLY...');
        
        // Mostrar notificación inmediata como receptor - AUTOMÁTICO
        _showNewContactNotification(contact);
      } else {
        print('> NEW_CONTACT_ERROR - Failed to parse contact data');
        print('> NEW_CONTACT_ERROR - Raw data: $data');
      }
    } catch (e) {
      print('> NEW_CONTACT_ERROR - Error processing new contact: $e');
      print('> NEW_CONTACT_ERROR - Stack trace: ${StackTrace.current}');
    }
  }

  // Manejar contacto eliminado
  static void _handleContactDeleted(dynamic data) {
    try {
      print('> PROCESSING_CONTACT_DELETED.exe - Data: $data');
      
      String contactId = 'Unknown';
      if (data is Map<String, dynamic> && data.containsKey('id')) {
        contactId = data['id'].toString();
      } else if (data is Map && data.containsKey('id')) {
        contactId = data['id'].toString();
      }

      // Mostrar notificación de eliminación
      _showContactDeletedNotification(contactId);
    } catch (e) {
      print('> CONTACT_DELETED_ERROR - Error processing deleted contact: $e');
    }
  }

  // Mostrar notificación de nuevo contacto
  static Future<void> _showNewContactNotification(Contact contact) async {
    try {
      // Notificación detallada con toda la información
      await NotificationService.showDetailedContactNotification(
        id: contact.id,
        name: contact.name,
        email: contact.email,
        message: contact.message,
        subject: contact.subject,
        createdAt: contact.createdAt.toIso8601String(),
      );
      
      print('> WEBSOCKET_NOTIFICATION_SENT.exe - New contact: ${contact.name}');
      print('> WEBSOCKET_NOTIFICATION_SENT.exe - Email: ${contact.email}');
      print('> WEBSOCKET_NOTIFICATION_SENT.exe - Subject: ${contact.subject}');
      print('> WEBSOCKET_NOTIFICATION_SENT.exe - ID: ${contact.id}');
      print('> WEBSOCKET_NOTIFICATION_SENT.exe - Created: ${contact.createdAt}');
    } catch (e) {
      print('> WEBSOCKET_NOTIFICATION_ERROR - $e');
    }
  }

  // Mostrar notificación de contacto eliminado
  static Future<void> _showContactDeletedNotification(String contactId) async {
    try {
      await NotificationService.showNotification(
        id: int.tryParse(contactId) ?? 9999 + 4000,
        title: '> CONTACT_DELETED.exe',
        body: 'Contact ID $contactId has been deleted',
        payload: 'websocket_deleted_$contactId',
      );
      
      print('> WEBSOCKET_DELETION_NOTIFICATION_SENT.exe - Contact ID: $contactId');
    } catch (e) {
      print('> WEBSOCKET_DELETION_NOTIFICATION_ERROR - $e');
    }
  }

  // Mostrar notificación de mensaje desde web
  static Future<void> _showWebMessageNotification(String title, String body, String content) async {
    try {
      final notificationId = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 5000;
      final shortContent = content.length > 80 ? '${content.substring(0, 80)}...' : content;
      
      await NotificationService.showNotification(
        id: notificationId,
        title: '> WEB_MESSAGE_RECEIVED.exe',
        body: 'From Web Application\nMessage: $shortContent\nTime: ${DateTime.now().toString().substring(11, 19)}',
        payload: 'websocket_web_message_$notificationId',
      );
      
      print('> WEBSOCKET_WEB_MESSAGE_NOTIFICATION_SENT.exe - Title: $title');
      print('> WEBSOCKET_WEB_MESSAGE_NOTIFICATION_SENT.exe - Content: $content');
    } catch (e) {
      print('> WEBSOCKET_WEB_MESSAGE_NOTIFICATION_ERROR - $e');
    }
  }

  // Conectar WebSocket
  static void connect() {
    if (_socket != null && !_isConnected) {
      print('> WEBSOCKET_CONNECT.exe - Attempting to connect...');
      _socket!.connect();
    } else if (_socket == null) {
      print('> WEBSOCKET_ERROR - Socket is null, reinitializing...');
      initialize().then((_) {
        if (_socket != null) {
          _socket!.connect();
        }
      });
    } else {
      print('> WEBSOCKET_INFO - Already connected or connecting...');
    }
  }

  // Conectar forzadamente
  static void forceConnect() {
    print('> WEBSOCKET_FORCE_CONNECT.exe - Force connecting...');
    disconnect();
    Future.delayed(const Duration(seconds: 1), () {
      initialize().then((_) {
        if (_socket != null) {
          print('> WEBSOCKET_FORCE_CONNECT.exe - Socket created, attempting connection...');
          _socket!.connect();
          
          // Add a timeout check
          Future.delayed(const Duration(seconds: 15), () {
            if (!_isConnected) {
              print('> WEBSOCKET_FORCE_CONNECT.exe - Connection timeout after 15 seconds');
              print('> WEBSOCKET_FORCE_CONNECT.exe - Socket exists: ${_socket != null}');
              if (_socket != null) {
                print('> WEBSOCKET_FORCE_CONNECT.exe - Socket connected status: ${_socket!.connected}');
                print('> WEBSOCKET_FORCE_CONNECT.exe - Socket ID: ${_socket!.id ?? "NULL"}');
              }
            }
          });
        } else {
          print('> WEBSOCKET_FORCE_CONNECT.exe - ERROR: Socket is null after initialization');
        }
      });
    });
  }

  // Forzar reconexión
  static void forceReconnect() {
    print('> WEBSOCKET_FORCE_RECONNECT.exe - Forcing reconnection...');
    disconnect();
    Future.delayed(const Duration(seconds: 2), () {
      initialize().then((_) {
        connect();
      });
    });
  }

  // Desconectar WebSocket
  static void disconnect() {
    if (_socket != null && _isConnected) {
      print('> WEBSOCKET_DISCONNECT.exe - Disconnecting...');
      _socket!.disconnect();
    }
  }

  // Verificar estado de conexión
  static bool get isConnected => _isConnected;
  static bool get isAuthenticated => _isAuthenticated;
  static bool get isReady => _isConnected && _isAuthenticated;

  // Obtener estado del socket
  static String get connectionStatus {
    if (!_isConnected) return 'DISCONNECTED';
    if (!_isAuthenticated) return 'CONNECTED_BUT_NOT_AUTHENTICATED';
    return 'READY';
  }

  // Probar conexión WebSocket
  static void testConnection() {
    print('> WEBSOCKET_TEST.exe - Testing connection...');
    print('> WEBSOCKET_TEST.exe - Socket: ${_socket != null ? "EXISTS" : "NULL"}');
    print('> WEBSOCKET_TEST.exe - Connected: $_isConnected');
    print('> WEBSOCKET_TEST.exe - Authenticated: $_isAuthenticated');
    print('> WEBSOCKET_TEST.exe - Status: $connectionStatus');
    print('> WEBSOCKET_TEST.exe - Environment: LOCAL DEVELOPMENT');
    
    if (_socket != null) {
      print('> WEBSOCKET_TEST.exe - Socket ID: ${_socket!.id}');
      print('> WEBSOCKET_TEST.exe - Socket Connected: ${_socket!.connected}');
    }
  }

  // Verificar si está listo para recibir mensajes
  static bool get isReadyToReceive => _isConnected && _isAuthenticated;

  // Test network connectivity to the server
  static Future<void> testNetworkConnectivity() async {
    try {
      print('> WEBSOCKET_NETWORK_TEST.exe - Testing network connectivity...');
      final response = await http.get(
        Uri.parse('http://192.168.2.106:3000/health'),
        headers: {'User-Agent': 'Flutter-Desktop-App'},
      ).timeout(const Duration(seconds: 10));
      
      print('> WEBSOCKET_NETWORK_TEST.exe - HTTP Response: ${response.statusCode}');
      print('> WEBSOCKET_NETWORK_TEST.exe - Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        print('> WEBSOCKET_NETWORK_TEST.exe - ✓ Server is reachable via HTTP');
      } else {
        print('> WEBSOCKET_NETWORK_TEST.exe - ✗ Server returned status: ${response.statusCode}');
      }
    } catch (e) {
      print('> WEBSOCKET_NETWORK_TEST.exe - ✗ Network test failed: $e');
      print('> WEBSOCKET_NETWORK_TEST.exe - This indicates a network connectivity issue');
    }
  }

  // Limpiar recursos
  static void dispose() {
    if (_socket != null) {
      _socket!.dispose();
      _socket = null;
    }
    _isConnected = false;
    _isAuthenticated = false;
    print('> WEBSOCKET_DISPOSE.exe - Resources cleaned up');
  }
}
