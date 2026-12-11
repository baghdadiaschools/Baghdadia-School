part of 'main.dart';

extension Overview on SchoolState {
  String get month {
    final now = DateTime.parse(state['today']);
    return DateTime(
      now.year,
      now.month + monthOffset,
    ).toIso8601String().substring(0, 7);
  }

  String monthTitle(String key) =>
      DateFormat.yMMMM(ar ? 'ar' : 'en').format(DateTime.parse('$key-01'));
  String get todayLabel => DateFormat.yMMMMEEEEd(
    ar ? 'ar' : 'en',
  ).format(DateTime.parse(state['today']));
  List get alerts => rows('posts')
      .where(
        (p) =>
            p['author'] != me['id'] &&
            !p['read'] &&
            prefs[p['audience'] == 'homework' ? 'homework' : 'announcements'] !=
                false,
      )
      .toList();
  int get alertsCount => alerts.length + count(messageKey);
  int get upcoming => posts('homework')
      .where(
        (p) => p['done'] != true && p['due'].compareTo(state['today']) >= 0,
      )
      .length;
  Widget welcome(BuildContext ctx) {
    final compact = MediaQuery.sizeOf(ctx).width < 620;
    final primary = FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: gold,
        foregroundColor: navy,
      ),
      onPressed: () => admin
          ? go('account', back: 'accounts', data: {'role': 'student'})
          : go('post', back: 'assign', data: {'audience': 'homework'}),
      icon: Icon(
        admin ? Icons.person_add_alt_1_outlined : Icons.add_rounded,
        size: 20,
      ),
      label: Text(admin ? createUser : label('assign')),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: ColoredBox(
        color: blue,
        child: LayoutBuilder(
          builder: (context, c) {
            final art = compact
                ? min(176.0, c.maxWidth * .45)
                : min(490.0, c.maxWidth * .48);
            return Stack(
              children: [
                if (!compact || !ctx.bigText)
                  PositionedDirectional(
                    end: 0,
                    bottom: 0,
                    width: art,
                    height: art * 190 / 480,
                    child: Transform.flip(
                      flipX: ar,
                      child: const RepaintBoundary(
                        child: CustomPaint(painter: Campus()),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    compact ? 18 : 30,
                    compact ? 20 : 24,
                    compact ? 18 : art + 8,
                    compact ? 24 : 26,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: gold,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              todayLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                height: 1.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "${tr('Welcome', 'أهلاً بك')}${ar ? '،' : ','} ${me['name']}",
                        style: TextStyle(
                          fontSize: compact ? 23 : 29,
                          height: 1.45,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 18),
                      primary,
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget metric(
    BuildContext ctx,
    String name,
    String value,
    IconData icon,
    int tone, {
    required bool compact,
    String? detail,
    VoidCallback? onTap,
  }) {
    final number = Text(
      value,
      style: Ui.heading.copyWith(fontSize: compact ? 23 : 26, height: 1.22),
      textDirection: TextDirection.ltr,
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: ctx.meta.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 3),
        if (!compact) number,
        if (detail != null)
          Text(detail, style: ctx.meta.copyWith(fontSize: 12)),
      ],
    );
    final child = compact
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [Glyph(icon, tone, size: 34), number],
              ),
              const SizedBox(height: 10),
              text,
            ],
          )
        : Row(
            children: [
              Glyph(icon, tone, size: 46),
              const SizedBox(width: 14),
              Expanded(child: text),
            ],
          );
    return onTap == null
        ? Panel(child, padding: 16)
        : Press(
            onTap: onTap,
            reduced: reduced,
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          );
  }

  Widget metrics(BuildContext ctx) {
    final users = rows('accounts');
    int active(String role) =>
        users.where((a) => a['role'] == role && a['active']).length;
    final Data? coverage = state['coverage'];
    return LayoutBuilder(
      builder: (ctx, bounds) {
        final width = bounds.maxWidth;
        final int cols = admin
            ? (width >= 702 && !ctx.bigText ? 4 : 2)
            : (width >= 525 && !ctx.bigText ? 3 : 2);
        final compact = ctx.bigText || (width - 14 * (cols - 1)) / cols < 216;
        return flow(
          [
            if (admin) ...[
              for (final k in ['student', 'teacher'])
                metric(
                  ctx,
                  k == 'student'
                      ? tr('Active students', 'الطلاب النشطون')
                      : tr('Active teachers', 'المدرسون النشطون'),
                  state.containsKey('accounts') ? "${active(k)}" : '—',
                  k == 'student'
                      ? Icons.school_outlined
                      : Icons.groups_2_outlined,
                  k == 'student' ? 0 : 1,
                  compact: compact,
                  onTap: () =>
                      go('accounts', data: {'role': k, 'status': 'active'}),
                ),
              metric(
                ctx,
                tr('Recorded today', 'الحضور المسجّل اليوم'),
                coverage == null || active('student') == 0
                    ? '—'
                    : "${coverage['recorded']} / ${active('student')}",
                Icons.fact_check_outlined,
                2,
                detail: coverage == null
                    ? null
                    : active('student') == 0
                    ? tr('No active students', 'لا يوجد طلاب نشطون')
                    : tr(
                        "${coverage['missing']} unrecorded · ${coverage['absent']} absent",
                        "غير مسجّل ${coverage['missing']} · غائب ${coverage['absent']}",
                      ),
                compact: compact,
                onTap: () => go('history'),
              ),
            ] else ...[
              metric(
                ctx,
                tr('Assigned sections', 'الشعب المكلّف بها'),
                "${rows('assignments').map((a) => a['section_id']).toSet().length}",
                Icons.school_outlined,
                0,
                compact: compact,
                onTap: settings,
              ),
              metric(
                ctx,
                label('homework'),
                "${posts('assign').length}",
                Icons.book_outlined,
                1,
                compact: compact,
                onTap: () => go('assign'),
              ),
            ],
            metric(
              ctx,
              tr('Unread messages', 'الرسائل غير المقروءة'),
              state.containsKey('counts') ? '$unread' : '—',
              Icons.mark_chat_unread_outlined,
              3,
              compact: compact,
              onTap: () => go(messageKey),
            ),
          ],
          columns: cols,
          minWidth: ctx.bigText ? 220 : 135,
          equal: true,
          gap: 14,
        );
      },
    );
  }

  String hint(String k) => switch (k) {
    'accounts' => tr('Edit profiles and access', 'تعديل البيانات والصلاحيات'),
    'staff' => tr('Share a staff-only notice', 'إشعار خاص بالهيئة التدريسية'),
    'broadcast' => tr('Reach the whole school', 'النشر لجميع أفراد المدرسة'),
    'schedule' => tr(
      'Import CSV or edit lessons',
      'استيراد CSV أو تعديل الحصص',
    ),
    'send' => tr('Start a private conversation', 'بدء محادثة خاصة'),
    'history' => tr('Review and export records', 'مراجعة السجلات وتصديرها'),
    'assign' => tr(
      'Set instructions and a due date',
      'تحديد التعليمات وموعد التسليم',
    ),
    'manage' => tr('Add or correct a score', 'إدخال الدرجات وتصحيحها'),
    'attendance' => tr('Mark attendance by section', 'تسجيل حضور الشعبة'),
    'grades' =>
      rows('grades').isEmpty
          ? tr('No assessments yet', 'لا توجد تقييمات بعد')
          : "${rows('grades').first['name']} · \u2066${rows('grades').first['score']} / ${rows('grades').first['maximum']}\u2069",
    'students' || 'messages' => tr('$unread unread', 'غير مقروءة · $unread'),
    'announcements' || 'office' => tr(
      "${posts(k).where((p) => !p['read']).length} unread",
      "غير مقروءة · ${posts(k).where((p) => !p['read']).length}",
    ),
    'homework' => tr('$upcoming upcoming', 'واجبات قادمة · $upcoming'),
    _ => '',
  };
  Widget quick(BuildContext ctx, String key, int index) {
    final icon = badge(
      count(key),
      Glyph(icons[key]!, [0, 3, 2, 1, 4, 5][index], size: 42),
    );
    final cue = Icon(
      Icons.arrow_forward_ios_rounded,
      size: 14,
      color: ctx.colors.onSurfaceVariant,
    );
    final text = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label(key), style: Ui.strong),
        const SizedBox(height: 4),
        Text(hint(key), style: ctx.meta),
      ],
    );
    final vertical = MediaQuery.sizeOf(ctx).width < 660 || ctx.bigText;
    return enter(
      Press(
        reduced: reduced,
        onTap: () => go(key),
        child: Padding(
          padding: EdgeInsets.all(vertical ? 14 : 18),
          child: vertical
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [icon, cue],
                    ),
                    const SizedBox(height: 14),
                    text,
                  ],
                )
              : Row(
                  children: [
                    icon,
                    const SizedBox(width: 14),
                    Expanded(child: text),
                    const SizedBox(width: 6),
                    cue,
                  ],
                ),
        ),
      ),
      index + 1,
    );
  }

  Widget actions(BuildContext ctx) => stackOf([
    heading(tr('Quick actions', 'إجراءات سريعة')),
    flow(
      [
        for (final (i, k) in cards.where((k) => k != 'catalog').indexed)
          quick(ctx, k, i),
      ],
      columns: 2,
      minWidth: ctx.bigText ? 232 : 134,
      gap: 14,
      equal: true,
    ),
  ], gap: 14);
  Widget newsRow(BuildContext ctx, dynamic p, {bool hw = false}) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Glyph(
      hw ? Icons.edit_note_outlined : Icons.campaign_outlined,
      hw
          ? 1
          : p['audience'] == 'all'
          ? 0
          : 3,
      size: 38,
    ),
    title: Text(p['title'], maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: Text(
      hw
          ? "${name('subjects', p['subject_id'])} · ${label('due')} ${date(p['due'])}"
          : "${label(p['audience'])} · ${p['writer']} · ${date(p['created'])}",
    ),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () => openItem(p),
  );
  void openItem(dynamic p) {
    final hw = p['audience'] == 'homework';
    go(
      hw
          ? student
                ? 'homework'
                : 'assign'
          : admin
          ? 'news'
          : student
          ? 'announcements'
          : p['writer_role'] == 'admin'
          ? 'office'
          : 'broadcast',
      id: p['id'],
    );
    if (!p['read'] && p['author'] != me['id']) {
      run(() async {
        await api.call('read', {'id': p['id']});
        p['read'] = true;
      });
    }
  }

  Widget recent(BuildContext ctx, {bool hw = false}) {
    final key = hw
        ? 'assign'
        : admin
        ? 'news'
        : 'office';
    final items = posts(key).take(3);
    return Panel(
      stackOf([
        heading(
          hw
              ? tr('Recent homework', 'آخر الواجبات')
              : tr('Recent announcements', 'آخر الإعلانات'),
          trailing: TextButton(
            onPressed: () => go(key),
            child: Text(tr('View all', 'عرض الكل')),
          ),
        ),
        if (items.isEmpty)
          blank(
            hw
                ? tr('No homework published yet', 'لم تُنشر واجبات بعد')
                : tr('No announcements yet', 'لا توجد إعلانات بعد'),
            hw ? Icons.book_outlined : Icons.campaign_outlined,
          ),
        for (final p in items) ...[const Divider(), newsRow(ctx, p, hw: hw)],
        if (admin)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: () =>
                  go('post', back: 'news', data: {'audience': 'all'}),
              icon: const Icon(Icons.add),
              label: Text(newPost),
            ),
          ),
      ], gap: 6),
    );
  }

  Widget scheduleStatus(BuildContext ctx) {
    final schedules = rows(
      'schedules',
    ).where((s) => s['month'].startsWith(month));
    final total = rows('sections').length;
    final has = schedules.isNotEmpty;
    return Panel(
      stackOf([
        heading(tr('Schedule status', 'حالة الجداول')),
        Row(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: reduced ? Duration.zero : Ui.shift,
                child: Align(
                  key: ValueKey(month),
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(monthTitle(month), style: Ui.strong),
                ),
              ),
            ),
            IconButton(
              tooltip: tr('Previous month', 'الشهر السابق'),
              onPressed: () => update(() => monthOffset--),
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: tr('Next month', 'الشهر التالي'),
              onPressed: () => update(() => monthOffset++),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            minHeight: 7,
            value: total == 0 ? 0 : schedules.length / total,
            backgroundColor: ctx.colors.surfaceContainerHighest,
            color: ctx.tone(1),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Tag(
              has ? tr('Published', 'منشور') : tr('Unpublished', 'غير منشور'),
              has ? 1 : 2,
            ),
            Text(
              total == 0
                  ? tr('No sections yet', 'لا توجد شعب بعد')
                  : tr(
                      '${schedules.length} of $total sections',
                      '${schedules.length} من $total شعبة',
                    ),
              style: ctx.meta,
            ),
          ],
        ),
        OutlinedButton.icon(
          icon: Icon(
            has ? Icons.edit_calendar_outlined : Icons.file_upload_outlined,
            size: 20,
          ),
          label: Text(
            has
                ? tr('Manage schedules', 'إدارة الجداول')
                : tr('Upload schedule', 'رفع جدول'),
          ),
          onPressed: () => has
              ? go('schedule', data: {'month': month})
              : go(
                  'monthly',
                  back: 'schedule',
                  data: {'month': month, 'csv': '$header\n'},
                ),
        ),
      ], gap: 12),
    );
  }

  String eventTitle(String op) => switch (op) {
    'account' => tr('Account saved', 'حفظ حساب'),
    'activate' => tr('Account activated', 'تفعيل حساب'),
    'disable' => tr('Account disabled', 'تعطيل حساب'),
    'delete' => tr('Account deleted', 'حذف حساب'),
    'reset' => tr('Device reset', 'إلغاء ربط جهاز'),
    'reissue' => tr('Login code replaced', 'تجديد رمز دخول'),
    'attendance' => tr('Attendance updated', 'تحديث الحضور'),
    'grade' => tr('Grade saved', 'حفظ درجة'),
    'post' => tr('Publication saved', 'حفظ منشور'),
    'withdraw' => tr('Post withdrawn', 'سحب منشور'),
    'publish' => tr('Schedule published', 'نشر جدول'),
    _ => tr('School setup updated', 'تحديث إعدادات المدرسة'),
  };
  Widget activity(BuildContext ctx) => Panel(
    stackOf([
      heading(tr('Recent activity', 'النشاط الأخير')),
      if (rows('activity').isEmpty)
        blank(tr('No recent changes', 'لا توجد تغييرات حديثة'), Icons.history),
      for (final a in rows('activity'))
        Row(
          children: [
            Glyph(
              icons[switch (a['action']) {
                'grade' => 'manage',
                'attendance' => 'history',
                'publish' => 'schedule',
                'catalog' || 'remove' => 'catalog',
                'post' || 'withdraw' => 'broadcast',
                _ => 'accounts',
              }]!,
              0,
              size: 36,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(eventTitle(a['action']), style: Ui.strong),
                  Text(
                    "${a['name']} · ${date(a['created'], time: true)}",
                    style: ctx.meta,
                  ),
                ],
              ),
            ),
          ],
        ),
    ]),
  );
  Widget twoColumns(Widget main, Widget support, {double threshold = 950}) =>
      LayoutBuilder(
        builder: (ctx, c) => c.maxWidth >= threshold && !ctx.bigText
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 19, child: main),
                  const SizedBox(width: 24),
                  Expanded(flex: 10, child: support),
                ],
              )
            : stackOf([main, support], gap: 20),
      );
  List<Widget> dashboard(BuildContext ctx) {
    if (student) {
      return [
        tomorrow(ctx),
        const SizedBox(height: 24),
        actions(ctx),
        const SizedBox(height: 16),
        Semantics(
          enabled: false,
          button: true,
          child: Panel(
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              runSpacing: 12,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Glyph(Icons.auto_awesome_outlined, 3),
                    const SizedBox(width: 14),
                    Flexible(
                      child: Text(
                        tr('AI Assistant', 'المساعد الذكي'),
                        style: Ui.title,
                      ),
                    ),
                  ],
                ),
                Tag(tr('Coming soon', 'قريباً'), 3),
              ],
            ),
            color: ctx.tint(3),
          ),
        ),
      ];
    }
    return [
      enter(welcome(ctx), 0),
      const SizedBox(height: 20),
      enter(metrics(ctx), 1),
      const SizedBox(height: 24),
      twoColumns(
        stackOf([actions(ctx), recent(ctx, hw: teacher)], gap: 24),
        stackOf([
          if (admin) ...[
            scheduleStatus(ctx),
            activity(ctx),
          ] else ...[
            Panel(
              stackOf([
                heading(label('assignments')),
                if (rows('assignments').isEmpty) blank(label('empty')),
                for (final a in rows('assignments'))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Glyph(Icons.school_outlined, 1),
                    title: Text(name('subjects', a['subject_id'])),
                    subtitle: Text(section(a['section_id'])),
                  ),
              ]),
            ),
            recent(ctx),
          ],
        ], gap: 20),
      ),
    ];
  }

  Widget lesson(BuildContext ctx, dynamic l) {
    final time = [
      l['start_time'],
      l['end_time'],
    ].whereType<String>().map((s) => s.substring(0, 5)).join(' – ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ctx.tint(0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "${l['slot']}",
              style: Ui.strong.copyWith(color: ctx.tone(0)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              l['subject_id'] == null
                  ? tr('Not scheduled', 'غير مجدول')
                  : name('subjects', l['subject_id']),
              style: l['subject_id'] == null ? ctx.meta : Ui.strong,
            ),
          ),
          if (l['teacher'] != null)
            Expanded(
              flex: 5,
              child: Text(
                l['teacher'],
                style: ctx.meta,
                textAlign: TextAlign.center,
              ),
            ),
          if (time.isNotEmpty)
            Flexible(
              flex: 6,
              fit: FlexFit.loose,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  time,
                  textDirection: TextDirection.ltr,
                  style: ctx.meta,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget tomorrow(BuildContext ctx) {
    final calendar = state['calendar'], lessons = rows('lessons');
    Widget column(Iterable list) => stackOf([
      for (final (i, l) in list.indexed) ...[
        if (i != 0) const Divider(),
        lesson(ctx, l),
      ],
    ], gap: 0);
    return Panel(
      stackOf([
        Material(
          color: blue,
          borderRadius: BorderRadius.circular(15),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            leading: const Icon(
              Icons.calendar_month_outlined,
              color: gold,
              size: 32,
            ),
            title: Text(
              tr('Tomorrow’s Schedule', 'جدول الغد'),
              style: Ui.title.copyWith(color: Colors.white),
            ),
            subtitle: AnimatedSwitcher(
              duration: Ui.shift,
              child: Align(
                key: ValueKey(state['tomorrow']),
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  date(state['tomorrow']),
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
            trailing: Icon(
              expanded ? Icons.expand_less : Icons.expand_more,
              color: Colors.white,
            ),
            onTap: () => update(() => expanded = !expanded),
          ),
        ),
        AnimatedSize(
          duration: reduced ? Duration.zero : Ui.page,
          curve: Curves.easeOutCubic,
          child: !expanded
              ? const SizedBox.shrink()
              : stackOf([
                  if (!calendar['school'])
                    blank(
                      "${label('holiday')} ${calendar['name'] ?? ''}",
                      Icons.wb_sunny_outlined,
                    )
                  else if (lessons.isEmpty)
                    blank(
                      tr('No timetable published', 'لم يُنشر جدول بعد'),
                      Icons.calendar_today_outlined,
                    )
                  else
                    LayoutBuilder(
                      builder: (c, b) => b.maxWidth < 740 || ctx.bigText
                          ? column(lessons)
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: column(lessons.take(4))),
                                const SizedBox(width: 40),
                                Expanded(child: column(lessons.skip(4))),
                              ],
                            ),
                    ),
                  ...downloads(rows('references')),
                ]),
        ),
      ], gap: 10),
      padding: 12,
    );
  }

  List<Widget> notifications(BuildContext ctx) => [
    if (alertsCount == 0)
      Panel(
        blank(
          tr('No new notifications', 'لا توجد تنبيهات جديدة'),
          Icons.notifications_none,
        ),
      ),
    if (count(messageKey) > 0)
      Card(
        child: ListTile(
          leading: const Glyph(Icons.forum_outlined, 0),
          title: Text(
            tr('$unread unread messages', 'رسائل غير مقروءة · $unread'),
          ),
          onTap: () => go(messageKey),
        ),
      ),
    for (final p in alerts)
      Panel(newsRow(ctx, p, hw: p['audience'] == 'homework'), padding: 12),
  ];
}
