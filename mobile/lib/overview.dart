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
    final primary = PrimaryButton.icon(
      onPressed: () =>
          go('account', back: 'accounts', data: {'role': 'student'}),
      icon: const Icon(PhosphorIconsBold.userPlus, size: 20),
      label: Text(createUser),
    );
    return TactileSurface(
      color: ctx.dark ? Night.banner : blue,
      child: LayoutBuilder(
        builder: (context, c) {
          final art = min(admin ? 210.0 : 148.0, c.maxWidth * .39);
          return Stack(
            children: [
              if (!ctx.bigText && c.maxWidth >= 335)
                PositionedDirectional(
                  end: 0,
                  bottom: 0,
                  width: art,
                  height: art * 190 / 480,
                  child: Transform.flip(
                    flipX: ar,
                    child: RepaintBoundary(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: reduced || MediaQuery.disableAnimationsOf(ctx)
                            ? Duration.zero
                            : const Duration(milliseconds: 1180),
                        curve: Curves.easeOutCubic,
                        builder: (_, flight, _) => CustomPaint(
                          painter: Campus(night: ctx.dark, flight: flight),
                        ),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(20, 20, 18, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          PhosphorIconsBold.calendarBlank,
                          size: 19,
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
                        fontSize: 23,
                        height: 1.36,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (admin)
                      primary
                    else
                      Text(
                        label(role),
                        style: Ui.strong.copyWith(color: Colors.white),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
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
    final card = onTap == null
        ? FramedPanel(child, padding: 16)
        : Press(
            onTap: onTap,
            reduced: reduced,
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          );
    return Reveal(
      card,
      index: tone,
      reduced: reduced,
      key: ValueKey('metric-$tone'),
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
            : (width >= 335 && !ctx.bigText ? 3 : 1);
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
                      ? PhosphorIconsBold.bookOpen
                      : PhosphorIconsBold.users,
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
                PhosphorIconsBold.checkSquare,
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
                PhosphorIconsBold.users,
                0,
                compact: compact,
                onTap: () => workspaceKey.currentState?.openEndDrawer(),
              ),
              metric(
                ctx,
                label('homework'),
                "${posts('assign').length}",
                PhosphorIconsBold.bookOpen,
                1,
                compact: compact,
                onTap: () => go('assign'),
              ),
            ],
            metric(
              ctx,
              tr('Unread messages', 'الرسائل غير المقروءة'),
              state.containsKey('counts') ? '$unread' : '—',
              PhosphorIconsBold.chats,
              3,
              compact: compact,
              onTap: () => go(messageKey),
            ),
          ],
          columns: cols,
          minWidth: ctx.bigText ? 220 : 100,
          equal: true,
          gap: 14,
        );
      },
    );
  }

  String tileTitle(String k) => switch (k) {
    'assign' => label('homework'),
    'manage' => label('grades'),
    'students' || 'messages' || 'send' => tr('Messages', 'الرسائل'),
    'attendance' => tr('Attendance', 'الحضور'),
    'office' => tr('Admin notices', 'إعلانات الإدارة'),
    'accounts' => tr('Accounts', 'الحسابات'),
    'staff' => tr('Teacher notices', 'إعلانات المدرسين'),
    'broadcast' => tr('School notices', 'إعلانات المدرسة'),
    'schedule' => label('monthly'),
    _ => label(k),
  };
  String? tileDetail(String k) {
    if (!student) return null;
    if (k == 'grades' && rows('grades').isNotEmpty) {
      final g = rows('grades').first;
      return "${g['name']} · \u2066${g['score']} / ${g['maximum']}\u2069";
    }
    if (k == 'homework' && upcoming > 0) {
      return tr('$upcoming upcoming', '$upcoming قادمة');
    }
    return null;
  }

  Widget quick(BuildContext ctx, String k, int i, double side) {
    final detail = tileDetail(k);
    final size = ctx.dark
        ? (side * .34).clamp(48.0, 60.0)
        : (side * .30).clamp(44.0, 52.0);
    return Reveal(
      Semantics(
        button: true,
        child: Press(
          key: ValueKey('square-$k'),
          tile: i,
          reduced: reduced,
          onTap: () => go(k),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: side),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  badge(
                    count(k),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      child: SchoolIcon(k, size),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tileTitle(k),
                    textAlign: TextAlign.center,
                    style: Ui.strong.copyWith(
                      fontSize: side >= 180 ? 17 : 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (student &&
                      detail == null &&
                      (k == 'messages' && rows('grades').isNotEmpty ||
                          k == 'announcements' && upcoming > 0))
                    SizedBox(
                      height: 3 + MediaQuery.textScalerOf(ctx).scale(13) * 1.55,
                    ),
                  if (detail != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      style: ctx.meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      key: ValueKey('reveal-$k'),
      index: i + 1,
      reduced: reduced,
    );
  }

  Widget actions(BuildContext ctx) => LayoutBuilder(
    builder: (c, b) {
      const gap = 16.0;
      final two = b.maxWidth >= 280 && (!ctx.bigText || b.maxWidth >= 370);
      final side = two ? (b.maxWidth - gap) / 2 : min(224.0, b.maxWidth);
      final buttons = cards.where((k) => k != 'catalog').toList();
      return Center(
        child: SizedBox(
          width: two ? b.maxWidth : side,
          child: flow(
            [for (final (i, k) in buttons.indexed) quick(ctx, k, i, side)],
            columns: two ? 2 : 1,
            minWidth: 100,
            gap: gap,
            equal: true,
          ),
        ),
      );
    },
  );
  Widget newsRow(BuildContext ctx, dynamic p, {bool hw = false}) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Glyph(
      hw ? PhosphorIconsBold.notePencil : PhosphorIconsBold.bell,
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
    trailing: const Icon(PhosphorIconsBold.caretRight),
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
    if (!guest && !p['read'] && p['author'] != me['id']) {
      run(() async {
        await api.call('read', {'id': p['id']});
        p['read'] = true;
      });
    }
  }

  Widget recent(BuildContext ctx, {bool hw = false, bool inDrawer = false}) {
    final key = hw
        ? 'assign'
        : admin
        ? 'news'
        : 'office';
    final items = posts(key).take(3);
    final content = stackOf([
      heading(
        hw
            ? tr('Recent homework', 'آخر الواجبات')
            : tr('Recent announcements', 'آخر الإعلانات'),
        trailing: Magnetic(
          child: TextButton(
            onPressed: () => go(key),
            child: Text(tr('View all', 'عرض الكل')),
          ),
        ),
      ),
      if (items.isEmpty)
        blank(
          hw
              ? tr('No homework published yet', 'لم تُنشر واجبات بعد')
              : tr('No announcements yet', 'لا توجد إعلانات بعد'),
          hw ? PhosphorIconsBold.bookOpen : PhosphorIconsBold.bell,
        ),
      for (final p in items) ...[const Divider(), newsRow(ctx, p, hw: hw)],
      if (admin)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Magnetic(
            child: OutlinedButton.icon(
              onPressed: () =>
                  go('post', back: 'news', data: {'audience': 'all'}),
              icon: const Icon(PhosphorIconsBold.plus),
              label: Text(newPost),
            ),
          ),
        ),
    ], gap: 6);
    return inDrawer ? Panel(content) : FramedPanel(content);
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
            Magnetic(
              child: IconButton(
                tooltip: tr('Previous month', 'الشهر السابق'),
                onPressed: () => update(() => monthOffset--),
                icon: const Icon(PhosphorIconsBold.caretLeft),
              ),
            ),
            Magnetic(
              child: IconButton(
                tooltip: tr('Next month', 'الشهر التالي'),
                onPressed: () => update(() => monthOffset++),
                icon: const Icon(PhosphorIconsBold.caretRight),
              ),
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
        Magnetic(
          child: OutlinedButton.icon(
            icon: Icon(
              has
                  ? PhosphorIconsBold.calendarBlank
                  : PhosphorIconsBold.fileArrowUp,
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
        ),
      ], gap: 12),
    );
  }

  String eventTitle(String op) => switch (op) {
    'account' => tr('Account saved', 'حفظ حساب'),
    'activate' => tr('Account activated', 'تفعيل حساب'),
    'disable' => tr('Account disabled', 'تعطيل حساب'),
    'delete' => tr('Account deleted', 'حذف حساب'),
    'reset' => tr('All devices signed out', 'تسجيل الخروج من جميع الأجهزة'),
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
        blank(
          tr('No recent changes', 'لا توجد تغييرات حديثة'),
          PhosphorIconsBold.clock,
        ),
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
  List<Widget> sideUpdates(BuildContext ctx) => [
    if (admin) ...[
      scheduleStatus(ctx),
      Reveal(activity(ctx), reduced: reduced, index: 1),
    ],
    if (teacher) ...[
      Panel(
        stackOf([
          heading(label('assignments')),
          if (rows('assignments').isEmpty) blank(label('empty')),
          for (final a in rows('assignments'))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Glyph(PhosphorIconsBold.bookOpen, 1),
              title: Text(name('subjects', a['subject_id'])),
              subtitle: Text(section(a['section_id'])),
            ),
        ]),
      ),
      Reveal(recent(ctx, inDrawer: true), reduced: reduced, index: 1),
    ],
  ];

  Widget assistantTile(BuildContext ctx, double width) => Semantics(
    enabled: false,
    button: true,
    child: FramedPanel(
      ConstrainedBox(
        constraints: BoxConstraints(minHeight: (width - 16) / 2 - 42),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(PhosphorIconsBold.robot, size: 40, color: ctx.tone(0)),
            const SizedBox(height: 10),
            Text(
              tr('AI Assistant', 'المساعد الذكي'),
              style: Ui.title,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Tag(tr('Coming soon', 'قريباً'), 0),
          ],
        ),
      ),
    ),
  );

  List<Widget> dashboard(BuildContext ctx) => [
    LayoutBuilder(
      builder: (c, b) {
        final wide = b.maxWidth >= 700 && !ctx.bigText;
        final width = wide
            ? min(406.0, b.maxWidth * .43)
            : min(420.0, b.maxWidth);
        final grid = SizedBox(
          width: width,
          child: stackOf([
            actions(ctx),
            if (student)
              Reveal(assistantTile(ctx, width), reduced: reduced, index: 2),
          ]),
        );
        final lead = student
            ? Reveal(
                tomorrow(
                  ctx,
                  rowPadding: wide
                      ? max(6.0, 6 + (width * 1.5 + 8 - 442) / 14)
                      : 6,
                ),
                reduced: reduced,
              )
            : Reveal(welcome(ctx), reduced: reduced);
        final summaries = [
          if (!student) ...[
            metrics(ctx),
            Reveal(
              recent(ctx, hw: teacher),
              key: const ValueKey('recent'),
              index: 1,
              reduced: reduced,
            ),
          ],
        ];
        if (!wide) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: stackOf([
                lead,
                Center(child: grid),
                ...summaries,
              ], gap: 20),
            ),
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: stackOf([lead, ...summaries], gap: 18)),
            const SizedBox(width: 28),
            grid,
          ],
        );
      },
    ),
  ];

  Widget lesson(BuildContext ctx, dynamic l, double rowPadding) {
    final time = [
      l['start_time'],
      l['end_time'],
    ].whereType<String>().map((s) => s.substring(0, 5)).join(' – ');
    return Padding(
      padding: EdgeInsets.symmetric(vertical: rowPadding),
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

  Widget guestSchedulePicker(List weeks, int sectionId, int day) {
    String group(int id) {
      final s = find('sections', id);
      return "${name('classes', s['class_id'])} · ${s['name']}";
    }

    final days = DateFormat.EEEE(ar ? 'ar' : 'en').dateSymbols.WEEKDAYS;
    void changeDay(int index) => update(() => guestScheduleDay = index % 5);
    return stackOf([
      const SizedBox(height: 2),
      DropdownButtonFormField<int>(
        key: const ValueKey('guest-schedule-section'),
        decoration: InputDecoration(
          labelText: tr('Grade and section', 'الصف والشعبة'),
        ),
        initialValue: sectionId,
        isExpanded: true,
        isDense: false,
        itemHeight: null,
        menuMaxHeight: 430,
        items: [
          for (final week in weeks)
            DropdownMenuItem<int>(
              value: week['section_id'],
              child: Text(group(week['section_id'])),
            ),
        ],
        onChanged: (id) => update(() => guestScheduleSection = id),
      ),
      Row(
        children: [
          IconButton(
            key: const ValueKey('guest-previous-day'),
            tooltip: tr('Previous school day', 'اليوم الدراسي السابق'),
            onPressed: () => changeDay(day > 4 ? 4 : day - 1),
            icon: const Icon(PhosphorIconsBold.caretLeft),
          ),
          Expanded(
            child: DropdownButtonFormField<int>(
              key: ValueKey('guest-schedule-day-$day'),
              initialValue: day,
              decoration: InputDecoration(labelText: tr('Weekday', 'اليوم')),
              isExpanded: true,
              itemHeight: null,
              items: [
                if (day > 4)
                  DropdownMenuItem(value: day, child: Text(days[day])),
                for (var i = 0; i < 5; i++)
                  DropdownMenuItem(value: i, child: Text(days[i])),
              ],
              onChanged: (i) {
                if (i != null) changeDay(i);
              },
            ),
          ),
          IconButton(
            key: const ValueKey('guest-next-day'),
            tooltip: tr('Next school day', 'اليوم الدراسي التالي'),
            onPressed: () => changeDay(day > 4 ? 0 : day + 1),
            icon: const Icon(PhosphorIconsBold.caretRight),
          ),
        ],
      ),
      if (guestScheduleDay != null)
        TextButton.icon(
          key: const ValueKey('guest-auto-day'),
          onPressed: () => update(() => guestScheduleDay = null),
          icon: const Icon(PhosphorIconsBold.calendarBlank),
          label: Text(tr('Back to tomorrow', 'العودة إلى جدول الغد')),
        ),
    ], gap: 12);
  }

  Widget tomorrow(BuildContext ctx, {double rowPadding = 6}) {
    final calendar = state['calendar'];
    final weeks = guest && student ? rows('guestWeeks') : const [];
    final preview = weeks.isNotEmpty;
    final sectionId = guestScheduleSection ?? me['section_id'];
    final week =
        weeks.where((w) => w['section_id'] == sectionId).firstOrNull ??
        weeks.firstOrNull;
    final tomorrowIndex = DateTime.parse(state['tomorrow']).weekday % 7;
    final manual = preview && guestScheduleDay != null;
    final day = guestScheduleDay ?? tomorrowIndex;
    final List? subjects = !preview
        ? null
        : manual
        ? week['days'][day]
        : week['tomorrow'];
    final lessons = preview
        ? [
            if (subjects != null)
              for (var i = 0; i < subjects.length; i++)
                {'slot': i + 1, 'subject_id': subjects[i]},
          ]
        : rows('lessons');
    Widget column(Iterable list) => stackOf([
      for (final (i, l) in list.indexed) ...[
        if (i != 0) const Divider(),
        lesson(ctx, l, rowPadding),
      ],
    ], gap: 0);
    return FramedPanel(
      stackOf([
        Magnetic(
          child: Material(
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(17),
            child: Ink(
              decoration: BoxDecoration(color: ctx.dark ? Night.raised : blue),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                leading: const Icon(
                  PhosphorIconsBold.calendarBlank,
                  color: gold,
                  size: 32,
                ),
                title: Text(
                  manual
                      ? tr('Weekly schedule', 'الجدول الأسبوعي')
                      : tr('Tomorrow’s Schedule', 'جدول الغد'),
                  style: Ui.title.copyWith(color: Colors.white),
                ),
                subtitle: AnimatedSwitcher(
                  duration: Ui.shift,
                  child: Align(
                    key: ValueKey((manual, state['tomorrow'])),
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      manual
                          ? name(
                              'years',
                              find('sections', week['section_id'])['year_id'],
                            )
                          : DateFormat.yMMMEd(
                              ar ? 'ar' : 'en',
                            ).format(DateTime.parse(state['tomorrow'])),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                trailing: Icon(
                  expanded
                      ? PhosphorIconsBold.caretUp
                      : PhosphorIconsBold.caretDown,
                  color: Colors.white,
                ),
                onTap: () => update(() => expanded = !expanded),
              ),
            ),
          ),
        ),
        if (scheduleStale)
          TextButton.icon(
            onPressed: busy ? null : () => run(sync),
            icon: const Icon(PhosphorIconsBold.arrowClockwise),
            label: Text(
              tr(
                'Schedule may be out of date. Retry',
                'قد يكون الجدول غير محدّث. إعادة المحاولة',
              ),
            ),
          ),
        AnimatedSize(
          duration: reduced ? Duration.zero : Ui.page,
          curve: Curves.easeOutCubic,
          child: !expanded
              ? const SizedBox.shrink()
              : stackOf([
                  if (preview)
                    guestSchedulePicker(weeks, week['section_id'], day),
                  if (!manual && !calendar['school'])
                    blank(
                      "${label('holiday')} ${calendar['name'] ?? ''}",
                      PhosphorIconsBold.sun,
                    )
                  else if (lessons.isEmpty)
                    blank(
                      tr('No timetable published', 'لم يُنشر جدول بعد'),
                      PhosphorIconsBold.calendarBlank,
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
                  if (!preview) ...downloads(rows('references')),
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
          PhosphorIconsBold.bell,
        ),
      ),
    if (count(messageKey) > 0)
      Card(
        child: ListTile(
          leading: const Glyph(PhosphorIconsBold.chats, 0),
          title: Text(
            tr(
              unread == 1 ? '1 unread message' : '$unread unread messages',
              'رسائل غير مقروءة · $unread',
            ),
          ),
          onTap: () => go(messageKey),
        ),
      ),
    for (final p in alerts)
      Panel(newsRow(ctx, p, hw: p['audience'] == 'homework'), padding: 12),
  ];
}
