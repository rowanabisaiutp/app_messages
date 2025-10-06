import 'package:flutter/material.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'models/contact.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'services/realtime_service.dart';
import 'services/websocket_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializar timezone
  tz.initializeTimeZones();
  
  // Inicializar notificaciones
  await NotificationService.initialize();
  
  // Inicializar WebSocket (opcional, no crashea la app si falla)
  try {
    await WebSocketService.initialize();
  } catch (e) {
    print('> WEBSOCKET_INIT_ERROR - $e');
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HACKER CONTACTS',
      theme: _buildHackerTheme(),
      home: const ContactsPage(),
    );
  }

  ThemeData _buildHackerTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.black,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.black,
        foregroundColor: Colors.green,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.green,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          fontFamily: 'monospace',
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF0A0A0A),
        elevation: 8,
        shadowColor: Colors.green.withOpacity(0.3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Colors.green, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.black,
          elevation: 4,
          shadowColor: Colors.green.withOpacity(0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: Colors.green,
          fontFamily: 'monospace',
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          color: Colors.cyan,
          fontFamily: 'monospace',
          fontWeight: FontWeight.bold,
        ),
        titleLarge: TextStyle(
          color: Colors.yellow,
          fontFamily: 'monospace',
          fontWeight: FontWeight.bold,
        ),
        bodyLarge: TextStyle(
          color: Colors.white,
          fontFamily: 'monospace',
        ),
        bodyMedium: TextStyle(
          color: Colors.green,
          fontFamily: 'monospace',
        ),
        bodySmall: TextStyle(
          color: Colors.grey,
          fontFamily: 'monospace',
        ),
      ),
      colorScheme: const ColorScheme.dark(
        primary: Colors.green,
        secondary: Colors.cyan,
        tertiary: Colors.yellow,
        error: Colors.red,
        surface: Colors.black,
        background: Colors.black,
        onPrimary: Colors.black,
        onSecondary: Colors.black,
        onSurface: Colors.white,
        onBackground: Colors.white,
      ),
    );
  }
}

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  List<Contact> contacts = [];
  bool isLoading = true;
  String? errorMessage;
  final TextEditingController _searchController = TextEditingController();
  bool isSearchMode = false;
  bool isWebSocketEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final loadedContacts = await ApiService.getContacts();
      
      setState(() {
        contacts = loadedContacts;
        isLoading = false;
      });

      // Inicializar monitoreo en tiempo real
      await RealtimeService.initializeWithCurrentContacts(loadedContacts);
      
      // Conectar WebSocket automáticamente
      if (!isWebSocketEnabled) {
        setState(() {
          isWebSocketEnabled = true;
        });
        // Esperar un poco antes de conectar
        Future.delayed(const Duration(seconds: 2), () {
          WebSocketService.forceConnect();
        });
      }
    } catch (e) {
    setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: isSearchMode 
            ? _buildSearchField()
            : const Text('> HACKER_CONTACTS.exe (RECEPTOR)'),
        actions: [
          if (isSearchMode) ...[
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.cyan, width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: IconButton(
                icon: const Icon(Icons.search, color: Colors.cyan),
                onPressed: _searchByEmail,
                tooltip: 'SEARCH_EMAIL',
              ),
            ),
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red, width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.red),
                onPressed: _exitSearchMode,
                tooltip: 'EXIT_SEARCH',
              ),
            ),
          ] else ...[
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.cyan, width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: IconButton(
                icon: const Icon(Icons.search, color: Colors.cyan),
                onPressed: _enterSearchMode,
                tooltip: 'SEARCH_BY_EMAIL',
              ),
            ),
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isWebSocketEnabled ? Colors.green : Colors.red, 
                  width: 1
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: IconButton(
                icon: Icon(
                  isWebSocketEnabled ? Icons.wifi : Icons.wifi_off,
                  color: isWebSocketEnabled ? Colors.green : Colors.red,
                ),
                onPressed: _toggleWebSocket,
                tooltip: isWebSocketEnabled ? 'WEBSOCKET_ON' : 'WEBSOCKET_OFF',
              ),
            ),
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green, width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: IconButton(
                icon: const Icon(Icons.refresh, color: Colors.green),
                onPressed: _loadContacts,
                tooltip: 'REFRESH_DATA',
              ),
            ),
          ],
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black,
              Color(0xFF0A0A0A),
              Colors.black,
            ],
          ),
        ),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '> LOADING_DATA...',
              style: TextStyle(
                color: Colors.green,
                fontSize: 16,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Accessing secure database...',
              style: TextStyle(
                color: Colors.cyan,
                fontSize: 12,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.red, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.warning,
                size: 64,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '> CONNECTION_FAILED',
              style: TextStyle(
                color: Colors.red,
                fontSize: 18,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'ERROR: Unable to access database',
              style: TextStyle(
                color: Colors.yellow,
                fontSize: 14,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 16),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                border: Border.all(color: Colors.red, width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadContacts,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('RETRY_CONNECTION'),
            ),
          ],
        ),
      );
    }

    if (contacts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.cyan, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.storage,
                size: 64,
                color: Colors.cyan,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '> DATABASE_EMPTY',
              style: TextStyle(
                color: Colors.cyan,
                fontSize: 18,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'No contacts found in database',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                border: Border.all(color: Colors.green, width: 1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '> RECEPTOR_MODE.exe - ACTIVE\nWaiting for external messages...\nWebSocket: ${WebSocketService.connectionStatus}\nAuto-receive: ${WebSocketService.isReadyToReceive ? "ENABLED" : "DISABLED"}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 12,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadContacts,
      child: ListView.builder(
        itemCount: contacts.length,
        itemBuilder: (context, index) {
          return _buildContactCard(contacts[index]);
        },
      ),
    );
  }

  Widget _buildContactCard(Contact contact) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A0A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.3),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header con ID y status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.2),
                    border: Border.all(color: Colors.green, width: 1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'ID: ${contact.id}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 12,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.cyan.withOpacity(0.2),
                    border: Border.all(color: Colors.cyan, width: 1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'ACTIVE',
                    style: TextStyle(
                      color: Colors.cyan,
                      fontSize: 10,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Avatar y info principal
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.5),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      contact.name.isNotEmpty ? contact.name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 20,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        contact.name,
                        style: const TextStyle(
                          color: Colors.yellow,
                          fontSize: 16,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        contact.email,
                        style: const TextStyle(
                          color: Colors.cyan,
                          fontSize: 14,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Subject
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                border: Border.all(color: Colors.blue, width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'SUBJECT: ${contact.subject}',
                style: const TextStyle(
                  color: Colors.blue,
                  fontSize: 14,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            
            // Message
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                border: Border.all(color: Colors.white, width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                contact.message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontFamily: 'monospace',
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            
            // Timestamp
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
            Text(
                  'TIMESTAMP: ${_formatDate(contact.createdAt)}',
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.2),
                        border: Border.all(color: Colors.green, width: 1),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: const Text(
                        'VERIFIED',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 9,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _showEditDialog(contact),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.2),
                          border: Border.all(color: Colors.blue, width: 1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Text(
                          'EDIT',
                          style: TextStyle(
                            color: Colors.blue,
                            fontSize: 9,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _showDeleteConfirmation(contact),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.2),
                          border: Border.all(color: Colors.red, width: 1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Text(
                          'DELETE',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 9,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showEditDialog(Contact contact) {
    final nameController = TextEditingController(text: contact.name);
    final emailController = TextEditingController(text: contact.email);
    final subjectController = TextEditingController(text: contact.subject);
    final messageController = TextEditingController(text: contact.message);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A0A0A),
        title: const Text(
          '> EDIT_CONTACT.exe',
          style: TextStyle(
            color: Colors.blue,
            fontFamily: 'monospace',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHackerTextField(
                controller: nameController,
                label: 'NAME',
                icon: Icons.person,
              ),
              const SizedBox(height: 12),
              _buildHackerTextField(
                controller: emailController,
                label: 'EMAIL',
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _buildHackerTextField(
                controller: subjectController,
                label: 'SUBJECT',
                icon: Icons.subject,
              ),
              const SizedBox(height: 12),
              _buildHackerTextField(
                controller: messageController,
                label: 'MESSAGE',
                icon: Icons.message,
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CANCEL',
              style: TextStyle(
                color: Colors.red,
                fontFamily: 'monospace',
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty &&
                  emailController.text.isNotEmpty &&
                  subjectController.text.isNotEmpty &&
                  messageController.text.isNotEmpty) {
                Navigator.pop(context);
                await _updateContact(
                  contact.id,
                  nameController.text,
                  emailController.text,
                  subjectController.text,
                  messageController.text,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'UPDATE',
              style: TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHackerTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.blue, width: 1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: const TextStyle(
          color: Colors.white,
          fontFamily: 'monospace',
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            color: Colors.blue,
            fontFamily: 'monospace',
            fontSize: 12,
          ),
          prefixIcon: Icon(icon, color: Colors.blue, size: 16),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(12),
          filled: true,
          fillColor: Colors.black.withOpacity(0.3),
        ),
      ),
    );
  }

  Future<void> _updateContact(int id, String name, String email, String subject, String message) async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      await ApiService.updateContact(
        id: id,
        name: name,
        email: email,
        subject: subject,
        message: message,
      );

      setState(() {
        isLoading = false;
      });

      // Mostrar notificación de contacto actualizado
      await NotificationService.showUpdatedContactNotification(name);

      // Recargar la lista
      _loadContacts();
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  void _showDeleteConfirmation(Contact contact) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A0A0A),
        title: const Text(
          '> DELETE_CONTACT.exe',
          style: TextStyle(
            color: Colors.red,
            fontFamily: 'monospace',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'WARNING: This action cannot be undone!',
              style: TextStyle(
                color: Colors.yellow,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                border: Border.all(color: Colors.red, width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ID: ${contact.id}',
                    style: const TextStyle(
                      color: Colors.red,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Name: ${contact.name}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 4),
            Text(
                    'Email: ${contact.email}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'monospace',
                    ),
            ),
          ],
        ),
      ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'CANCEL',
              style: TextStyle(
                color: Colors.green,
                fontFamily: 'monospace',
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteContact(contact.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'DELETE',
              style: TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteContact(int id) async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final success = await ApiService.deleteContact(id);

      if (success) {
        setState(() {
          isLoading = false;
        });
        
        // Mostrar notificación de contacto eliminado
        await NotificationService.showDeletedContactNotification('Contact ID: $id');
        
        // Recargar la lista
        _loadContacts();
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  Widget _buildSearchField() {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.cyan, width: 1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(
          color: Colors.white,
          fontFamily: 'monospace',
        ),
        decoration: const InputDecoration(
          hintText: 'Enter email to search...',
          hintStyle: TextStyle(
            color: Colors.grey,
            fontFamily: 'monospace',
            fontSize: 12,
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          prefixIcon: Icon(Icons.email, color: Colors.cyan, size: 16),
        ),
        onSubmitted: (_) => _searchByEmail(),
      ),
    );
  }

  void _enterSearchMode() {
    setState(() {
      isSearchMode = true;
      _searchController.clear();
    });
  }

  void _exitSearchMode() {
    setState(() {
      isSearchMode = false;
      _searchController.clear();
    });
    _loadContacts(); // Recargar todos los contactos
  }

  Future<void> _searchByEmail() async {
    final email = _searchController.text.trim();
    if (email.isEmpty) return;

    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final searchResults = await ApiService.getContactsByEmail(email);
      
      setState(() {
        contacts = searchResults;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  Future<void> _testNotification() async {
    try {
      await NotificationService.showTestNotification();
      
      // Mostrar mensaje de confirmación en la UI
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              '> NOTIFICATION_SENT',
              style: TextStyle(
                color: Colors.black,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: Colors.yellow,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: const BorderSide(color: Colors.yellow, width: 1),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'ERROR: $e',
              style: const TextStyle(
                color: Colors.white,
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: const BorderSide(color: Colors.red, width: 1),
            ),
          ),
        );
      }
    }
  }



  Future<void> _forceRealtimeCheck() async {
    try {
      await RealtimeService.forceCheck();
      _showStatusMessage('> FORCE_CHECK.exe - COMPLETED', Colors.blue);
    } catch (e) {
      _showStatusMessage('> FORCE_CHECK.exe - ERROR: $e', Colors.red);
    }
  }

  void _toggleWebSocket() {
    setState(() {
      isWebSocketEnabled = !isWebSocketEnabled;
    });

    if (isWebSocketEnabled) {
      WebSocketService.connect();
      _showStatusMessage('> WEBSOCKET_CONNECT.exe - ENABLED', Colors.green);
    } else {
      WebSocketService.disconnect();
      _showStatusMessage('> WEBSOCKET_DISCONNECT.exe - DISABLED', Colors.red);
    }
  }

  void _forceWebSocketReconnect() {
    WebSocketService.forceReconnect();
    _showStatusMessage('> WEBSOCKET_FORCE_RECONNECT.exe - INITIATED', Colors.purple);
  }

  // Simular recepción de mensaje desde formulario externo
  Future<void> _simulateExternalMessage() async {
    try {
      // Simular que el servidor envía un evento new-contact
      final testContact = Contact(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        name: 'Usuario Externo',
        email: 'externo@example.com',
        subject: 'Mensaje desde formulario',
        message: 'Este es un mensaje enviado desde un formulario externo',
        createdAt: DateTime.now(),
      );
      
      // Usar la notificación detallada
      await NotificationService.showDetailedContactNotification(
        id: testContact.id,
        name: testContact.name,
        email: testContact.email,
        message: testContact.message,
        subject: testContact.subject,
        createdAt: testContact.createdAt.toIso8601String(),
      );
      
      _showStatusMessage('> SIMULATED_EXTERNAL_MESSAGE.exe - SENT', Colors.cyan);
    } catch (e) {
      _showStatusMessage('> SIMULATED_EXTERNAL_MESSAGE.exe - ERROR: $e', Colors.red);
    }
  }

  Future<void> _testWebSocketNotification() async {
    try {
      // Verificar estado del WebSocket
      print('> TEST_WEBSOCKET.exe - Starting comprehensive WebSocket test...');
      
      // 1. Test network connectivity first
      await WebSocketService.testNetworkConnectivity();
      
      // 2. Check current WebSocket status
      WebSocketService.testConnection();
      final status = WebSocketService.connectionStatus;
      print('> TEST_WEBSOCKET.exe - Current status: $status');
      
      // 3. Force connection if needed
      if (status == 'DISCONNECTED') {
        print('> WEBSOCKET_AUTO_CONNECT.exe - Force connecting...');
        WebSocketService.forceConnect();
        setState(() {
          isWebSocketEnabled = true;
        });
        
        // Wait for connection establishment
        await Future.delayed(const Duration(seconds: 8));
        final newStatus = WebSocketService.connectionStatus;
        print('> WEBSOCKET_AUTO_CONNECT.exe - Status after connection: $newStatus');
        
        // Additional wait if still connecting
        if (newStatus != 'READY') {
          print('> WEBSOCKET_AUTO_CONNECT.exe - Waiting additional time...');
          await Future.delayed(const Duration(seconds: 5));
        }
      }
      
      // 4. Verify reception capabilities
      final finalStatus = WebSocketService.connectionStatus;
      final isReady = WebSocketService.isReadyToReceive;
      
      print('> TEST_WEBSOCKET_COMPREHENSIVE.exe - Final Results:');
      print('> TEST_WEBSOCKET_COMPREHENSIVE.exe - Connection Status: $finalStatus');
      print('> TEST_WEBSOCKET_COMPREHENSIVE.exe - Ready to Receive: $isReady');
      print('> TEST_WEBSOCKET_COMPREHENSIVE.exe - Authenticated: ${WebSocketService.isAuthenticated}');
      print('> TEST_WEBSOCKET_COMPREHENSIVE.exe - Connected: ${WebSocketService.isConnected}');
      print('> TEST_WEBSOCKET_COMPREHENSIVE.exe - App Role: ADMIN (receives web notifications)');
      print('> TEST_WEBSOCKET_COMPREHENSIVE.exe - API Key: proj_xyz789ghi012_project2');
      print('> TEST_WEBSOCKET_COMPREHENSIVE.exe - Target Room: admin-room');
      
      // 5. Show test notification to verify notification system
      await NotificationService.showNotification(
        id: 9998,
        title: '> WEBSOCKET_RECEPTION_TEST.exe',
        body: 'WebSocket Status: $finalStatus\nReady to receive web messages: $isReady\nApp configured as ADMIN receptor',
        payload: 'websocket_comprehensive_test',
      );
      
      // 6. Display comprehensive status message
      String statusMessage = '''> WEBSOCKET_COMPREHENSIVE_TEST.exe - COMPLETED
Status: $finalStatus
Ready to Receive: $isReady
Role: ADMIN (Notification Receptor)
Listening for: new-message, new-contact
Room: admin-room''';
      
      _showStatusMessage(statusMessage, isReady ? Colors.green : Colors.orange);
      
      // 7. Log instructions for web testing
      print('');
      print('> WEB_TESTING_INSTRUCTIONS.exe:');
      print('> 1. Use web interface to send message to admin-room');
      print('> 2. Use endpoint: POST /test-web-message');
      print('> 3. Expected events: new-message or new-contact');
      print('> 4. App should receive notification automatically');
      print('> 5. Check notification panel for received messages');
      print('');
      
    } catch (e) {
      print('> TEST_WEBSOCKET_ERROR - $e');
      _showStatusMessage('> TEST_WEBSOCKET.exe - ERROR: $e', Colors.red);
    }
  }

  // Test specific web-to-mobile message reception
  Future<void> _testWebToMobileReception() async {
    try {
      print('> TEST_WEB_TO_MOBILE.exe - Testing web-to-mobile message reception...');
      
      // 1. Verify WebSocket is ready
      final status = WebSocketService.connectionStatus;
      final isReady = WebSocketService.isReadyToReceive;
      
      print('> TEST_WEB_TO_MOBILE.exe - Current status: $status');
      print('> TEST_WEB_TO_MOBILE.exe - Ready to receive: $isReady');
      
      if (!isReady) {
        _showStatusMessage('> ERROR: WebSocket not ready. Status: $status', Colors.red);
        return;
      }
      
      // 2. Simulate a web-to-mobile message event (like what the web would send)
      print('> TEST_WEB_TO_MOBILE.exe - Simulating web message reception...');
      
      // This simulates the event that would be received from the web client
      final webMessage = {
        'title': '> MESSAGE_FROM_WEB.exe',
        'body': 'Test message sent from web application to mobile app',
        'message': 'This is a test message from the web interface to verify the admin app receives notifications correctly.',
        'sender': 'Web Client',
        'timestamp': DateTime.now().toIso8601String(),
        'room': 'admin-room',
        'type': 'web-to-mobile'
      };
      
      // 3. Show notification as if it came from WebSocket
      await NotificationService.showNotification(
        id: 8888,
        title: webMessage['title'] as String,
        body: webMessage['body'] as String,
        payload: 'web_to_mobile_test',
      );
      
      print('> TEST_WEB_TO_MOBILE.exe - Test notification sent');
      print('> TEST_WEB_TO_MOBILE.exe - This simulates what happens when web sends to admin-room');
      print('> TEST_WEB_TO_MOBILE.exe - App role: ADMIN (notification receptor)');
      print('> TEST_WEB_TO_MOBILE.exe - Expected event: new-message');
      print('> TEST_WEB_TO_MOBILE.exe - Expected room: admin-room');
      
      _showStatusMessage('''> WEB_TO_MOBILE_TEST.exe - COMPLETED
Simulated web message reception
App role: ADMIN (receives notifications)
WebSocket Status: READY
Room: admin-room''', Colors.pink);
      
      // 4. Instructions for real testing
      print('');
      print('> REAL_WEB_TESTING_INSTRUCTIONS.exe:');
      print('> 1. Open web interface at the API URL');
      print('> 2. Use /test-web-message endpoint');
      print('> 3. Send message to admin-room');
      print('> 4. This mobile app should receive notification automatically');
      print('> 5. Event type: new-message');
      print('> 6. API Key: proj_xyz789ghi012_project2');
      print('');
      
    } catch (e) {
      print('> TEST_WEB_TO_MOBILE_ERROR - $e');
      _showStatusMessage('> TEST_WEB_TO_MOBILE.exe - ERROR: $e', Colors.red);
    }
  }

  void _showStatusMessage(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.black,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: color,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: BorderSide(color: color, width: 1),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    RealtimeService.stopMonitoring();
    WebSocketService.dispose();
    _searchController.dispose();
    super.dispose();
  }
}
