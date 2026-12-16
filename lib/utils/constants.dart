import 'package:flutter/material.dart';

/// Brand colors and gradients (Part 1 of the design system).
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF4338CA); // Rich Indigo
  static const Color primaryOnDark = Color(0xFFA5B4FC); // readable indigo for dark mode text/icons
  static const Color secondary = Color(0xFF7C3AED); // Vibrant Violet
  static const Color orange = Color(0xFFF97316); // CTA
  static const Color orangeLight = Color(0xFFFB923C);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF0EA5E9);

  // Light mode
  static const Color lightBg = Color(0xFFF4F6FF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE0E7FF);
  static const Color lightBlueHi = Color(0xFFEEF2FF);
  static const Color lightVioletHi = Color(0xFFF5F3FF);
  static const Color lightOrangeHi = Color(0xFFFFF7ED);

  // Dark mode
  static const Color darkBg = Color(0xFF0B1020);
  static const Color darkCard = Color(0xFF151C36);
  static const Color darkBorder = Color(0xFF283152);
  static const Color darkBlueHi = Color(0xFF1E1B4B);
  static const Color darkVioletHi = Color(0xFF2E1065);
  static const Color darkOrangeHi = Color(0xFF431407);

  // Text
  static const Color headingLight = Color(0xFF0F172A);
  static const Color subLight = Color(0xFF334155);
  static const Color bodyLight = Color(0xFF475569);
  static const Color subDark = Color(0xFFE2E8F0);
  static const Color bodyDark = Color(0xFFCBD5E1);
  static const Color hint = Color(0xFF94A3B8);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );

  static const LinearGradient orangeGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [orange, orangeLight],
  );

  static const LinearGradient violetGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF6D28D9), secondary],
  );

  static const LinearGradient blueGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primary, Color(0xFF2563EB)],
  );

  /// Rich 3-stop gradient for hero headers (indigo -> violet -> magenta).
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3730A3), Color(0xFF6D28D9), Color(0xFFA21CAF)],
  );

  /// Teal gradient used for the IELTS section.
  static const LinearGradient tealGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
  );
}

/// Safe opacity helper that works on every Flutter 3.x version.
extension ColorOpacityX on Color {
  Color o(double opacity) =>
      withAlpha((opacity.clamp(0.0, 1.0) * 255).round());
}

/// One selectable job category.
class JobCategory {
  final String name;
  final String subtitle;
  final IconData icon;
  final Color color;
  const JobCategory(this.name, this.subtitle, this.icon, this.color);
}

/// A family of related jobs shown together on the My Interview screen.
class JobGroup {
  final String name;
  final String blurb;
  final IconData icon;
  final Color color;
  final List<String> jobNames;
  const JobGroup(this.name, this.blurb, this.icon, this.color, this.jobNames);
}

class DialCode {
  final String code;
  final String label;
  const DialCode(this.code, this.label);
}

class AppConstants {
  AppConstants._();

  static const String appName = 'Interview Ready';
  static const String tagline = 'Speak. Practice. Get Hired.';

  // Change these to your real pages before publishing.
  static const String termsUrl = 'https://interviewready.app/terms';
  static const String privacyUrl = 'https://interviewready.app/privacy';

  // Limits (see Monetization)
  static const int freeInterviewsPerDay = 1;
  static const int freeBankQuestions = 5;
  static const int maxRewardedAdsPerDay = 3;
  static const int questionsPerInterview = 10;

  static const List<String> educationLevels = [
    'Matric',
    'FSc',
    'Bachelors',
    'Masters',
    'Diploma',
    'Other',
  ];

  /// value stored in Firestore -> label shown to the user
  static const Map<String, String> interviewTypes = {
    'HR': 'HR Interview',
    'Technical': 'Technical Interview',
    'Both': 'Both',
  };

  static const List<String> englishLevels = [
    'Beginner',
    'Intermediate',
    'Advanced',
  ];

