import '../l10n/language.dart';

/// Sample content for the graduation prototype (docs/design/motion/DEMO_CONTENT.md).
///
/// Every name, role and quote here is fictional: no real people, companies, brands or logos. Testimonials use
/// initials, never photos. Build with `--dart-define=DEMO_CONTENT=false` to hide all of it; the landing page then
/// shows only live numbers and no stories.
const bool kDemoContent =
    bool.fromEnvironment('DEMO_CONTENT', defaultValue: true);

/// Text in both languages, picked by the current language.
class DemoText {
  final String en;
  final String ar;
  const DemoText(this.en, this.ar);

  String get text => languageManager.isArabic ? ar : en;
}

class DemoTestimonial {
  final String name; // fictional
  final DemoText role;
  final DemoText quote;
  final DemoText result; // e.g. "4 of 4 requirements accepted"
  const DemoTestimonial(
      {required this.name,
      required this.role,
      required this.quote,
      required this.result});
}

/// Fictional stories for the landing carousel. Initials avatars only.
const List<DemoTestimonial> demoTestimonials = [
  DemoTestimonial(
    name: 'Rana Saadeh',
    role: DemoText('Owner of a small dental clinic', 'صاحبة عيادة أسنان صغيرة'),
    quote: DemoText(
      'I wrote four sentences about what the booking app must do. Three programmers answered each one, and I accepted the work one requirement at a time.',
      'كتبت أربع جمل عمّا يجب أن يفعله تطبيق الحجز. أجاب ثلاثة مبرمجين عن كل جملة، وقبلت العمل متطلبًا تلو الآخر.',
    ),
    result: DemoText('4 of 4 requirements accepted', 'قُبل 4 من 4 متطلبات'),
  ),
  DemoTestimonial(
    name: 'Omar Haddad',
    role: DemoText(
        'Mobile developer, Trusted level', 'مطوّر تطبيقات جوال، مستوى موثوق'),
    quote: DemoText(
      'The list I applied to was the list I was checked against. No surprises at delivery, and the accepted work now shows on my profile.',
      'القائمة التي تقدّمت لها هي نفسها التي رُوجع عملي بها. لا مفاجآت عند التسليم، والعمل المقبول يظهر الآن في ملفي.',
    ),
    result: DemoText('Verified in his portfolio', 'موثّق في معرض أعماله'),
  ),
  DemoTestimonial(
    name: 'Lina Barghouti',
    role: DemoText('Runs a family café', 'تدير مقهى عائليًا'),
    quote: DemoText(
      'Comparing applicants side by side made the choice easy. When one menu screen was missing, I asked for a revision with a note instead of an argument.',
      'مقارنة المتقدّمين جنبًا إلى جنب جعلت الاختيار سهلًا. وعندما نقصت شاشة في القائمة، طلبت تعديلًا بملاحظة بدل الجدال.',
    ),
    result: DemoText('1 revision, then accepted', 'تعديل واحد ثم القبول'),
  ),
  DemoTestimonial(
    name: 'Yazan Khoury',
    role: DemoText('Embedded systems programmer', 'مبرمج أنظمة مدمجة'),
    quote: DemoText(
      'A water-tank display with three clear requirements. I knew exactly what "done" meant before I wrote a line of code.',
      'شاشة لمستوى خزان الماء بثلاثة متطلبات واضحة. عرفت بالضبط معنى "منجز" قبل أن أكتب سطرًا واحدًا.',
    ),
    result: DemoText('Completed in 12 days', 'اكتمل في 12 يومًا'),
  ),
];

/// Added to the live counts only while [kDemoContent] is on, so the prototype's small database still reads
/// like a running product. Off: the landing shows the true counts.
const Map<String, int> demoStatsBoost = {
  'projects': 120,
  'requirementsAccepted': 860,
  'programmers': 240,
  'completedEngagements': 95,
};

