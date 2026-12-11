part of 'main.dart';

const labels = <String, List<String>>{
  'home': ["Home", "الرئيسية"],
  'settings': ["Settings", "الإعدادات"],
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
  'enrolled': ["Enrolled", "مسجل"],
  'reset': ["Reset device", "إلغاء ربط الجهاز"],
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
  'credentials': [
    "Invalid login code or inactive account",
    "رمز غير صالح أو حساب غير نشط",
  ],
  'device': [
    "Another device is enrolled. Contact school administration.",
    "الحساب مرتبط بجهاز آخر. راجع إدارة المدرسة.",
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
  'grades': Icons.workspace_premium_rounded,
  'messages': Icons.forum_rounded,
  'announcements': Icons.campaign_rounded,
  'homework': Icons.menu_book_rounded,
  'assign': Icons.edit_note_rounded,
  'broadcast': Icons.campaign_rounded,
  'students': Icons.forum_rounded,
  'office': Icons.mark_email_unread_rounded,
  'manage': Icons.grading_rounded,
  'attendance': Icons.fact_check_rounded,
  'accounts': Icons.manage_accounts_rounded,
  'staff': Icons.record_voice_over_rounded,
  'schedule': Icons.calendar_month_rounded,
  'send': Icons.send_rounded,
  'history': Icons.event_available_rounded,
  'catalog': Icons.school_rounded,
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

  Widget badge(int n, Widget child) => n == 0
      ? child
      : Badge(
          backgroundColor: gold,
          textColor: navy,
          label: reduced
              ? Text('$n')
              : Text(
                  '$n',
                  key: ValueKey(n),
                ).animate().scale(curve: Curves.easeOutBack, duration: 350.ms),
          child: child,
        );
  Widget enter(Widget child, int i) => reduced
      ? child
      : child
            .animate(delay: (i * 45).ms)
            .fadeIn(duration: 280.ms)
            .slideY(
              begin: prefs['motion'] == 'full' ? .40 : .28,
              end: 0,
              duration: prefs['motion'] == 'full' ? 700.ms : 620.ms,
              curve: Curves.easeOutBack,
            )
            .scale(
              begin: const Offset(.84, .84),
              duration: 580.ms,
              curve: Curves.easeOutBack,
            );
  Widget shell(BuildContext ctx) {
    final home = page == 'home';
    final content = KeyedSubtree(
      key: ValueKey(page),
      child: page == 'thread'
          ? conversation(ctx)
          : Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: home ? 620 : 820),
                child: RefreshIndicator(
                  onRefresh: () => run(() async {
                    await sync();
                    if (['history', 'attendance'].contains(page)) {
                      await history();
                    }
                  }),
                  child: ListView(
                    key: ValueKey('list-$page'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: body(ctx),
                  ),
                ),
              ),
            ),
    );
    return PopScope(
      canPop: home && !busy,
      onPopInvokedWithResult: (did, _) {
        if (!did && !home) back();
      },
      child: Scaffold(
        key: const ValueKey('school'),
        drawer: home
            ? Drawer(
                child: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      profile(),
                      for (final (i, k) in cards.indexed)
                        Builder(
                          builder: (context) => enter(
                            ListTile(
                              leading: Icon(icons[k]),
                              title: Text(label(k)),
                              onTap: () {
                                Navigator.pop(context);
                                go(k);
                              },
                            ),
                            i,
                          ),
                        ),
                      const Divider(),
                      Builder(
                        builder: (context) => ListTile(
                          leading: const Icon(Icons.settings),
                          title: Text(label('settings')),
                          onTap: () {
                            Navigator.pop(context);
                            settings();
                          },
                        ),
                      ),
                      logout(ctx),
                    ],
                  ),
                ),
              )
            : null,
        appBar: AppBar(
          leading: home ? null : BackButton(onPressed: back),
          title: FittedBox(child: Text(home ? school : label(page))),
          actions: [
            IconButton(
              tooltip: label('retry'),
              onPressed: busy
                  ? null
                  : () => run(() async {
                      await sync();
                      if (page == 'thread') await loadChat();
                      if (['attendance', 'history'].contains(page)) {
                        await history();
                      }
                    }),
              icon: const Icon(Icons.refresh_rounded, color: gold),
            ),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              SizedBox(
                height: 3,
                child: busy
                    ? const LinearProgressIndicator(
                        color: gold,
                        backgroundColor: blue,
                      )
                    : null,
              ),
              Expanded(
                child: IgnorePointer(
                  ignoring: busy,
                  child: AnimatedSwitcher(
                    duration: reduced ? 60.ms : 350.ms,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: reduced
                          ? child
                          : SlideTransition(
                              position:
                                  Tween(
                                    begin: const Offset(0, .13),
                                    end: Offset.zero,
                                  ).animate(
                                    CurvedAnimation(
                                      parent: a,
                                      curve: Curves.easeOutBack,
                                    ),
                                  ),
                              child: child,
                            ),
                    ),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                enter(
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: page == 'settings' ? gold : blue,
                      foregroundColor: page == 'settings' ? navy : Colors.white,
                      minimumSize: const Size(132, 44),
                    ),
                    onPressed: busy ? null : settings,
                    icon: const Icon(Icons.settings_rounded, size: 19),
                    label: Text(label('settings')),
                  ),
                  0,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget profile() => Container(
    padding: const EdgeInsets.all(18),
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      color: blue,
      borderRadius: BorderRadius.circular(26),
    ),
    child: Row(
      children: [
        const CircleAvatar(
          radius: 29,
          backgroundColor: gold,
          child: Icon(Icons.person_rounded, color: blue, size: 38),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label(role),
                style: const TextStyle(
                  color: gold,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                me['name'],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (student)
                Text(
                  section(me['section_id']),
                  style: const TextStyle(color: Colors.white),
                ),
            ],
          ),
        ),
        Image.asset('assets/logo.png', width: 62),
      ],
    ),
  );
  List<Widget> dashboard(BuildContext ctx) => [
    profile(),
    if (student) enter(tomorrow(ctx), 0),
    LayoutBuilder(
      builder: (context, c) {
        final side = (c.maxWidth - 14) / 2;
        final height = max(
          side,
          MediaQuery.textScalerOf(ctx).scale(16) * 4 + 95,
        );
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final (i, k) in cards.indexed)
              enter(
                SizedBox(
                  width: side,
                  height: height,
                  child: Press(
                    reduced: reduced,
                    onTap: () => go(k),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        badge(
                          count(k),
                          Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: [
                                const Color(0xffe0edff),
                                const Color(0xffd3f6f2),
                                const Color(0xffffedbc),
                                const Color(0xffffdedc),
                              ][i % 4],
                              borderRadius: BorderRadius.circular(23),
                            ),
                            child: Icon(
                              icons[k],
                              size: 46,
                              color: [
                                blue,
                                const Color(0xff08796e),
                                const Color(0xffa85804),
                                const Color(0xffbb4155),
                              ][i % 4],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(
                            label(k),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                i + 1,
              ),
            if (student)
              enter(
                Semantics(
                  enabled: false,
                  button: true,
                  child: Container(
                    height: height,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: ink,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.auto_awesome, color: gold, size: 44),
                        Text(
                          tr('AI Assistant', 'المساعد الذكي'),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 20,
                          ),
                        ),
                        Text(
                          tr('Coming soon', 'قريباً'),
                          style: const TextStyle(color: gold),
                        ),
                      ],
                    ),
                  ),
                ),
                5,
              ),
          ],
        );
      },
    ),
  ];
  Widget tomorrow(BuildContext ctx) {
    final schoolDay = state['calendar']['school'];
    final lessons = rows('lessons');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: gold,
                child: Icon(Icons.calendar_today, color: blue),
              ),
              title: Text(
                tr('Tomorrow’s Schedule', 'جدول الغد'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              subtitle: AnimatedSwitcher(
                duration: 250.ms,
                child: Text(
                  date(state['tomorrow']),
                  key: ValueKey(state['tomorrow']),
                ),
              ),
              trailing: Icon(expanded ? Icons.expand_less : Icons.expand_more),
              onTap: () => update(() => expanded = !expanded),
            ),
            AnimatedSize(
              duration: reduced ? Duration.zero : 400.ms,
              curve: Curves.easeOutCubic,
              child: !expanded
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        if (!schoolDay || lessons.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              !schoolDay
                                  ? "${label('holiday')} · ${state['calendar']['name'] ?? ''}"
                                  : tr(
                                      'No timetable published',
                                      'لم يُنشر جدول بعد',
                                    ),
                            ),
                          ),
                        if (schoolDay)
                          for (final l in lessons)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 6,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: l['slot'].isOdd
                                    ? Theme.of(ctx).scaffoldBackgroundColor
                                    : null,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 13,
                                    backgroundColor: blue,
                                    foregroundColor: Colors.white,
                                    child: Text("${l['slot']}"),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      l['subject_id'] == null
                                          ? tr('Not scheduled', 'غير مجدول')
                                          : name('subjects', l['subject_id']),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      [
                                        l['teacher'],
                                        [l['start_time'], l['end_time']]
                                            .whereType<String>()
                                            .map((s) => s.substring(0, 5))
                                            .join(' – '),
                                      ].whereType<String>().join(' '),
                                      textDirection: TextDirection.ltr,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ...downloads(rows('references')),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget logout(BuildContext ctx) => ListTile(
    leading: const Icon(Icons.logout),
    title: Text(label('logout')),
    onTap: () => run(() async {
      if (await confirm(ctx, 'logout')) {
        await api.call('logout');
        await clear();
      }
    }),
  );
  List<Widget> preferences(BuildContext ctx) => [
    profile(),
    Text(school),
    SelectableText("${label('school_id')}   \u2066${me['school_id']}\u2069"),
    if (teacher)
      for (final a in rows('assignments'))
        Text(
          "${section(a['section_id'])} · ${name('subjects', a['subject_id'])}",
        ),
    Text("${label('enrolled')} · ${date(me['enrolled'], time: true)}"),
    const Divider(),
    for (final entry in {
      'lang': ['ar', 'en'],
      'theme': ['system', 'light', 'dark'],
      'motion': ['system', 'full', 'reduced'],
    }.entries) ...[
      Text(label(entry.key)),
      Wrap(
        spacing: 8,
        children: [
          for (final v in entry.value)
            ChoiceChip(
              label: Text(
                v == 'ar'
                    ? 'العربية'
                    : v == 'en'
                    ? 'English'
                    : label(v),
              ),
              selected: (prefs[entry.key] ?? entry.value.first) == v,
              onSelected: (_) => savePref(entry.key, v),
            ),
        ],
      ),
    ],
    for (final k in [
      'sound',
      'haptic',
      'messages',
      if (student) 'homework',
      'announcements',
    ]) ...[
      if (k == 'messages')
        Text(
          tr('In-app alerts', 'التنبيهات داخل التطبيق'),
          style: Theme.of(ctx).textTheme.titleLarge,
        ),
      SwitchListTile(
        title: Text(k == 'messages' ? tr('Messages', 'الرسائل') : label(k)),
        value: prefs[k] ?? !['sound', 'haptic'].contains(k),
        onChanged: (v) => savePref(k, v),
      ),
      if (k == 'sound' && prefs[k] == true)
        Volume(
          value: (prefs['volume'] ?? .35).toDouble(),
          title: tr('Effect volume', 'مستوى المؤثرات'),
          save: (v) => savePref('volume', v),
        ),
    ],
    ExpansionTile(
      title: Text(tr('Help & about', 'المساعدة وحول التطبيق')),
      children: [
        Text(
          tr(
            'Pull down to refresh. For login or device transfers contact school administration. Keep your QR private.',
            'اسحب للأسفل للتحديث. للدخول أو نقل الجهاز راجع إدارة المدرسة. حافظ على سرية رمزك.',
          ),
        ),
        const Text('Al-Baghdadia · 1.0.0'),
      ],
    ),
    logout(ctx),
  ];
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

class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final bool reduced;
  const Press({
    super.key,
    required this.child,
    required this.onTap,
    required this.reduced,
  });
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;
  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: down ? 0.93 : 1,
    duration: widget.reduced
        ? Duration.zero
        : down
        ? 90.ms
        : 430.ms,
    curve: down ? Curves.easeOut : Curves.easeOutBack,
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onHighlightChanged: (v) => setState(() => down = v),
        onTap: widget.onTap,
        child: widget.child,
      ),
    ),
  );
}
