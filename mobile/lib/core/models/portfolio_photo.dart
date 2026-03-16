class PortfolioPhoto {
  final int id;
  final int photographerId;
  final String? category;
  final String photoPath;
  final bool isFeatured;
  final String? photoUrl; // signed CloudFront URL

  PortfolioPhoto({
    required this.id,
    required this.photographerId,
    this.category,
    required this.photoPath,
    this.isFeatured = false,
    this.photoUrl,
  });

  factory PortfolioPhoto.fromJson(Map<String, dynamic> json) => PortfolioPhoto(
        id: json['id'],
        photographerId: json['photographer_id'],
        category: json['category'],
        photoPath: json['photo_path'] ?? '',
        isFeatured: json['is_featured'] ?? false,
        photoUrl: json['photo_url'],
      );
}
