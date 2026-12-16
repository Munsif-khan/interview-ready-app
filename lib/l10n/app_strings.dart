import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Very small localization layer (English + Urdu).
///
/// English text is the key itself, so a missing Urdu word safely falls back to
/// English. Use it anywhere with:  `context.tr('My Progress')`
/// With values:                     `context.tr('Hello, {name}', {'name': 'Ali'})`
class AppStrings {
  AppStrings(this.locale);
  final Locale locale;

  static const LocalizationsDelegate<AppStrings> delegate = _AppStringsDelegate();
  static const List<Locale> supportedLocales = [Locale('en'), Locale('ur')];

  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings) ?? AppStrings(const Locale('en'));

  bool get isUrdu => locale.languageCode == 'ur';

  String t(String key, [Map<String, String>? args]) {
    String text = isUrdu ? (_ur[key] ?? key) : key;
    if (args != null) {
      args.forEach((k, v) => text = text.replaceAll('{$k}', v));
    }
    return text;
  }

  // Urdu translations. Keys are the English texts used in the app.
  static const Map<String, String> _ur = {
    // Navigation
    'Home': 'ہوم',
    'Interview': 'انٹرویو',
    'IELTS': 'آئیلٹس',
    'History': 'ہسٹری',
    'Profile': 'پروفائل',
    // Home
    'Hello, {name}': 'السلام علیکم، {name}',
    'Your interview is in {n} days': 'آپ کا انٹرویو {n} دن میں ہے',
    'Your interview is today': 'آپ کا انٹرویو آج ہے',
    'Next Interview': 'اگلا انٹرویو',
    'View Plan': 'پلان دیکھیں',
    "Today's Plan": 'آج کا پلان',
    'Start Now': 'ابھی شروع کریں',
    'Open IELTS': 'آئیلٹس کھولیں',
    'My Score': 'میرا اسکور',
    'Quick Actions': 'فوری کام',
    'Make CV': 'سی وی بنائیں',
    'View History': 'ہسٹری دیکھیں',
    'Invite Friends, Get Free Interviews': 'دوستوں کو بلائیں، مفت انٹرویو پائیں',
    'Top Jobs For You': 'آپ کے لیے بہترین نوکریاں',
    'Get Your CV Reviewed by an Expert': 'اپنا سی وی ماہر سے چیک کروائیں',
    // Choose mode
    'Choose How You Want To Practice': 'پریکٹس کا طریقہ چنیں',
    'Start Text': 'ٹیکسٹ شروع کریں',
    'Start Voice': 'وائس شروع کریں',
    'Start Live': 'لائیو شروع کریں',
    'Most Real': 'سب سے اصلی',
    // Interview
    'Submit Answer': 'جواب جمع کریں',
    'Skip': 'چھوڑیں',
    'Submit': 'جمع کریں',
    'Re-record': 'دوبارہ ریکارڈ کریں',
    'Tap to Speak': 'بولنے کے لیے دبائیں',
    'Done Speaking': 'بول چکا',
    'AI Interviewer': 'اے آئی انٹرویور',
    'Listening...': 'سن رہا ہوں...',
    'AI is speaking...': 'اے آئی بول رہا ہے...',
    'Thinking...': 'سوچ رہا ہوں...',
    // Result
    'Your Score': 'آپ کا اسکور',
    'Share Score': 'اسکور شیئر کریں',
    'Confidence': 'اعتماد',
    'English / Fluency': 'انگلش / روانی',
    'Knowledge': 'علم',
    'Mistakes To Fix': 'غلطیاں جو ٹھیک کرنی ہیں',
    'Better Answer': 'بہتر جواب',
    'Your Progress Graph': 'آپ کا پروگریس گراف',
    'Recent Interviews': 'حالیہ انٹرویو',
    'View Full History': 'پوری ہسٹری دیکھیں',
    'Practice Again': 'دوبارہ پریکٹس کریں',
    'Go Home': 'ہوم پر جائیں',
    // History
    'My Progress': 'میری پیش رفت',
    'All your interviews': 'آپ کے تمام انٹرویو',
    'All': 'سب',
    'Text': 'ٹیکسٹ',
    'Voice': 'وائس',
    'Real Conversation': 'اصلی گفتگو',
    'Download Report': 'رپورٹ ڈاؤن لوڈ کریں',
    // IELTS
    'IELTS Preparation': 'آئیلٹس تیاری',
    'Practice all 4 modules with real exam timers': 'اصل امتحان کے ٹائمر کے ساتھ چاروں ماڈیول کی پریکٹس کریں',
    'Listening': 'سننا',
    'Reading': 'پڑھنا',
    'Writing': 'لکھنا',
    'Speaking': 'بولنا',
    'Academic': 'اکیڈمک',
    'General Training': 'جنرل ٹریننگ',
    '1-Day Full Mock Test': 'ایک دن کا مکمل ماک ٹیسٹ',
    // CV
    'Make Your CV': 'اپنا سی وی بنائیں',
    'Download CV PDF': 'سی وی پی ڈی ایف ڈاؤن لوڈ کریں',
    'Make Cover Letter': 'کور لیٹر بنائیں',
    'Get Expert Review': 'ماہر سے ریویو لیں',
    // Bank
    '100 Interview Questions': '100 انٹرویو سوالات',
    'Show Best Answer': 'بہترین جواب دکھائیں',
    // Setup
    'My Interview': 'میرا انٹرویو',
    'Save My Interview': 'میرا انٹرویو محفوظ کریں',
    'Full Name': 'پورا نام',
    'Age': 'عمر',
    'Education': 'تعلیم',
    'Company Name': 'کمپنی کا نام',
    'Interview Date': 'انٹرویو کی تاریخ',
    'Interview Time': 'انٹرویو کا وقت',
    'English Level': 'انگلش لیول',
    'HR Interview': 'ایچ آر انٹرویو',
    'Technical Interview': 'ٹیکنیکل انٹرویو',
    'Both': 'دونوں',
    'Beginner': 'ابتدائی',
    'Intermediate': 'درمیانہ',
    'Advanced': 'ایڈوانس',
    // Settings
    'Settings': 'سیٹنگز',
    'Notifications': 'نوٹیفکیشن',
    'Dark Mode': 'ڈارک موڈ',
    'Language': 'زبان',
    'Manage Subscription': 'سبسکرپشن مینیج کریں',
    'Restore Purchases': 'خریداری بحال کریں',
    'Privacy Policy': 'پرائیویسی پالیسی',
    'Terms of Use': 'شرائط',
    'Delete Account': 'اکاؤنٹ ڈیلیٹ کریں',
    'Logout': 'لاگ آؤٹ',
    // Premium / money
    'Go Premium': 'پریمیم لیں',
    'Start 3-Day Free Trial': '3 دن کا مفت ٹرائل شروع کریں',
    'Maybe later': 'شاید بعد میں',
    'Invite Friends': 'دوستوں کو بلائیں',
    'Jobs': 'نوکریاں',
    'Apply': 'اپلائی کریں',
    'Practice for this job': 'اس نوکری کی پریکٹس کریں',
    'Sponsored': 'اسپانسرڈ',
    // Common
    'Welcome Back': 'خوش آمدید',
    'Login': 'لاگ ان',
    'Next': 'اگلا',
    'Get Started': 'شروع کریں',
    'Try Again': 'دوبارہ کوشش کریں',
    'Cancel': 'منسوخ',
    'Save': 'محفوظ کریں',
    'Loading...': 'لوڈ ہو رہا ہے...',
    'Search': 'تلاش',
    'Allow': 'اجازت دیں',
    'Not now': 'ابھی نہیں',
    'Preparation Plan': 'تیاری کا پلان',
    'Bookmarks': 'بک مارکس',
    'You are offline. Please connect to the internet.': 'آپ آف لائن ہیں۔ براہ کرم انٹرنیٹ سے جڑیں۔',
  };
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'ur';

  @override
  Future<AppStrings> load(Locale locale) =>
      SynchronousFuture<AppStrings>(AppStrings(locale));

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppStrings> old) => false;
}

extension TrX on BuildContext {
  /// Translate an English text key (falls back to English).
  String tr(String key, [Map<String, String>? args]) => AppStrings.of(this).t(key, args);
}