  static const List<DialCode> dialCodes = [
    DialCode('+92', '+92 PK'),
    DialCode('+1', '+1 US/CA'),
    DialCode('+44', '+44 UK'),
    DialCode('+91', '+91 IN'),
    DialCode('+880', '+880 BD'),
    DialCode('+61', '+61 AU'),
    DialCode('+971', '+971 AE'),
    DialCode('+966', '+966 SA'),
    DialCode('+974', '+974 QA'),
    DialCode('+965', '+965 KW'),
    DialCode('+968', '+968 OM'),
    DialCode('+973', '+973 BH'),
    DialCode('+90', '+90 TR'),
    DialCode('+20', '+20 EG'),
    DialCode('+93', '+93 AF'),
    DialCode('+98', '+98 IR'),
    DialCode('+94', '+94 LK'),
    DialCode('+977', '+977 NP'),
    DialCode('+60', '+60 MY'),
    DialCode('+65', '+65 SG'),
    DialCode('+62', '+62 ID'),
    DialCode('+66', '+66 TH'),
    DialCode('+84', '+84 VN'),
    DialCode('+63', '+63 PH'),
    DialCode('+86', '+86 CN'),
    DialCode('+81', '+81 JP'),
    DialCode('+82', '+82 KR'),
    DialCode('+64', '+64 NZ'),
    DialCode('+49', '+49 DE'),
    DialCode('+33', '+33 FR'),
    DialCode('+39', '+39 IT'),
    DialCode('+34', '+34 ES'),
    DialCode('+31', '+31 NL'),
    DialCode('+46', '+46 SE'),
    DialCode('+47', '+47 NO'),
    DialCode('+45', '+45 DK'),
    DialCode('+41', '+41 CH'),
    DialCode('+32', '+32 BE'),
    DialCode('+353', '+353 IE'),
    DialCode('+351', '+351 PT'),
    DialCode('+48', '+48 PL'),
    DialCode('+380', '+380 UA'),
    DialCode('+7', '+7 RU'),
    DialCode('+27', '+27 ZA'),
    DialCode('+234', '+234 NG'),
    DialCode('+254', '+254 KE'),
    DialCode('+233', '+233 GH'),
    DialCode('+251', '+251 ET'),
    DialCode('+212', '+212 MA'),
    DialCode('+213', '+213 DZ'),
    DialCode('+55', '+55 BR'),
    DialCode('+52', '+52 MX'),
    DialCode('+54', '+54 AR'),
    DialCode('+57', '+57 CO'),
  ];

