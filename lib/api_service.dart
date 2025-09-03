// lib/api_service.dart
import 'package:dio/dio.dart';
import 'package:lev_flutter_sdk/lev_flutter_sdk.dart';

// Import the User class from main.dart
import 'main.dart';

class ApiService {
  static late LeviathanSDK _sdk;
  static final Map<String, Dio> _clients = {};
  static final Map<String, String> _modes = {};

  static Future<void> initialize() async {
    // Load SDK with lev.yaml
    _sdk = await LeviathanSDK.initialize();

    // Discover services declared in lev.yaml
    final serviceUrls = await _sdk.autoDiscover();

    // Create Dio clients for each discovered service
    for (final entry in serviceUrls.entries) {
      _clients[entry.key] = Dio(
        BaseOptions(
          baseUrl: entry.value,
          connectTimeout: const Duration(seconds: 5),
        ),
      );
      // Track how it was connected (resolver/proxy)
      // SDK itself doesn't expose this, so we approximate:
      _modes[entry.key] = entry.value.contains('127.0.0.1')
          ? 'Proxy'
          : 'Resolver';
    }
  }

  static Dio getClient(String serviceName) {
    final client = _clients[serviceName];
    if (client == null) {
      throw Exception('Service $serviceName not discovered/configured');
    }
    return client;
  }

  // Fixed: Fetch users from `test-api` and properly convert to List<User>
  static Future<List<User>> getUsers() async {
    final client = getClient('test-api');
    final response = await client.get('/users');

    // Convert the dynamic list to a list of User objects
    final List<dynamic> usersData = response.data['users'];
    return usersData.map((userData) => User.fromJson(userData)).toList();
  }

  static Future<Map<String, dynamic>> getServiceInfo() async {
    final client = getClient('test-api');
    final response = await client.get('/info');
    return response.data;
  }

  static Future<Map<String, dynamic>> createUser(
    String name,
    String role,
  ) async {
    final client = getClient('test-api');
    final response = await client.post(
      '/users',
      data: {'name': name, 'role': role},
    );
    return response.data;
  }

  static String getConnectionMode(String serviceName) {
    return _modes[serviceName] ?? 'Unknown';
  }

  static void dispose() {
    _sdk.dispose();
  }
}
