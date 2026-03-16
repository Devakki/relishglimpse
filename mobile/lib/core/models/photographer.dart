class Photographer {
  final int id;
  final int userId;
  final String? bio;
  final String? profilePhoto;
  final String? phone;
  final String? website;
  final String? instagram;
  final String? facebook;
  final String? twitter;
  final List<String>? services;

  Photographer({
    required this.id,
    required this.userId,
    this.bio,
    this.profilePhoto,
    this.phone,
    this.website,
    this.instagram,
    this.facebook,
    this.twitter,
    this.services,
  });

  factory Photographer.fromJson(Map<String, dynamic> json) => Photographer(
        id: json['id'],
        userId: json['user_id'],
        bio: json['bio'],
        profilePhoto: json['profile_photo'],
        phone: json['phone'],
        website: json['website'],
        instagram: json['instagram'],
        facebook: json['facebook'],
        twitter: json['twitter'],
        services: json['services'] != null
            ? List<String>.from(json['services'])
            : null,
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
