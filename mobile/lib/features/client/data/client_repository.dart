import '../../../core/api/api_client.dart';
import '../../../core/models/photo.dart';

class ClientRepository {
  final ApiClient _apiClient;

  ClientRepository(this._apiClient);

  Future<Map<String, dynamic>> access(
      String shareToken, String? accessCode) async {
    final response = await _apiClient.dio.post('/client/access', data: {
      'share_token': shareToken,
      if (accessCode != null && accessCode.isNotEmpty)
        'access_code': accessCode,
    });
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getGallery(String token) async {
    final response = await _apiClient.dio.get('/client/album/$token');
    final data = response.data as Map<String, dynamic>;
    return {
      'album': data['album'],
      'photos': (data['photos'] as List)
          .map((p) => Photo.fromJson(p))
          .toList(),
    };
  }

  Future<bool> toggleFavorite(int photoId, String shareToken) async {
    final response = await _apiClient.dio.post('/client/favorite', data: {
      'photo_id': photoId,
      'share_token': shareToken,
    });
    return response.data['is_favorited'] as bool;
  }

  /// Returns a 6-hour signed URL for downloading the original photo.
  Future<String?> getPhotoDownloadUrl(int photoId, String shareToken) async {
    try {
      final response = await _apiClient.dio.get(
        '/client/photos/$photoId/download',
        queryParameters: {'token': shareToken},
      );
      return response.data['download_url'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Returns a signed URL to a zip archive of the entire album.
  Future<Map<String, dynamic>?> getAlbumDownloadUrl(String shareToken) async {
    try {
      final response =
          await _apiClient.dio.get('/client/album/$shareToken/download');
      return response.data as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
