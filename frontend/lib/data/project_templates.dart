/// Starting points for common small-business projects. Each one passes the readiness check
/// as written, but the customer is expected to change anything that does not fit.
/// Budget and deadline are left empty on purpose: they are the customer's call.
class ProjectTemplateText {
  final String name;
  final String title;
  final String problem;
  final String users;
  final List<String> criteria;

  const ProjectTemplateText({
    required this.name,
    required this.title,
    required this.problem,
    required this.users,
    required this.criteria,
  });
}

class ProjectTemplate {
  final String id;

  /// The suggested domain (see project_domains.dart); the customer can change it.
  final String domain;
  final ProjectTemplateText en;
  final ProjectTemplateText ar;

  const ProjectTemplate({required this.id, required this.domain, required this.en, required this.ar});

  ProjectTemplateText text(String languageCode) => languageCode == 'ar' ? ar : en;
}

const projectTemplates = <ProjectTemplate>[
  ProjectTemplate(
    id: 'clinic-booking',
    domain: 'Web',
    en: ProjectTemplateText(
      name: 'Clinic or salon booking',
      title: 'Appointment booking website for a clinic',
      problem: 'Patients book by phone, so the line is busy during working hours and the front desk writes '
          'appointments by hand. Double bookings happen and patients forget their visits.',
      users: 'Patients on their phones, and the front desk on a laptop.',
      criteria: [
        'A visitor can pick a service, a day and a free time slot, and book in under two minutes on a phone.',
        'A time slot that is already booked cannot be chosen by anyone else.',
        'The front desk can see, move and cancel the appointments of any day on one page.',
        'The patient receives a confirmation with the date, time and clinic address after booking.',
        'The owner can change working hours and days off without help from a programmer.',
      ],
    ),
    ar: ProjectTemplateText(
      name: 'حجز مواعيد لعيادة أو صالون',
      title: 'موقع لحجز المواعيد في عيادة',
      problem: 'يحجز المرضى عبر الهاتف، فيبقى الخط مشغولاً خلال ساعات العمل ويكتب الاستقبال المواعيد '
          'يدوياً. تتكرر الحجوزات المزدوجة وينسى المرضى مواعيدهم.',
      users: 'المرضى من هواتفهم، وموظف الاستقبال من حاسوب محمول.',
      criteria: [
        'يستطيع الزائر اختيار خدمة ويوم وموعد متاح، وإتمام الحجز من الهاتف في أقل من دقيقتين.',
        'لا يمكن لأي شخص آخر اختيار موعد محجوز مسبقاً.',
        'يرى موظف الاستقبال مواعيد أي يوم في صفحة واحدة، ويستطيع نقلها أو إلغاءها.',
        'يصل المريضَ بعد الحجز تأكيد فيه التاريخ والوقت وعنوان العيادة.',
        'يستطيع المالك تغيير ساعات العمل وأيام الإجازة دون مساعدة مبرمج.',
      ],
    ),
  ),
  ProjectTemplate(
    id: 'menu-qr',
    domain: 'Web',
    en: ProjectTemplateText(
      name: 'Restaurant menu with QR codes',
      title: 'Online menu with table QR codes for a restaurant',
      problem: 'Printed menus are worn out and prices change often, so customers see old prices and staff '
          'spend time explaining what is available today.',
      users: 'Diners scanning a code at the table, and the owner updating the menu from a phone.',
      criteria: [
        'Scanning the QR code on a table opens the menu on a phone without installing an app.',
        'The owner can add, edit and hide a dish with its photo and price from a phone.',
        'A dish marked as unavailable shows as "not available today" and cannot be missed.',
        'The menu is grouped into sections and loads in under three seconds on a mobile connection.',
        'The menu can be read in Arabic and in English.',
      ],
    ),
    ar: ProjectTemplateText(
      name: 'قائمة طعام برموز QR',
      title: 'قائمة طعام إلكترونية برموز QR على الطاولات لمطعم',
      problem: 'القوائم المطبوعة مهترئة والأسعار تتغير كثيراً، فيرى الزبائن أسعاراً قديمة ويقضي الموظفون '
          'وقتاً في شرح ما هو متوفر اليوم.',
      users: 'الزبائن يمسحون الرمز على الطاولة، والمالك يحدّث القائمة من هاتفه.',
      criteria: [
        'مسح رمز QR على الطاولة يفتح القائمة على الهاتف دون تثبيت أي تطبيق.',
        'يستطيع المالك إضافة طبق وتعديله وإخفاءه مع صورته وسعره من الهاتف.',
        'يظهر الطبق غير المتوفر بعبارة "غير متوفر اليوم" بشكل واضح.',
        'القائمة مقسمة إلى أقسام وتفتح في أقل من ثلاث ثوانٍ على إنترنت الهاتف.',
        'يمكن قراءة القائمة بالعربية والإنجليزية.',
      ],
    ),
  ),
  ProjectTemplate(
    id: 'shop-catalogue',
    domain: 'Web',
    en: ProjectTemplateText(
      name: 'Shop catalogue with WhatsApp orders',
      title: 'Product catalogue website with WhatsApp ordering for a shop',
      problem: 'Customers ask about products and prices one by one in messages, and the shop owner answers '
          'the same questions many times a day instead of serving customers.',
      users: 'Shoppers browsing on their phones, and the shop owner managing products.',
      criteria: [
        'Products are shown with a photo, a price and a short description, grouped by category.',
        'A visitor can search products by name and filter them by category.',
        'An "Order on WhatsApp" button opens a chat with the shop with the product name already written.',
        'The owner can add a product, change its price or mark it out of stock without a programmer.',
        'Every page works on a phone screen 360 pixels wide without sideways scrolling.',
      ],
    ),
    ar: ProjectTemplateText(
      name: 'كتالوج متجر مع طلب عبر واتساب',
      title: 'موقع كتالوج منتجات مع الطلب عبر واتساب لمتجر',
      problem: 'يسأل الزبائن عن المنتجات والأسعار واحداً تلو الآخر عبر الرسائل، ويجيب صاحب المتجر عن '
          'الأسئلة نفسها مرات كثيرة يومياً بدلاً من خدمة الزبائن.',
      users: 'المتسوقون يتصفحون من هواتفهم، وصاحب المتجر يدير المنتجات.',
      criteria: [
        'تظهر المنتجات بصورة وسعر ووصف قصير، مجمّعة حسب الفئة.',
        'يستطيع الزائر البحث عن المنتجات بالاسم وتصفيتها حسب الفئة.',
        'زر "اطلب عبر واتساب" يفتح محادثة مع المتجر وفيها اسم المنتج مكتوباً مسبقاً.',
        'يستطيع المالك إضافة منتج أو تغيير سعره أو تعليمه كنافد دون مبرمج.',
        'تعمل كل صفحة على شاشة هاتف بعرض 360 بكسل دون تمرير أفقي.',
      ],
    ),
  ),
  ProjectTemplate(
    id: 'business-site',
    domain: 'Web',
    en: ProjectTemplateText(
      name: 'Business information website',
      title: 'Information website for a small local business',
      problem: 'People cannot find the business online, so they do not know the opening hours, the location '
          'or the services, and they call to ask basic questions.',
      users: 'New customers searching on their phones, and the owner editing the content.',
      criteria: [
        'The home page shows the services, opening hours, phone number and a map link to the location.',
        'Tapping the phone number on a phone starts a call.',
        'The owner can edit texts, photos and opening hours from a simple admin page.',
        'Each page has its own title and description so it can be found in search engines.',
        'The site works in Arabic from right to left and in English from left to right.',
      ],
    ),
    ar: ProjectTemplateText(
      name: 'موقع تعريفي لنشاط تجاري',
      title: 'موقع تعريفي لنشاط تجاري محلي صغير',
      problem: 'لا يجد الناس النشاط التجاري على الإنترنت، فلا يعرفون ساعات العمل أو الموقع أو الخدمات، '
          'ويتصلون لطرح أسئلة أساسية.',
      users: 'زبائن جدد يبحثون من هواتفهم، والمالك يعدّل المحتوى.',
      criteria: [
        'تعرض الصفحة الرئيسية الخدمات وساعات العمل ورقم الهاتف ورابط الموقع على الخريطة.',
        'الضغط على رقم الهاتف من الجوال يبدأ مكالمة.',
        'يستطيع المالك تعديل النصوص والصور وساعات العمل من صفحة إدارة بسيطة.',
        'لكل صفحة عنوان ووصف خاص بها لتظهر في محركات البحث.',
        'يعمل الموقع بالعربية من اليمين إلى اليسار وبالإنجليزية من اليسار إلى اليمين.',
      ],
    ),
  ),
  ProjectTemplate(
    id: 'loyalty-card',
    domain: 'Mobile',
    en: ProjectTemplateText(
      name: 'Digital loyalty card',
      title: 'Digital loyalty card page for a cafe',
      problem: 'Paper stamp cards get lost or forgotten, so regular customers lose their rewards and the cafe '
          'cannot see how often people come back.',
      users: 'Regular customers on their phones, and the cashier adding stamps.',
      criteria: [
        'A customer can join with a phone number and see their stamps on a phone.',
        'The cashier can add a stamp to a customer in under ten seconds.',
        'After the set number of stamps the card shows a free item that the cashier can mark as used.',
        'A used reward cannot be redeemed a second time.',
        'The owner can see how many stamps and rewards were given each week.',
      ],
    ),
    ar: ProjectTemplateText(
      name: 'بطاقة ولاء رقمية',
      title: 'صفحة بطاقة ولاء رقمية لمقهى',
      problem: 'بطاقات الأختام الورقية تضيع أو تُنسى، فيفقد الزبائن الدائمون مكافآتهم ولا يعرف المقهى '
          'كم مرة يعود الناس.',
      users: 'الزبائن الدائمون من هواتفهم، والكاشير يضيف الأختام.',
      criteria: [
        'يستطيع الزبون الاشتراك برقم هاتفه ورؤية أختامه على الهاتف.',
        'يستطيع الكاشير إضافة ختم لزبون في أقل من عشر ثوانٍ.',
        'بعد عدد الأختام المحدد تُظهر البطاقة صنفاً مجانياً يعلّمه الكاشير كمستخدَم.',
        'لا يمكن استخدام المكافأة نفسها مرة ثانية.',
        'يرى المالك عدد الأختام والمكافآت الممنوحة كل أسبوع.',
      ],
    ),
  ),
  ProjectTemplate(
    id: 'cold-room-alarm',
    domain: 'Embedded',
    en: ProjectTemplateText(
      name: 'Fridge or cold room alarm',
      title: 'Temperature alarm for a shop cold room',
      problem: 'When the cold room warms up at night nobody notices until the morning, and the shop throws '
          'away food it cannot sell. Checking the thermometer by hand is easy to forget.',
      users: 'The shop owner and staff, who get the alarm on their phones.',
      criteria: [
        'A device in the cold room reads the temperature at least once a minute.',
        'The owner gets an SMS within two minutes when the temperature stays above the set limit for ten minutes.',
        'The owner can change the temperature limit without help from a programmer.',
        'After a power cut the device starts again by itself and keeps sending alarms.',
      ],
    ),
    ar: ProjectTemplateText(
      name: 'إنذار حرارة لثلاجة أو غرفة تبريد',
      title: 'جهاز إنذار حرارة لغرفة التبريد في متجر',
      problem: 'عندما ترتفع حرارة غرفة التبريد ليلاً لا يلاحظ أحد حتى الصباح، فيرمي المتجر بضاعة لا يمكن '
          'بيعها. فحص ميزان الحرارة يدوياً يُنسى بسهولة.',
      users: 'صاحب المتجر والعاملون، ويصلهم الإنذار على هواتفهم.',
      criteria: [
        'يقرأ جهاز داخل غرفة التبريد الحرارة مرة كل دقيقة على الأقل.',
        'تصل صاحب المتجر رسالة نصية خلال دقيقتين إذا بقيت الحرارة فوق الحد المحدد عشر دقائق.',
        'يستطيع صاحب المتجر تغيير حد الحرارة دون مساعدة مبرمج.',
        'بعد انقطاع الكهرباء يعمل الجهاز من جديد وحده ويستمر في إرسال الإنذارات.',
      ],
    ),
  ),
];
