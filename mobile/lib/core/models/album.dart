import 'photo.dart';

class Album {
  final int id;
  final int photographerId;
  final String clientName;
  final String eventName;
  final String? accessCode;
  final String shareToken;
  final String? eventDate;
  final int? photosCount;
  final List<Photo>? photos;

  Album({
    required this.id,
    required this.photographerId,
    required this.clientName,
    required this.eventName,
    this.accessCode,
    required this.shareToken,
    this.eventDate,
    this.photosCount,
    this.photos,
  });

  factory Album.fromJson(Map<String, dynamic> json) => Album(
        id: json['id'],
        photographerId: json['photographer_id'],
        clientName: json['client_name'],
        eventName: json['event_name'],
        accessCode: json['access_code'],
        shareToken: json['share_token'],
        eventDate: json['event_date'],
        photosCount: json['photos_count'],
        photos: json['photos'] != null
            ? (json['photos'] as List).map((p) => Photo.fromJson(p)).toList()
            : null,
      );
}
