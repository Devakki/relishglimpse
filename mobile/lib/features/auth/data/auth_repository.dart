import '../../../core/api/api_client.dart';
import '../../../core/models/user.dart';

class AuthRepository {
  final ApiClient _apiClient;

  AuthRepository(this._apiClient);

  Future<({User user, String token})> login(
      String email, String password) async {
    final response = await _apiClient.dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });

    final token = response.data['token'] as String;
    await _apiClient.saveToken(token);

    return (
      user: User.fromJson(response.data['user']),
      token: token,
    );
  }

  Future<({User user, String token})> register(
      String name, String email, String password) async {
    final response = await _apiClient.dio.post('/auth/register', data: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': password,
    });

    final token = response.data['token'] as String;
    await _apiClient.saveToken(token);

    return (
      user: User.fromJson(response.data['user']),
      token: token,
    );
  }

  Future<void> logout() async {
    await _apiClient.dio.post('/auth/logout');
    await _apiClient.clearToken();
  }

  Future<User> me() async {
    final response = await _apiClient.dio.get('/auth/me');
    return User.fromJson(response.data);
  }
}
