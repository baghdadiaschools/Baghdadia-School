part of 'main.dart';

extension Features on SchoolState {
  List<Widget> body(BuildContext ctx) => switch (page) {
    'home' => dashboard(ctx),
    'settings' => preferences(ctx),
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
          'staff' => p['audience'] == 'teachers',
          _ => p['audience'] == 'all',
        },
      )
      .toList();
  List<Widget> feed(BuildContext ctx) {
    final hw = page == 'assign' || page == 'homework';
    return [
      if (!student && page != 'office')
        action(
          label('add'),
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
      ...listing(
        posts(page).map((p) {
          final mine = p['author'] == me['id'];
          return Card(
            child: ExpansionTile(
              key: ValueKey(p['id']),
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              childrenPadding: const EdgeInsets.all(16),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              leading: Icon(
                hw ? Icons.menu_book : Icons.campaign,
                color: Theme.of(ctx).colorScheme.primary,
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
                  if (hw) name('subjects', p['subject_id']),
                  p['writer'],
                  date(p['created'], time: true),
                  if (!mine && !p['read']) tr('Unread', 'غير مقروء'),
                ].join(' · '),
              ),
              onExpansionChanged: (open) {
                if (open && !mine && !p['read']) {
                  run(() async {
                    await api.call('read', {'id': p['id']});
                    p['read'] = true;
                  });
                }
              },
              children: [
                SelectableText(p['body']),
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
                    onChanged: (v) =>
                        run(() => commit('read', {'id': p['id'], 'done': v})),
                  ),
                if (admin || mine && !student)
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: () => go(
                          'post',
                          back: page,
                          data: {...p, 'existing': p['files'], 'files': []},
                        ),
                        child: Text(label('edit')),
                      ),
                      TextButton(
                        onPressed: () => run(() async {
                          if (await confirm(ctx, 'withdraw', p['title'])) {
                            await commit('withdraw', {'id': p['id']});
                          }
                        }),
                        child: Text(label('withdraw')),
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
    ...uploads(),
    action(
      label('publish'),
      () => run(() => commit('post', draft, target: previous)),
      icon: Icons.send,
    ),
  ];
  List<Widget> grades() {
    final map = <String, List<Widget>>{};
    for (final g in rows('grades')) {
      final term = find('terms', g['term_id']);
      final title =
          "${name('years', term['year_id'])} · ${term['name']} · ${name('subjects', g['subject_id'])}";
      (map[title] ??= []).add(
        Card(
          child: ListTile(
            title: Text(
              [
                if (teacher) name('people', g['student_id']),
                g['name'],
              ].join(' · '),
            ),
            subtitle: Text(
              [
                date(g['day']),
                if (g['feedback'] != null) g['feedback'],
              ].join('\n'),
            ),
            trailing: Text(
              "${g['score']} / ${g['maximum']}",
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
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
      if (teacher)
        action(
          label('add'),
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
    field('score', numeric: true, title: label('grade')),
    field('maximum', numeric: true),
    field('feedback', lines: 3),
    submit('grade'),
  ];
  List<Widget> contacts() => [
    search(),
    ...listing(
      rows('people').where(match).map((p) {
        final n =
            rows(
              'counts',
            ).where((a) => a['sender'] == p['id']).firstOrNull?['n'] ??
            0;
        return Card(
          child: ListTile(
            leading: badge(n, const CircleAvatar(child: Icon(Icons.person))),
            title: Text(p['name']),
            subtitle: Text(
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
    rows('counts').removeWhere((c) => c['sender'] == id);
    update();
  }

  Widget conversation(BuildContext ctx) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Column(
        children: [
          ListTile(
            title: Text(name('people', peer)),
            leading: const CircleAvatar(child: Icon(Icons.person)),
          ),
          Expanded(
            child: chat.isEmpty
                ? Center(child: Text(label('empty')))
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
                            maxWidth: MediaQuery.sizeOf(ctx).width * .75,
                          ),
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: mine
                                ? blue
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
                                  fontSize: 11,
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
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: message,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: tr('Write a message', 'اكتب رسالة'),
                    ),
                  ),
                ),
                IconButton.filled(
                  onPressed: () => run(() => loadChat(send: true)),
                  icon: const Icon(Icons.send),
                ),
              ],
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
      pick(
        'section_id',
        options(
          'sections',
          where: (s) =>
              admin ||
              rows('assignments').any((a) => a['section_id'] == s['id']),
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
        action(
          tr('Export CSV', 'تصدير CSV'),
          () => run(
            () => download(
              'attendance.csv',
              utf8.encode('\ufeff${attendanceCsv(records, section)}'),
            ),
          ),
          icon: Icons.download,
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
      if (single)
        for (final p in rows('people').where(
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
              trailing: const Icon(Icons.add),
              onTap: () => mark(ctx, p, filters['from'], group),
            ),
          ),
      if (!single && records.isEmpty) Text(label('empty')),
      for (final r in records)
        Card(
          child: ListTile(
            title: Text("${r['name']} · ${label(r['status'])}"),
            subtitle: Text(
              "${date(r['day'])} · ${section(r['section_id'])}\n${r['editor_name']} · ${date(r['changed'], time: true)}",
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => mark(ctx, r, r['day'], r['section_id']),
          ),
        ),
    ];
  }
}
