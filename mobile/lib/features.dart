part of 'main.dart';

extension Features on SchoolState {
  List<Widget> body(BuildContext ctx) => switch (page) {
    'home' => dashboard(ctx),
    'alerts' => notifications(ctx),
    'accounts' => accounts(ctx),
    'account' => accountForm(ctx),
    'catalog' => catalog(ctx),
    'schedule' => schedules(),
    'monthly' => monthly(ctx),
    'grades' || 'manage' => grades(),
    'grade' => gradeForm(ctx),
    'messages' || 'students' || 'send' => contacts(),
    'attendance' || 'history' => attendance(ctx),
    'post' => postForm(ctx),
    _ => feed(ctx),
  };
  List posts(String k) => rows('posts')
      .where(
        (p) => switch (k) {
          'homework' || 'assign' => p['audience'] == 'homework',
          'office' => p['writer_role'] == 'admin',
          'news' => p['audience'] != 'homework',
          'staff' => p['audience'] == 'teachers',
          _ => p['audience'] == 'all',
        },
      )
      .toList();
  List<Widget> feed(BuildContext ctx) {
    final hw = page == 'assign' || page == 'homework';
    final items = posts(page)
        .where(
          (p) => containsQuery([
            p['title'],
            p['writer'],
            p['body'],
            name('subjects', p['subject_id']),
          ]),
        )
        .toList();
    if (selected != null) {
      final i = items.indexWhere((p) => p['id'] == selected);
      if (i > 0) {
        items.insert(0, items.removeAt(i));
      }
    }
    return [
      flow([
        search(),
        if (!student && page != 'office')
          action(
            hw ? label('assign') : newPost,
            () => go(
              'post',
              back: page,
              data: {
                'audience': hw
                    ? 'homework'
                    : page == 'staff'
                    ? 'teachers'
                    : 'all',
              },
            ),
          ),
      ], minWidth: 260),
      const SizedBox(height: 10),
      ...listing(
        items.map((p) {
          final mine = p['author'] == me['id'];
          return Card(
            child: ExpansionTile(
              key: ValueKey(p['id']),
              initiallyExpanded: selected == p['id'],
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              childrenPadding: const EdgeInsets.all(16),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              leading: Glyph(
                hw ? PhosphorIconsBold.bookOpen : PhosphorIconsBold.megaphone,
                hw
                    ? 1
                    : p['audience'] == 'teachers'
                    ? 3
                    : 0,
              ),
              title: Text(
                p['title'],
                style: TextStyle(
                  fontWeight: p['read'] || mine
                      ? FontWeight.normal
                      : FontWeight.bold,
                ),
              ),
              subtitle: Text(
                [
                  if (hw)
                    name('subjects', p['subject_id'])
                  else
                    label(p['audience']),
                  if (hw) '${label('due')} ${date(p['due'])}',
                  if (hw && p['done'] == true) tr('Completed', 'مكتمل'),
                  p['writer'],
                  date(p['created'], time: true),
                  if (!mine && !p['read']) tr('Unread', 'غير مقروء'),
                ].join(' · '),
              ),
              onExpansionChanged: (open) {
                if (!guest && open && !mine && !p['read']) {
                  run(() async {
                    await api.call('read', {'id': p['id']});
                    p['read'] = true;
                  });
                }
              },
              children: [
                const Divider(),
                const SizedBox(height: 16),
                SelectableText(
                  p['body'],
                  style: Theme.of(ctx).textTheme.bodyLarge,
                ),
                const SizedBox(height: 12),
                if (hw) Text("${label('due')} · ${date(p['due'])}"),
                ...downloads(p['files']),
                if (hw && student)
                  CheckboxListTile(
                    value: p['done'] == true,
                    title: Text(tr('Completed', 'مكتمل')),
                    subtitle: Text(
                      tr(
                        'Personal tracking only. No work is submitted.',
                        'للمتابعة الشخصية فقط. لا يتم تسليم الواجب.',
                      ),
                    ),
                    onChanged: guest
                        ? null
                        : (v) => run(
                            () => commit('read', {'id': p['id'], 'done': v}),
                          ),
                  ),
                if (admin || mine && !student)
                  Wrap(
                    children: [
                      Magnetic(
                        child: TextButton(
                          onPressed: () => go(
                            'post',
                            back: page,
                            data: {...p, 'existing': p['files'], 'files': []},
                          ),
                          child: Text(label('edit')),
                        ),
                      ),
                      Magnetic(
                        child: TextButton(
                          onPressed: () => run(() async {
                            if (await confirm(ctx, 'withdraw', p['title'])) {
                              await commit('withdraw', {'id': p['id']});
                            }
                          }),
                          child: Text(label('withdraw')),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        }),
      ),
    ];
  }

  List<Widget> assignmentFields() => [
    pick(
      'section_id',
      options(
        'sections',
        where: (s) =>
            rows('assignments').any((a) => a['section_id'] == s['id']),
      ),
      change: (_) {
        draft.remove('subject_id');
        draft.remove('student_id');
        draft.remove('term_id');
      },
    ),
    pick(
      'subject_id',
      options(
        'subjects',
        where: (s) => rows('assignments').any(
          (a) =>
              a['section_id'] == draft['section_id'] &&
              a['subject_id'] == s['id'],
        ),
      ),
    ),
  ];
  List<Widget> postForm(BuildContext ctx) => [
    if (admin) pick('audience', words(['all', 'teachers'])),
    if (draft['audience'] == 'homework') ...[
      ...assignmentFields(),
      dayField(ctx, 'due'),
    ],
    field('title'),
    field(
      'body',
      lines: 6,
      title: draft['audience'] == 'homework'
          ? tr('Instructions', 'التعليمات')
          : null,
    ),
    const Divider(),
    Text(tr('Attachments (optional)', 'المرفقات (اختياري)'), style: Ui.strong),
    ...uploads(),
    action(
      label('publish'),
      () => run(() => commit('post', draft, target: previous)),
      icon: PhosphorIconsBold.paperPlaneTilt,
    ),
  ];
  List<Widget> grades() {
    final map = <String, List<Widget>>{};
    for (final g in rows('grades')) {
      final term = find('terms', g['term_id']);
      final title =
          "${name('years', term['year_id'])} · ${term['name']} · ${name('subjects', g['subject_id'])}";
      if (!containsQuery([title, g['name'], name('people', g['student_id'])])) {
        continue;
      }
      (map[title] ??= []).add(
        Card(
          child: ListTile(
            leading: wideList
                ? null
                : const Glyph(PhosphorIconsBold.exam, 2, size: 36),
            title: wideList
                ? tableCells([
                    if (teacher) Text(name('people', g['student_id'])),
                    Text(g['name']),
                    Text(date(g['day'])),
                    Text(g['feedback'] ?? '—'),
                  ])
                : Text(
                    [
                      if (teacher) name('people', g['student_id']),
                      g['name'],
                    ].join(' · '),
                  ),
            subtitle: wideList
                ? null
                : Text(
                    [
                      date(g['day']),
                      if (g['feedback'] != null) g['feedback'],
                    ].join('\n'),
                  ),
            trailing: Text(
              "${g['score']} / ${g['maximum']}",
              textDirection: TextDirection.ltr,
              style: Ui.strong,
            ),
            onTap: teacher
                ? () => go(
                    'grade',
                    back: 'manage',
                    data: {
                      ...g,
                      'score': num.parse(g['score']),
                      'maximum': num.parse(g['maximum']),
                    },
                  )
                : null,
          ),
        ),
      );
    }
    return [
      search(),
      if (teacher)
        action(
          tr('Add assessment', 'إضافة تقييم'),
          () => go('grade', back: 'manage', data: {'day': state['today']}),
        ),
      ...listing(
        map.entries.map(
          (e) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  e.key,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
              if (wideList)
                tableHead([
                  if (teacher) label('student'),
                  tr('Assessment', 'التقييم'),
                  label('day'),
                  tr('Feedback', 'الملاحظات'),
                ]),
              ...e.value,
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> gradeForm(BuildContext ctx) => [
    if (draft['id'] == null) ...[
      ...assignmentFields(),
      pick(
        'student_id',
        options(
          'people',
          where: (a) =>
              a['role'] == 'student' && a['section_id'] == draft['section_id'],
        ),
      ),
    ] else
      Text(
        "${name('people', draft['student_id'])} · ${name('subjects', draft['subject_id'])}",
      ),
    pick(
      'term_id',
      options(
        'terms',
        where: (a) =>
            a['year_id'] == find('sections', draft['section_id'])['year_id'],
      ),
    ),
    field('name', title: tr('Assessment', 'التقييم')),
    dayField(ctx, 'day'),
    flow(
      [
        field('score', numeric: true, title: label('grade')),
        field('maximum', numeric: true),
      ],
      minWidth: 136,
      gap: 12,
    ),
    if (draft['score'] is num &&
        draft['maximum'] is num &&
        draft['score'] > draft['maximum'])
      Text(
        tr('The score exceeds the maximum.', 'الدرجة تتجاوز الحد الأعلى.'),
        style: TextStyle(color: Theme.of(ctx).colorScheme.error),
      )
    else
      Text(label('score'), style: ctx.meta),
    field('feedback', lines: 3),
    submit('grade'),
  ];
  List<Widget> contacts() => [
    search(),
    if (wideList)
      tableHead([label('name'), label('role'), label('section_id')]),
    ...listing(
      (rows('people').where(match).toList()..sort(
            (a, b) =>
                ((rows('counts')
                                .where((c) => c['sender'] == b['id'])
                                .firstOrNull?['latest'] ??
                            0)
                        as int)
                    .compareTo(
                      rows('counts')
                              .where((c) => c['sender'] == a['id'])
                              .firstOrNull?['latest'] ??
                          0,
                    ),
          ))
          .map((p) {
            final n =
                rows(
                  'counts',
                ).where((a) => a['sender'] == p['id']).firstOrNull?['n'] ??
                0;
            return Card(
              child: ListTile(
                leading: wideList ? null : badge(n, avatar(p['name'])),
                trailing: Icon(PhosphorIconsBold.chat),
                title: wideList
                    ? tableCells([
                        Row(
                          children: [
                            badge(n, avatar(p['name'])),
                            const SizedBox(width: 14),
                            Expanded(child: Text(p['name'])),
                          ],
                        ),
                        Text(label(p['role'])),
                        Text(
                          p['section_id'] == null
                              ? '—'
                              : section(p['section_id']),
                        ),
                      ])
                    : Text(p['name']),
                subtitle: wideList
                    ? null
                    : Text(
                        [
                          label(p['role']),
                          if (p['school_id'] != null) p['school_id'],
                          if (p['section_id'] != null) section(p['section_id']),
                        ].join(' · '),
                      ),
                onTap: () => go('thread', back: page, id: p['id']),
              ),
            );
          }),
    ),
  ];
  Future<void> loadChat({bool send = false}) async {
    final id = peer;
    final r = await api.call(send ? 'send' : 'thread', {
      'peer': id,
      if (send) 'body': message.text,
    });
    if (id != peer || page != 'thread') return;
    if (send) {
      message.clear();
      fx('sent');
    }
    if ((r['messages'] as List).length >= chat.length) chat = r['messages'];
    if (!guest) rows('counts').removeWhere((c) => c['sender'] == id);
    update();
  }

  Widget conversation(BuildContext ctx) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 940),
      child: Column(
        children: [
          Material(
            color: ctx.colors.surface,
            child: ListTile(
              title: Text(name('people', peer)),
              subtitle: Text(label(find('people', peer)['role'] ?? '')),
              leading: avatar(name('people', peer)),
            ),
          ),
          const Divider(),
          Expanded(
            child: chat.isEmpty
                ? Center(
                    child: blank(
                      tr('Start a conversation', 'ابدأ المحادثة'),
                      PhosphorIconsBold.chats,
                    ),
                  )
                : ListView.builder(
                    reverse: true,
                    itemCount: chat.length,
                    itemBuilder: (ctx, i) {
                      final m = chat[chat.length - i - 1],
                          mine = m['sender'] == me['id'];
                      return Align(
                        alignment: mine
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: min(
                              590,
                              MediaQuery.sizeOf(ctx).width * .75,
                            ),
                          ),
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadiusDirectional.only(
                              topStart: const Radius.circular(18),
                              topEnd: const Radius.circular(18),
                              bottomStart: Radius.circular(mine ? 18 : 4),
                              bottomEnd: Radius.circular(mine ? 4 : 18),
                            ),
                            color: mine
                                ? (ctx.dark ? Night.sent : blue)
                                : Theme.of(ctx).colorScheme.surface,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SelectableText(
                                m['body'],
                                style: TextStyle(
                                  color: mine ? Colors.white : null,
                                ),
                              ),
                              Text(
                                date(m['created'], time: true),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: mine ? Colors.white70 : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const Divider(),
          ColoredBox(
            color: ctx.colors.surface,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: message,
                      enabled: !guest,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: tr('Write a message', 'اكتب رسالة'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: tr('Send', 'إرسال'),
                    child: SizedBox(
                      width: 52,
                      child: PrimaryButton(
                        onPressed: guest
                            ? null
                            : () => run(() => loadChat(send: true)),
                        child: const Icon(
                          PhosphorIconsBold.paperPlaneTilt,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
  Future<void> history() async {
    records = (await api.call('history', filters))['records'];
    update();
  }

  Future<void> mark(
    BuildContext ctx,
    dynamic person,
    String day,
    dynamic group,
  ) async {
    final status = await showModalBottomSheet<String>(
      context: ctx,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(person['name']), subtitle: Text(date(day))),
            for (final k in statuses)
              ListTile(title: Text(label(k)), onTap: () => Navigator.pop(c, k)),
          ],
        ),
      ),
    );
    if (status != null) {
      await run(() async {
        await api.call('attendance', {
          'student_id': person['student_id'] ?? person['id'],
          'day': day,
          'section_id': group,
          'status': status,
        });
        fx('success');
        toast(label('saved'), ok: true);
        await history();
      });
    }
  }

  List<Widget> attendance(BuildContext ctx) {
    final single =
        filters['from'] == filters['to'] &&
        filters['section_id'] != null &&
        filters['status'] == null;
    void reload([dynamic v]) {
      records = [];
      run(history);
    }

    final group = filters['section_id'];
    return [
      Panel(
        stackOf([
          heading(tr('Attendance filters', 'تصفية الحضور')),
          flow(
            [
              pick(
                'section_id',
                options(
                  'sections',
                  where: (s) =>
                      admin ||
                      rows(
                        'assignments',
                      ).any((a) => a['section_id'] == s['id']),
                ),
                source: filters,
                any: admin,
                change: (_) {
                  filters.remove('student_id');
                  reload();
                },
              ),
              dayField(
                ctx,
                'from',
                source: filters,
                change: () {
                  if (teacher || filters['from'].compareTo(filters['to']) > 0) {
                    filters['to'] = filters['from'];
                  }
                  reload();
                },
              ),
              if (admin) ...[
                dayField(ctx, 'to', source: filters, change: reload),
                pick(
                  'student_id',
                  options(
                    'accounts',
                    where: (p) =>
                        p['role'] == 'student' &&
                        (group == null || p['section_id'] == group),
                  ),
                  source: filters,
                  any: true,
                  change: reload,
                ),
                pick(
                  'status',
                  words(statuses),
                  source: filters,
                  any: true,
                  change: reload,
                ),
              ],
            ],
            columns: 3,
            minWidth: 210,
            gap: 10,
          ),
          if (admin) ...[
            action(
              tr('Export CSV', 'تصدير CSV'),
              () => run(
                () => download(
                  'attendance.csv',
                  utf8.encode('\ufeff${attendanceCsv(records, section)}'),
                ),
              ),
              icon: PhosphorIconsBold.downloadSimple,
            ),
            Text(
              tr(
                'For unrecorded students, choose one section and one day with all statuses.',
                'لعرض من لم يُسجّل حضورهم، اختر شعبة ويوماً واحداً وكل الحالات.',
              ),
            ),
          ],
          Wrap(
            spacing: 8,
            children: [
              for (final k in statuses)
                Chip(
                  label: Text(
                    "${label(k)} · ${records.where((r) => r['status'] == k).length}",
                  ),
                ),
            ],
          ),
        ], gap: 10),
      ),
      const SizedBox(height: 16),
      search(),
      if (single)
        for (final p
            in rows('people')
                .where(match)
                .where(
                  (a) =>
                      a['section_id'] == group &&
                      (filters['student_id'] == null ||
                          a['id'] == filters['student_id']) &&
                      !records.any((r) => r['student_id'] == a['id']),
                ))
          Card(
            child: ListTile(
              title: Text(p['name']),
              subtitle: Text(tr('Attendance not recorded', 'لم يُسجّل الحضور')),
              trailing: const Icon(PhosphorIconsBold.plus),
              onTap: () => mark(ctx, p, filters['from'], group),
            ),
          ),
      if (!single && records.isEmpty) Panel(blank(label('empty'))),
      if (wideList && records.isNotEmpty)
        tableHead([
          label('student'),
          label('day'),
          label('status'),
          tr('Updated by', 'آخر تعديل'),
        ]),
      for (final r in records.where(match))
        Card(
          child: ListTile(
            title: wideList
                ? tableCells([
                    Text("${r['name']}\n${section(r['section_id'])}"),
                    Text(date(r['day'])),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Tag(
                        label(r['status']),
                        [1, 4, 2, 3][statuses.indexOf(r['status'])],
                      ),
                    ),
                    Text(
                      "${r['editor_name']}\n${date(r['changed'], time: true)}",
                    ),
                  ])
                : Text("${r['name']} · ${label(r['status'])}"),
            subtitle: wideList
                ? null
                : Text(
                    "${date(r['day'])} · ${section(r['section_id'])}\n${r['editor_name']} · ${date(r['changed'], time: true)}",
                  ),
            trailing: const Icon(PhosphorIconsBold.pencilSimple),
            onTap: () => mark(ctx, r, r['day'], r['section_id']),
          ),
        ),
    ];
  }
}
