part of 'main.dart';

const labels = <String, List<String>>{
  'news': ['All announcements', 'كل الإعلانات'],
  'alerts': ['Notifications', 'التنبيهات'],
  'home': ["Home", "الرئيسية"],
  'settings': ["Settings", "الإعدادات"],
  'guestReadOnly': [
    "Guest preview is read-only. Changes are unavailable.",
    "وضع الضيف للعرض فقط. لا يمكن حفظ التغييرات.",
  ],
  'student': ["Student", "طالب"],
  'teacher': ["Teacher", "مدرّس"],
  'admin': ["Administrator", "مدير"],
  'grades': ["Grades", "الدرجات"],
  'manage': ["Manage grades", "إدارة الدرجات"],
  'messages': ["Message teachers", "مراسلة المدرسين"],
  'students': ["Message students", "مراسلة الطلاب"],
  'send': ["Send messages", "إرسال الرسائل"],
  'thread': ["Conversation", "المحادثة"],
  'announcements': ["Announcements", "الإعلانات"],
  'homework': ["Homework", "الواجبات المنزلية"],
  'assign': ["Send homework", "إرسال الواجبات"],
  'all': ["Whole school", "المدرسة بأكملها"],
  'teachers': ["Teachers only", "المدرسون فقط"],
  'broadcast': ["Send to whole school", "إعلان لكل المدرسة"],
  'staff': ["Send to teachers", "إعلان للمدرسين"],
  'office': ["Administration notices", "إعلانات الإدارة"],
  'attendance': ["Record attendance", "تسجيل الحضور"],
  'history': ["Attendance history", "سجل الحضور"],
  'accounts': ["Manage accounts", "إدارة الحسابات"],
  'account': ["Account", "الحساب"],
  'schedule': ["Upload monthly schedule", "رفع الجدول الشهري"],
  'monthly': ["Monthly schedule", "الجدول الشهري"],
  'catalog': ["School management", "إدارة المدرسة"],
  'classes': ["Classes", "الصفوف"],
  'sections': ["Sections", "الشعب"],
  'subjects': ["Subjects", "المواد"],
  'years': ["Academic years", "السنوات الدراسية"],
  'terms': ["Terms", "الفصول الدراسية"],
  'calendar': ["Calendar", "التقويم"],
  'assignments': ["Teacher assignments", "توزيع المدرسين"],
  'class_id': ["Class", "الصف"],
  'section_id': ["Section", "الشعبة"],
  'subject_id': ["Subject", "المادة"],
  'year_id': ["Academic year", "السنة الدراسية"],
  'term_id': ["Term", "الفصل الدراسي"],
  'student_id': ["Student", "الطالب"],
  'teacher_id': ["Teacher", "المدرّس"],
  'school_id': ["School ID", "الرقم المدرسي"],
  'name': ["Name", "الاسم"],
  'role': ["Role", "الدور"],
  'status': ["Status", "الحالة"],
  'active': ["Active", "نشط"],
  'disabled': ["Disabled", "معطّل"],
  'enrolled': ["This device", "هذا الجهاز"],
  'reset': ["Sign out all devices", "تسجيل الخروج من جميع الأجهزة"],
  'disable': ["Disable", "تعطيل"],
  'activate': ["Activate", "تفعيل"],
  'delete': ["Delete", "حذف"],
  'remove': ["Remove", "إزالة"],
  'reissue': ["Replace code and QR", "إعادة إصدار الرمز وQR"],
  'code': ["Login code", "رمز الدخول"],
  'login': ["Sign in", "تسجيل الدخول"],
  'logout': ["Sign out", "تسجيل الخروج"],
  'retry': ["Retry", "إعادة المحاولة"],
  'theme': ["Appearance", "المظهر"],
  'lang': ["Language", "اللغة"],
  'light': ["Light", "فاتح"],
  'dark': ["Dark", "داكن"],
  'system': ["Follow system", "حسب الجهاز"],
  'motion': ["Animation intensity", "شدة الحركة"],
  'reduced': ["Reduced", "مخفّضة"],
  'full': ["Full", "كاملة"],
  'sound': ["Sound effects", "المؤثرات الصوتية"],
  'haptic': ["Haptic feedback", "الاهتزاز التفاعلي"],
  'search': ["Search", "بحث"],
  'empty': ["Nothing to show yet", "لا توجد بيانات حالياً"],
  'save': ["Save", "حفظ"],
  'saved': ["Saved", "تم الحفظ"],
  'add': ["Add", "إضافة"],
  'edit': ["Edit", "تعديل"],
  'cancel': ["Cancel", "إلغاء"],
  'withdraw': ["Withdraw", "سحب المنشور"],
  'day': ["Date", "التاريخ"],
  'month': ["Month", "الشهر"],
  'title': ["Title", "العنوان"],
  'body': ["Text", "النص"],
  'due': ["Due date", "موعد التسليم"],
  'audience': ["Audience", "الجمهور"],
  'post': ["Publication", "المنشور"],
  'grade': ["Grade", "الدرجة"],
  'score': [
    "Score must be between zero and the maximum",
    "يجب أن تكون الدرجة بين صفر والدرجة القصوى",
  ],
  'maximum': ["Maximum", "الدرجة القصوى"],
  'feedback': ["Feedback (optional)", "ملاحظات (اختياري)"],
  'from': ["From", "من"],
  'to': ["To", "إلى"],
  'present': ["Present", "حاضر"],
  'absent': ["Absent", "غائب"],
  'late': ["Late", "متأخر"],
  'excused': ["Excused", "بعذر"],
  'publish': ["Publish", "نشر"],
  'preview': ["Preview", "معاينة"],
  'school': ["School day", "يوم دراسي"],
  'holiday': ["Non-school day", "يوم عطلة"],
  'invalid': [
    "Check the required fields and values",
    "تحقق من الحقول المطلوبة والقيم",
  ],
  'session': [
    "Session ended. Sign in again.",
    "انتهت الجلسة. سجّل الدخول مجدداً.",
  ],
  'otpInvalid': [
    'Invalid or used code. Wait for a new code and try again.',
    'الرمز غير صالح أو مستخدم. انتظر رمزاً جديداً وحاول مجدداً.',
  ],
  'otpRequired': ['Enter the authenticator code', 'أدخل رمز تطبيق المصادقة'],
  'quota': [
    'Daily limit reached. Try again after midnight UTC.',
    'بلغت الحد اليومي. حاول بعد منتصف الليل بالتوقيت العالمي.',
  ],
  'maintenance': [
    'School service is in read-only mode. Try again later.',
    'خدمة المدرسة للقراءة فقط حالياً. أعد المحاولة لاحقاً.',
  ],
  'privacy': ['Privacy', 'الخصوصية'],
  'export': ['Download my data', 'تنزيل بياناتي'],
  'credentials': [
    "Invalid login code or inactive account",
    "رمز غير صالح أو حساب غير نشط",
  ],
  'limit': [
    "Too many attempts. Try again in five minutes.",
    "محاولات كثيرة. أعد المحاولة بعد خمس دقائق.",
  ],
  'forbidden': ["You do not have access", "ليس لديك صلاحية الوصول"],
  'weak': [
    "Use 16–64 Latin letters and digits, including both. Dash and underscore allowed.",
    "استخدم 16–64 حرفاً لاتينياً ورقماً معاً. يسمح بالشرطة والشرطة السفلية.",
  ],
  'last': [
    "The last active administrator must remain",
    "لا يمكن إلغاء آخر مدير نشط",
  ],
  'duplicate': ["This record already exists", "هذا السجل موجود مسبقاً"],
  'linked': [
    "Other records depend on this item",
    "توجد سجلات مرتبطة بهذا العنصر",
  ],
  'file': [
    "Choose up to 3 PDF, PNG or JPEG files, 3 MB each",
    "اختر حتى 3 ملفات PDF أو PNG أو JPEG بحجم 3 ميغابايت لكل ملف",
  ],
  'csv': [
    "Check the CSV header, lesson numbers, dates, names and times",
    "تحقق من عناوين CSV وأرقام الدروس والتواريخ والأسماء والأوقات",
  ],
  'range': [
    "Select an ordered range up to one year",
    "اختر فترة مرتبة لا تتجاوز سنة",
  ],
  'https': ["Secure server URL required", "يلزم عنوان خادم آمن"],
  'server': ["Server error. Please retry.", "خطأ في الخادم. أعد المحاولة."],
};
const icons = {
  'grades': PhosphorIconsDuotone.exam,
  'messages': PhosphorIconsDuotone.chatsCircle,
  'announcements': PhosphorIconsDuotone.bellRinging,
  'homework': PhosphorIconsDuotone.notebook,
  'assign': PhosphorIconsDuotone.notePencil,
  'broadcast': PhosphorIconsDuotone.megaphone,
  'students': PhosphorIconsDuotone.chats,
  'office': PhosphorIconsDuotone.envelopeOpen,
  'manage': PhosphorIconsDuotone.listNumbers,
  'attendance': PhosphorIconsDuotone.listChecks,
  'accounts': PhosphorIconsDuotone.users,
  'staff': PhosphorIconsDuotone.presentationChart,
  'schedule': PhosphorIconsDuotone.calendarBlank,
  'send': PhosphorIconsDuotone.chats,
  'history': PhosphorIconsDuotone.clipboard,
  'catalog': PhosphorIconsDuotone.books,
  'settings': PhosphorIconsDuotone.gearSix,
};

