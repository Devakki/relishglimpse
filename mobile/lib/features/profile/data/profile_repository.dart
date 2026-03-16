import 'package:dio/dio.dart';
import '../../../core/api/api_client.dart';
import '../../../core/models/photographer.dart';

class ProfileRepository {
  final ApiClient _apiClient;

  ProfileRepository(this._apiClient);

  /// Authenticated: get own profile
  Future<Photographer> getMyProfile(int photographerId) async {
    final response = await _apiClient.dio.get('/photographer/$photographerId');
    return Photographer.fromJson(response.data);
  }

  /// Public: get any photographer profile (no auth needed)
  Future<Photographer> getPublicProfile(int photographerId) async {
    final response = await _apiClient.dio.get('/portfolio/$photographerId');
    return Photographer.fromJson(response.data);
  }

  /// Public: get photographer profile via album share token
  Future<Photographer> getProfileByToken(String token) async {
    final response = await _apiClient.dio.get('/portfolio/by-token/$token');
    return Photographer.fromJson(response.data);
  }

  Future<Photographer> updateProfile(Map<String, dynamic> data) async {
    final response =
        await _apiClient.dio.put('/photographer/profile', data: data);
    return Photographer.fromJson(response.data);
  }

  Future<String> uploadProfilePhoto(String filePath) async {
    final formData = FormData.fromMap({
      'photo': await MultipartFile.fromFile(filePath),
    });
    final response =
        await _apiClient.dio.post('/photographer/profile/photo', data: formData);
    return response.data['profile_photo'] as String;
  }

  Future<Map<String, dynamic>> uploadPortfolioPhoto(
      String filePath, String? category, bool isFeatured) async {
    final formData = FormData.fromMap({
      'photo': await MultipartFile.fromFile(filePath),
      if (category != null) 'category': category,
      'is_featured': isFeatured ? '1' : '0',
    });
    final response =
        await _apiClient.dio.post('/photographer/portfolio', data: formData);
    return response.data as Map<String, dynamic>;
  }

  Future<void> deletePortfolioPhoto(int id) async {
    await _apiClient.dio.delete('/photographer/portfolio/$id');
  }
}
