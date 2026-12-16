import 'model_utils.dart';

/// users/{uid}
class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final DateTime? createdAt;
  final String plan; // free | monthly | yearly
  final DateTime? planExpiry;
  final int credits;
  final String referralCode;
  final String? referredBy;
  final String country;
  final String fcmToken;
  final String language;
  final bool notificationsOn;
  final bool emailVerified; // set only by the server (verifyEmailOtp)
  final String accountType; // 'job' | 'ielts' | 'both'
  /// False only for brand-new accounts that have not chosen Job / IELTS yet.
  /// Accounts created before this field existed count as already chosen.
  final bool accountTypeSet;

  /// Profile picture (download URL in Firebase Storage: avatars/{uid}/...). '' = none.
  final String photoUrl;

  /// False only for brand-new accounts that have not seen the "Complete your profile"
  /// step yet. Accounts created before this field existed count as done.
  final bool profileSetupDone;

  const UserModel({
    required this.uid,
    this.name = '',
    this.email = '',
    this.phone = '',
    this.createdAt,
    this.plan = 'free',
    this.planExpiry,
    this.credits = 0,
    this.referralCode = '',
    this.referredBy,
    this.country = '',
    this.fcmToken = '',
    this.language = 'en',
    this.notificationsOn = true,
    this.emailVerified = false,
    this.accountType = 'job',
    this.accountTypeSet = true,
    this.photoUrl = '',
    this.profileSetupDone = true,
  });

  /// IELTS-only account.
  bool get isIelts => accountType == 'ielts';

  /// Job-only account.
  bool get isJobOnly => accountType == 'job';

  /// Account with both products.
  bool get isBoth => accountType == 'both';

  /// Access to the Job Interview product.
  bool get hasJob => accountType == 'job' || accountType == 'both';

  /// Access to the IELTS product.
  bool get hasIelts => accountType == 'ielts' || accountType == 'both';

  /// Turns any stored value into one of 'job' | 'ielts' | 'both' (unknown -> 'job').
  static String normalizeType(Object? v) {
    final s = (v ?? 'job').toString();
    return (s == 'ielts' || s == 'both') ? s : 'job';
  }

  /// True only while a paid plan has not expired.
  bool get isPremium =>
      plan != 'free' && (planExpiry?.isAfter(DateTime.now()) ?? false);

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'createdAt': toTs(createdAt),
        'plan': plan,
        'planExpiry': toTs(planExpiry),
        'credits': credits,
        'referralCode': referralCode,
        'referredBy': referredBy,
        'country': country,
        'fcmToken': fcmToken,
        'language': language,
        'notificationsOn': notificationsOn,
        'accountType': accountType,
        'accountTypeSet': accountTypeSet,
        'photoUrl': photoUrl,
        'profileSetupDone': profileSetupDone,
      };

  factory UserModel.fromMap(Map<String, dynamic> m, String uid) => UserModel(
        uid: uid,
        name: (m['name'] ?? '').toString(),
        email: (m['email'] ?? '').toString(),
        phone: (m['phone'] ?? '').toString(),
        createdAt: toDate(m['createdAt']),
        plan: (m['plan'] ?? 'free').toString(),
        planExpiry: toDate(m['planExpiry']),
        credits: toInt(m['credits']),
        referralCode: (m['referralCode'] ?? '').toString(),
        referredBy: m['referredBy']?.toString(),
        country: (m['country'] ?? '').toString(),
        fcmToken: (m['fcmToken'] ?? '').toString(),
        language: (m['language'] ?? 'en').toString(),
        notificationsOn: m['notificationsOn'] is bool ? m['notificationsOn'] as bool : true,
        emailVerified: m['emailVerified'] == true,
        accountType: normalizeType(m['accountType']),
        accountTypeSet: m['accountTypeSet'] != false,
        photoUrl: (m['photoUrl'] ?? '').toString(),
        profileSetupDone: m['profileSetupDone'] != false,
      );

  UserModel copyWith({
    String? name,
    String? email,
    String? phone,
    DateTime? createdAt,
    String? plan,
    DateTime? planExpiry,
    int? credits,
    String? referralCode,
    String? referredBy,
    String? country,
    String? fcmToken,
    String? language,
    bool? notificationsOn,
    bool? emailVerified,
    String? accountType,
    bool? accountTypeSet,
    String? photoUrl,
    bool? profileSetupDone,
  }) =>
      UserModel(
        uid: uid,
        name: name ?? this.name,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        createdAt: createdAt ?? this.createdAt,
        plan: plan ?? this.plan,
        planExpiry: planExpiry ?? this.planExpiry,
        credits: credits ?? this.credits,
        referralCode: referralCode ?? this.referralCode,
        referredBy: referredBy ?? this.referredBy,
        country: country ?? this.country,
        fcmToken: fcmToken ?? this.fcmToken,
        language: language ?? this.language,
        notificationsOn: notificationsOn ?? this.notificationsOn,
        emailVerified: emailVerified ?? this.emailVerified,
        accountType: accountType ?? this.accountType,
        accountTypeSet: accountTypeSet ?? this.accountTypeSet,
        photoUrl: photoUrl ?? this.photoUrl,
        profileSetupDone: profileSetupDone ?? this.profileSetupDone,
      );
}
