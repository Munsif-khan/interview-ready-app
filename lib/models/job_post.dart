import 'model_utils.dart';

/// jobs/{jobId}
class JobPost {
  final String id;
  final String title;
  final String company;
  final String city;
  final String country;
  final String category;
  final String salary;
  final String description;
  final String applyUrl;
  final String type; // free | sponsored
  final String postedBy;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final bool isActive;

  const JobPost({
    this.id = '',
    required this.title,
    required this.company,
    this.city = '',
    this.country = '',
    this.category = '',
    this.salary = '',
    this.description = '',
    this.applyUrl = '',
    this.type = 'free',
    this.postedBy = '',
    this.createdAt,
    this.expiresAt,
    this.isActive = true,
  });

  bool get isSponsored => type == 'sponsored';

  Map<String, dynamic> toMap() => {
        'title': title,
        'company': company,
        'city': city,
        'country': country,
        'category': category,
        'salary': salary,
        'description': description,
        'applyUrl': applyUrl,
        'type': type,
        'postedBy': postedBy,
        'createdAt': toTs(createdAt),
        'expiresAt': toTs(expiresAt),
        'isActive': isActive,
      };

  factory JobPost.fromMap(Map<String, dynamic> m, String id) => JobPost(
        id: id,
        title: (m['title'] ?? '').toString(),
        company: (m['company'] ?? '').toString(),
        city: (m['city'] ?? '').toString(),
        country: (m['country'] ?? '').toString(),
        category: (m['category'] ?? '').toString(),
        salary: (m['salary'] ?? '').toString(),
        description: (m['description'] ?? '').toString(),
        applyUrl: (m['applyUrl'] ?? '').toString(),
        type: (m['type'] ?? 'free').toString(),
        postedBy: (m['postedBy'] ?? '').toString(),
        createdAt: toDate(m['createdAt']),
        expiresAt: toDate(m['expiresAt']),
        isActive: m['isActive'] is bool ? m['isActive'] as bool : true,
      );

  JobPost copyWith({
    String? title,
    String? company,
    String? city,
    String? country,
    String? category,
    String? salary,
    String? description,
    String? applyUrl,
    String? type,
    String? postedBy,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? isActive,
  }) =>
      JobPost(
        id: id,
        title: title ?? this.title,
        company: company ?? this.company,
        city: city ?? this.city,
        country: country ?? this.country,
        category: category ?? this.category,
        salary: salary ?? this.salary,
        description: description ?? this.description,
        applyUrl: applyUrl ?? this.applyUrl,
        type: type ?? this.type,
        postedBy: postedBy ?? this.postedBy,
        createdAt: createdAt ?? this.createdAt,
        expiresAt: expiresAt ?? this.expiresAt,
        isActive: isActive ?? this.isActive,
      );
}
