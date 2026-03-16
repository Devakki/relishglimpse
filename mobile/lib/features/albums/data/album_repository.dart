import 'package:dio/dio.dart';
import '../../../core/api/api_client.dart';
import '../../../core/models/album.dart';

class AlbumRepository {
  final ApiClient _apiClient;

  AlbumRepository(this._apiClient);

  Future<List<Album>> getAlbums() async {
    final response = await _apiClient.dio.get('/albums');
    final data = response.data['data'] as List;
    return data.map((j) => Album.fromJson(j)).toList();
  }

  Future<Album> createAlbum({
    required String clientName,
    required String eventName,
    String? accessCode,
    String? eventDate,
  }) async {
    final response = await _apiClient.dio.post('/albums', data: {
      'client_name': clientName,
      'event_name': eventName,
      if (accessCode != null && accessCode.isNotEmpty) 'access_code': accessCode,
      if (eventDate != null) 'event_date': eventDate,
    });
    return Album.fromJson(response.data);
  }

  Future<Album> getAlbum(int id) async {
    final response = await _apiClient.dio.get('/albums/$id');
    return Album.fromJson(response.data);
  }

  Future<Album> updateAlbum(int id, Map<String, dynamic> data) async {
    final response = await _apiClient.dio.put('/albums/$id', data: data);
    return Album.fromJson(response.data);
  }

  Future<void> deleteAlbum(int id) async {
    await _apiClient.dio.delete('/albums/$id');
  }

  Future<String> getShareLink(int id) async {
    final response = await _apiClient.dio.get('/albums/$id/share-link');
    return response.data['share_url'] as String;
  }

  Future<List<dynamic>> uploadPhotos(
      int albumId, List<String> filePaths, Function(int, int) onProgress) async {
    final formData = FormData();
    for (int i = 0; i < filePaths.length; i++) {
      formData.files.add(MapEntry(
        'photos[]',
        await MultipartFile.fromFile(filePaths[i]),
      ));
    }

    final response = await _apiClient.dio.post(
      '/albums/$albumId/photos',
      data: formData,
      onSendProgress: (sent, total) {
        onProgress(sent, total);
      },
    );

    return response.data as List;
  }

  Future<void> deletePhoto(int photoId) async {
    await _apiClient.dio.delete('/photos/$photoId');
  }
}
