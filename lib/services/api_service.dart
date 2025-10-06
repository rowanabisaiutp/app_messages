import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/contact.dart';

class ApiService {
  static const String baseUrl = 'https://api-websocket-messages.onrender.com/api';
  static const String apiKey = 'proj_abc123def456_project1';

  // GET /api/contacts - Obtener todos los contactos
  static Future<List<Contact>> getContacts() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/contacts'),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
        },
      );

      print('GET /contacts - Status: ${response.statusCode}');
      print('Response body: ${response.body}');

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
          throw Exception('Formato de respuesta no válido');
        }
        
        return contactsList.map((json) => Contact.fromJson(json as Map<String, dynamic>)).toList();
      } else {
        throw Exception('Error al cargar contactos: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // PUT /api/contacts/:id - Actualizar contacto
  static Future<Contact> updateContact({
    required int id,
    required String name,
    required String email,
    required String subject,
    required String message,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/contacts/$id'),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
        },
        body: json.encode({
          'name': name,
          'email': email,
          'subject': subject,
          'message': message,
        }),
      );

      print('PUT /contacts/$id - Status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        return Contact.fromJson(jsonData);
      } else if (response.statusCode == 404) {
        throw Exception('Contacto no encontrado');
      } else {
        throw Exception('Error al actualizar contacto: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // DELETE /api/contacts/:id - Eliminar contacto
  static Future<bool> deleteContact(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/contacts/$id'),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
        },
      );

      print('DELETE /contacts/$id - Status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      } else if (response.statusCode == 404) {
        throw Exception('Contacto no encontrado');
      } else {
        throw Exception('Error al eliminar contacto: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // GET /api/contacts/email/:email - Obtener contactos por email
  static Future<List<Contact>> getContactsByEmail(String email) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/contacts/email/$email'),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
        },
      );

      print('GET /contacts/email/$email - Status: ${response.statusCode}');
      print('Response body: ${response.body}');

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
          throw Exception('Formato de respuesta no válido');
        }
        
        return contactsList.map((json) => Contact.fromJson(json as Map<String, dynamic>)).toList();
      } else if (response.statusCode == 404) {
        return []; // No se encontraron contactos con ese email
      } else {
        throw Exception('Error al buscar contactos por email: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }
}