  /// All jobs. The first 10 are shown on the Setup screen grid.
  static const List<JobCategory> jobs = [
    JobCategory('Call Center', 'Customer, English', Icons.headset_mic, Color(0xFF2563EB)),
    JobCategory('Web Developer', 'React, Node', Icons.code, Color(0xFF7C3AED)),
    JobCategory('Nurse', 'Patient Care', Icons.medical_services, Color(0xFF10B981)),
    JobCategory('Bank Job', 'Cash, Customer', Icons.account_balance, Color(0xFFF97316)),
    JobCategory('Teacher', 'Class, Students', Icons.menu_book, Color(0xFFEC4899)),
    JobCategory('Cashier', 'Shop, Billing', Icons.payments, Color(0xFF14B8A6)),
    JobCategory('Accountant', 'Books, Tax', Icons.calculate, Color(0xFF92400E)),
    JobCategory('Sales', 'Targets, Clients', Icons.shopping_bag, Color(0xFFEF4444)),
    JobCategory('Driver', 'Routes, Safety', Icons.directions_car, Color(0xFF64748B)),
    JobCategory('Cook/Chef', 'Kitchen, Food', Icons.restaurant, Color(0xFFEAB308)),
    JobCategory('Software Engineer', 'Code, Design', Icons.computer, Color(0xFF4F46E5)),
    JobCategory('Mobile App Developer', 'Flutter, Android', Icons.phone_android, Color(0xFF0EA5E9)),
    JobCategory('Data Analyst', 'Excel, SQL', Icons.bar_chart, Color(0xFF0D9488)),
    JobCategory('Graphic Designer', 'Design, Creative', Icons.brush, Color(0xFFDB2777)),
    JobCategory('Digital Marketer', 'Ads, Social Media', Icons.campaign, Color(0xFFEA580C)),
    JobCategory('Receptionist', 'Front Desk', Icons.contact_phone, Color(0xFF9333EA)),
    JobCategory('Office Assistant', 'Admin, Files', Icons.work, Color(0xFF475569)),
    JobCategory('HR Executive', 'Hiring, People', Icons.groups, Color(0xFF2563EB)),
    JobCategory('Security Guard', 'Safety, Watch', Icons.security, Color(0xFF334155)),
    JobCategory('Electrician', 'Wiring, Repair', Icons.electrical_services, Color(0xFFCA8A04)),
    JobCategory('Delivery Rider', 'Orders, Routes', Icons.delivery_dining, Color(0xFF16A34A)),
    JobCategory('Doctor', 'Medical, Patients', Icons.local_hospital, Color(0xFFDC2626)),
    JobCategory('Pharmacist', 'Medicine, Advice', Icons.medication, Color(0xFF059669)),
    JobCategory('Waiter', 'Service, Guests', Icons.room_service, Color(0xFFD97706)),
    JobCategory('Customer Support', 'Help, Email', Icons.support_agent, Color(0xFF0284C7)),
    JobCategory('Project Manager', 'Plan, Team', Icons.assignment, Color(0xFF7C3AED)),
    JobCategory('Civil Engineer', 'Site, Design', Icons.engineering, Color(0xFF78716C)),
    JobCategory('Lab Technician', 'Tests, Reports', Icons.science, Color(0xFF65A30D)),
    JobCategory('Hotel Staff', 'Guests, Rooms', Icons.hotel, Color(0xFFBE185D)),
    JobCategory('Mechanic', 'Engine, Repair', Icons.build, Color(0xFF57534E)),
    JobCategory('Plumber', 'Pipes, Repair', Icons.plumbing, Color(0xFF0369A1)),
    JobCategory('Carpenter', 'Wood, Furniture', Icons.carpenter, Color(0xFF92400E)),
    JobCategory('Tailor', 'Stitching, Fit', Icons.checkroom, Color(0xFFC026D3)),
    JobCategory('Barber', 'Hair, Style', Icons.content_cut, Color(0xFF475569)),
    JobCategory('Photographer', 'Camera, Edit', Icons.camera_alt, Color(0xFF0891B2)),
    JobCategory('Video Editor', 'Cut, Story', Icons.movie, Color(0xFFE11D48)),
    JobCategory('Content Writer', 'Blog, SEO', Icons.edit, Color(0xFF4338CA)),
    JobCategory('Translator', 'Languages', Icons.translate, Color(0xFF15803D)),
    JobCategory('Lawyer', 'Law, Cases', Icons.gavel, Color(0xFF1E293B)),
    JobCategory('Flight Attendant', 'Travel, Service', Icons.flight, Color(0xFF2563EB)),
    JobCategory('Store Manager', 'Shop, Team', Icons.store, Color(0xFFEA580C)),
    JobCategory('Warehouse Worker', 'Stock, Packing', Icons.warehouse, Color(0xFF78716C)),
    JobCategory('Construction Worker', 'Site, Safety', Icons.construction, Color(0xFFCA8A04)),
    JobCategory('Mechanical Engineer', 'Machines, Design', Icons.precision_manufacturing, Color(0xFF475569)),
    JobCategory('Electrical Engineer', 'Power, Circuits', Icons.bolt, Color(0xFFF59E0B)),
    JobCategory('UI/UX Designer', 'Screens, Users', Icons.design_services, Color(0xFFDB2777)),
    JobCategory('QA Tester', 'Bugs, Testing', Icons.bug_report, Color(0xFF16A34A)),
    JobCategory('DevOps Engineer', 'Cloud, Deploy', Icons.cloud, Color(0xFF0EA5E9)),
    JobCategory('Journalist', 'News, Reports', Icons.newspaper, Color(0xFFB91C1C)),
    JobCategory('Social Media Manager', 'Posts, Growth', Icons.share, Color(0xFF7C3AED)),
  ];