/// Example requirements for the landing's Scope Coach teaser, picked by words in the visitor's idea. Clearly
/// labelled as an example on screen; the real AI coach runs after sign-up.
class DemoScopeExample {
  final List<String> keywords;
  final List<DemoText> requirements;
  const DemoScopeExample(this.keywords, this.requirements);
}

const List<DemoScopeExample> demoScopeExamples = [
  DemoScopeExample([
    'clinic',
    'doctor',
    'dentist',
    'book',
    'appointment',
    'عيادة',
    'طبيب',
    'حجز',
    'موعد'
  ], [
    DemoText('A patient can book a visit from a phone in under two minutes.',
        'يستطيع المريض حجز زيارة من الهاتف في أقل من دقيقتين.'),
    DemoText('Two patients cannot book the same slot at once.',
        'لا يمكن لمريضين حجز الموعد نفسه في الوقت ذاته.'),
    DemoText('The clinic sees tomorrow\'s bookings on one page every evening.',
        'ترى العيادة حجوزات الغد في صفحة واحدة كل مساء.'),
  ]),
  DemoScopeExample([
    'cafe',
    'café',
    'restaurant',
    'menu',
    'food',
    'qr',
    'مقهى',
    'مطعم',
    'قائمة',
    'طعام'
  ], [
    DemoText(
        'Scanning the table\'s QR code opens the menu in under three seconds.',
        'يفتح مسح رمز الطاولة القائمة في أقل من ثلاث ثوانٍ.'),
    DemoText(
        'Staff can mark a dish as sold out, and it disappears for guests at once.',
        'يستطيع الموظفون تعليم طبق بأنه نفد، فيختفي عن الزبائن فورًا.'),
    DemoText('The menu reads correctly in Arabic and English.',
        'تُقرأ القائمة بشكل صحيح بالعربية والإنجليزية.'),
  ]),
  DemoScopeExample([
    'shop',
    'store',
    'sell',
    'order',
    'wholesale',
    'olive',
    'متجر',
    'محل',
    'بيع',
    'طلب',
    'زيت'
  ], [
    DemoText('A customer can place an order and gets a confirmation message.',
        'يستطيع الزبون تقديم طلب ويصله تأكيد برسالة.'),
    DemoText('The owner can change a price without help from the programmer.',
        'يستطيع صاحب المتجر تغيير السعر دون مساعدة المبرمج.'),
    DemoText('Every order shows its status: new, packed or delivered.',
        'يظهر لكل طلب وضعه: جديد أو مُغلّف أو مُسلّم.'),
  ]),
  DemoScopeExample([
    'sensor',
    'tank',
    'water',
    'device',
    'arduino',
    'embedded',
    'حساس',
    'خزان',
    'ماء',
    'جهاز'
  ], [
    DemoText(
        'The display shows the tank level as a percentage, updated every minute.',
        'تعرض الشاشة مستوى الخزان كنسبة مئوية تتحدّث كل دقيقة.'),
    DemoText('A warning light turns on below 20 percent.',
        'يضيء مصباح تحذير عندما ينخفض المستوى عن 20 بالمئة.'),
    DemoText('The device keeps working after a power cut without setup.',
        'يستمر الجهاز في العمل بعد انقطاع الكهرباء دون إعداد.'),
  ]),
];

/// Used when no keyword matches.
const List<DemoText> demoScopeFallback = [
  DemoText('A first-time user can finish the main task without help.',
      'يستطيع المستخدم الجديد إنجاز المهمة الرئيسية دون مساعدة.'),
  DemoText('Every page works on a phone as well as a laptop.',
      'تعمل كل صفحة على الهاتف كما تعمل على الحاسوب.'),
  DemoText('The owner can change the main texts without a programmer.',
      'يستطيع صاحب المشروع تغيير النصوص الرئيسية دون مبرمج.'),
];

/// Three example requirements for [idea].
List<String> demoRequirementsFor(String idea) {
  final words = idea.toLowerCase();
  for (final example in demoScopeExamples) {
    if (example.keywords.any(words.contains)) {
      return [for (final r in example.requirements) r.text];
    }
  }
  return [for (final r in demoScopeFallback) r.text];
}