extension Dashboard on SchoolState {
  List<String> get cards => student
      ? ['grades', 'messages', 'announcements', 'homework']
      : teacher
      ? ['assign', 'broadcast', 'students', 'office', 'manage', 'attendance']
      : [
          'accounts',
          'staff',
          'broadcast',
          'schedule',
          'send',
          'history',
          'catalog',
        ];
  int count(String key) {
    if (['messages', 'students', 'send'].contains(key)) {
      return prefs['messages'] == false
          ? 0
          : rows('counts').fold<int>(0, (sum, c) => sum + c['n'] as int);
    }
    final hw = key == 'homework';
    if (![
          'homework',
          'announcements',
          'office',
          'broadcast',
          'staff',
        ].contains(key) ||
        prefs[hw ? 'homework' : 'announcements'] == false) {
      return 0;
    }
    return posts(
      key,
    ).where((p) => !p['read'] && p['author'] != me['id']).length;
  }

  Widget badge(int n, Widget child) =>
      CountBadge(count: n, reduced: reduced, child: child);
  Widget logout(BuildContext ctx) => Magnetic(
    child: ListTile(
      leading: const Icon(PhosphorIconsBold.signOut),
      title: Text(label('logout')),
      onTap: () => run(() async {
        if (await confirm(ctx, 'logout')) {
          await api.call('logout');
          await clear();
        }
      }),
    ),
  );
}

class Volume extends StatefulWidget {
  final double value;
  final String title;
  final ValueChanged<double> save;
  const Volume({
    super.key,
    required this.value,
    required this.title,
    required this.save,
  });
  @override
  State<Volume> createState() => _VolumeState();
}

class _VolumeState extends State<Volume> {
  double? temp;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(widget.title),
      Slider(
        value: temp ?? widget.value,
        onChanged: (v) => setState(() => temp = v),
        onChangeEnd: (v) {
          setState(() => temp = null);
          widget.save(v);
        },
      ),
    ],
  );
}