  static List<JobCategory> get featuredJobs => jobs.take(10).toList();

  /// Every job belongs to exactly one group. Used to organise the job picker.
  static const List<JobGroup> jobGroups = [
    JobGroup('Technology', 'Software, data and IT roles', Icons.memory, Color(0xFF4F46E5), [
      'Software Engineer',
      'Web Developer',
      'Mobile App Developer',
      'Data Analyst',
      'QA Tester',
      'DevOps Engineer',
      'UI/UX Designer',
    ]),
    JobGroup('Healthcare', 'Clinical and medical roles', Icons.health_and_safety, Color(0xFF10B981), [
      'Nurse',
      'Doctor',
      'Pharmacist',
      'Lab Technician',
    ]),
    JobGroup('Business, Finance & Law', 'Banking, sales, management', Icons.business_center, Color(0xFFF97316), [
      'Bank Job',
      'Accountant',
      'Sales',
      'HR Executive',
      'Project Manager',
      'Store Manager',
      'Lawyer',
    ]),
    JobGroup('Customer & Office', 'Front desk, support, admin', Icons.support_agent, Color(0xFF2563EB), [
      'Call Center',
      'Customer Support',
      'Receptionist',
      'Office Assistant',
      'Cashier',
    ]),
    JobGroup('Education & Language', 'Teaching and translation', Icons.school, Color(0xFFEC4899), [
      'Teacher',
      'Translator',
    ]),
    JobGroup('Creative & Media', 'Design, content, marketing', Icons.palette, Color(0xFFDB2777), [
      'Graphic Designer',
      'Photographer',
      'Video Editor',
      'Content Writer',
      'Journalist',
      'Digital Marketer',
      'Social Media Manager',
    ]),
    JobGroup('Engineering & Trades', 'Technical and hands-on work', Icons.engineering, Color(0xFF475569), [
      'Civil Engineer',
      'Mechanical Engineer',
      'Electrical Engineer',
      'Electrician',
      'Mechanic',
      'Plumber',
      'Carpenter',
      'Construction Worker',
    ]),
    JobGroup('Hospitality & Travel', 'Food, hotels and flights', Icons.room_service, Color(0xFFD97706), [
      'Cook/Chef',
      'Waiter',
      'Hotel Staff',
      'Flight Attendant',
    ]),
    JobGroup('Transport & Logistics', 'Driving, delivery, warehouses', Icons.local_shipping, Color(0xFF16A34A), [
      'Driver',
      'Delivery Rider',
      'Warehouse Worker',
    ]),
    JobGroup('Personal Services & Safety', 'Security and personal care', Icons.shield, Color(0xFF334155), [
      'Security Guard',
      'Barber',
      'Tailor',
    ]),
  ];

  /// Jobs of one group, in the group's order (unknown names are skipped).
  static List<JobCategory> jobsOfGroup(JobGroup g) => [
        for (final n in g.jobNames)
          if (jobByName(n) != null) jobByName(n)!,
      ];

  /// The group a job belongs to (null if it is not listed in any group).
  static JobGroup? groupOfJob(String jobName) {
    for (final g in jobGroups) {
      if (g.jobNames.contains(jobName)) return g;
    }
    return null;
  }

  /// Experience levels offered in the profile form.
  static const List<String> experienceLevels = [
    'No experience yet',
    'Less than 1 year',
    '1 - 3 years',
    '3 - 5 years',
    '5+ years',
  ];

  static JobCategory? jobByName(String name) {
    for (final j in jobs) {
      if (j.name == name) return j;
    }
    return null;
  }
}
