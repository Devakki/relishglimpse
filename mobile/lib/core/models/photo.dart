class Photo {
  final int id;
  final int albumId;
  final String originalPath;
  final String thumbnailPath;
  final int? fileSize;
  final bool isFavorited;
  // CloudFront signed URLs (from client gallery endpoint)
  final String? originalUrl;
  final String? thumbnailUrl;

  Photo({
    required this.id,
    required this.albumId,
    required this.originalPath,
    required this.thumbnailPath,
    this.fileSize,
    this.isFavorited = false,
    this.originalUrl,
    this.thumbnailUrl,
  });

  factory Photo.fromJson(Map<String, dynamic> json) => Photo(
        id: json['id'],
        albumId: json['album_id'] ?? 0,
        originalPath: json['original_path'] ?? '',
        thumbnailPath: json['thumbnail_path'] ?? '',
        fileSize: json['file_size'],
        isFavorited: json['is_favorited'] ?? false,
        originalUrl: json['original_url'],
        thumbnailUrl: json['thumbnail_url'],
      );
}
