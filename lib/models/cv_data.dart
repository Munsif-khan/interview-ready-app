import 'model_utils.dart';

/// cv_data/{uid}
class CvData {
  final String uid;
  final String name;
  final String email;
  final String phone; // optional
  final String location;
  final List<Map<String, String>> education; // {degree, school, year}
  final List<String> skills;
  final List<Map<String, String>> experience; // {title, company, period, details}
  final String summary;
  final String template; // classic | modern | minimal
  final String pdfUrl;

  const CvData({
    required this.uid,
    this.name = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.education = const [],
    this.skills = const [],
    this.experience = const [],
    this.summary = '',
    this.template = 'classic',
    this.pdfUrl = '',
  });

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'location': location,
        'education': education,
        'skills': skills,
        'experience': experience,
        'summary': summary,
        'template': template,
        'pdfUrl': pdfUrl,
      };

  factory CvData.fromMap(Map<String, dynamic> m, String uid) {
    List<Map<String, String>> maps(dynamic v) => [
          if (v is List)
            for (final e in v)
              if (e is Map) e.map((k, val) => MapEntry(k.toString(), val.toString())),
        ];
    return CvData(
      uid: uid,
      name: (m['name'] ?? '').toString(),
      email: (m['email'] ?? '').toString(),
      phone: (m['phone'] ?? '').toString(),
      location: (m['location'] ?? '').toString(),
      education: maps(m['education']),
      skills: strList(m['skills']),
      experience: maps(m['experience']),
      summary: (m['summary'] ?? '').toString(),
      template: (m['template'] ?? 'classic').toString(),
      pdfUrl: (m['pdfUrl'] ?? '').toString(),
    );
  }

  CvData copyWith({
    List<String>? skills,
    List<Map<String, String>>? experience,
    String? summary,
    String? template,
    String? pdfUrl,
  }) =>
      CvData(
        uid: uid,
        name: name,
        email: email,
        phone: phone,
        location: location,
        education: education,
        skills: skills ?? this.skills,
        experience: experience ?? this.experience,
        summary: summary ?? this.summary,
        template: template ?? this.template,
        pdfUrl: pdfUrl ?? this.pdfUrl,
      );
}
