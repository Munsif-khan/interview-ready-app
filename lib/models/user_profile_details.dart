/// user_profiles/{uid} - optional personal details shared by both products.
/// The name, email and profile picture live on users/{uid}.
/// Every key here is already allowed by firestore.rules (user_profiles).
class UserProfileDetails {
  final String phone;
  final String city;
  final String education;
  final String experience;
  final String careerGoals;
  final List<String> skills;

  const UserProfileDetails({
    this.phone = '',
    this.city = '',
    this.education = '',
    this.experience = '',
    this.careerGoals = '',
    this.skills = const [],
  });

  static const UserProfileDetails empty = UserProfileDetails();

  /// How many of the optional details are filled (0 - total).
  int get filled => [
        phone.isNotEmpty,
        city.isNotEmpty,
        education.isNotEmpty,
        experience.isNotEmpty,
        careerGoals.isNotEmpty,
        skills.isNotEmpty,
      ].where((e) => e).length;

  static const int total = 6;

  Map<String, dynamic> toMap() => {
        'phone': phone,
        'city': city,
        'education': education,
        'experience': experience,
        'careerGoals': careerGoals,
        'skills': skills,
      };

  factory UserProfileDetails.fromMap(Map<String, dynamic> m) {
    final rawSkills = m['skills'];
    return UserProfileDetails(
      phone: (m['phone'] ?? '').toString(),
      city: (m['city'] ?? '').toString(),
      education: (m['education'] ?? '').toString(),
      experience: (m['experience'] ?? '').toString(),
      careerGoals: (m['careerGoals'] ?? '').toString(),
      skills: rawSkills is List
          ? rawSkills.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList()
          : <String>[],
    );
  }

  UserProfileDetails copyWith({
    String? phone,
    String? city,
    String? education,
    String? experience,
    String? careerGoals,
    List<String>? skills,
  }) =>
      UserProfileDetails(
        phone: phone ?? this.phone,
        city: city ?? this.city,
        education: education ?? this.education,
        experience: experience ?? this.experience,
        careerGoals: careerGoals ?? this.careerGoals,
        skills: skills ?? this.skills,
      );
}
