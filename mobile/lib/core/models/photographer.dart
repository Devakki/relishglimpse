import 'portfolio_photo.dart';
import 'user.dart';

class Photographer {
  final int id;
  final int userId;
  final String? bio;
  final String? profilePhoto;
  final String? profilePhotoUrl; // signed URL
  final String? phone;
  final String? website;
  final String? instagram;
  final String? facebook;
  final String? twitter;
  final List<String>? services;
  final List<PortfolioPhoto>? portfolioPhotos;
  final User? user; // populated on public profile

  Photographer({
    required this.id,
    required this.userId,
    this.bio,
    this.profilePhoto,
    this.profilePhotoUrl,
    this.phone,
    this.website,
    this.instagram,
    this.facebook,
    this.twitter,
    this.services,
    this.portfolioPhotos,
    this.user,
  });

  factory Photographer.fromJson(Map<String, dynamic> json) => Photographer(
        id: json['id'],
        userId: json['user_id'],
        bio: json['bio'],
        profilePhoto: json['profile_photo'],
        profilePhotoUrl: json['profile_photo_url'],
        phone: json['phone'],
        website: json['website'],
        instagram: json['instagram'],
        facebook: json['facebook'],
        twitter: json['twitter'],
        services: json['services'] != null
            ? List<String>.from(json['services'])
            : null,
        portfolioPhotos: json['portfolio_photos'] != null
            ? (json['portfolio_photos'] as List)
                .map((p) => PortfolioPhoto.fromJson(p))
                .toList()
            : null,
        user: json['user'] != null ? User.fromJson(json['user']) : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'bio': bio,
        'profile_photo': profilePhoto,
        'phone': phone,
        'website': website,
        'instagram': instagram,
        'facebook': facebook,
        'twitter': twitter,
        'services': services,
      };
}
