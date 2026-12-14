part of 'main.dart';

String normalizeDigits(String value) => value.split('').map((c) {
  const digits = '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹';
  final i = digits.indexOf(c);
  return i < 0 ? c : '${i % 10}';
}).join();
const statuses = ['present', 'absent', 'late', 'excused'];
const catalogKeys = [
  'years',
  'classes',
  'sections',
  'subjects',
  'terms',
  'assignments',
  'calendar',
];
const header = 'date,lesson,subject,teacher_id,start,end';
String asCsv(List<List<dynamic>> lines) =>
    const ListToCsvConverter(eol: '\n').convert(lines);
String safeCell(dynamic v) =>
    RegExp(r'^[=+@\-\s]').hasMatch('$v') ? "'$v" : "$v";
String attendanceCsv(List records, String Function(dynamic) section) => asCsv([
  ['date', 'section', 'school_id', 'name', 'status', 'editor', 'changed'],
  for (final r in records)
    [
      r['day'],
      safeCell(section(r['section_id'])),
      safeCell(r['school_id']),
      safeCell(r['name']),
      r['status'],
      safeCell(r['editor_name']),
      r['changed'],
    ],
]);

extension Forms on SchoolState {
  Widget action(
    String text,
    VoidCallback fn, {
    IconData icon = PhosphorIconsBold.plus,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: PrimaryButton.icon(
      onPressed: busy
          ? null
          : () {
              fx('tap');
              fn();
            },
      icon: busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon),
      label: Text(text),
    ),
  );
  Widget field(
    String k, {
    String? title,
    int lines = 1,
    bool numeric = false,
    bool ltr = false,
    bool secret = false,
    Data? source,
    ValueChanged<String>? change,
  }) {
    final data = source ?? draft;
    num? parseNumber(String value) {
      final n = num.tryParse(
        normalizeDigits(value.trim()).replaceAll('٫', '.'),
      );
      return n != null && n.isFinite ? n : null;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: TextFormField(
        key: ValueKey('$page-$k-${identityHashCode(data)}'),
        initialValue: data[k]?.toString(),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: (v) {
          if ((numeric ||
                  const {'name', 'title', 'body', 'school_id'}.contains(k)) &&
              (v ?? '').trim().isEmpty) {
            return tr('Required', 'حقل مطلوب');
          }
          if (numeric) {
            final n = parseNumber(v ?? '');
            if (n == null || n < 0 || (k == 'maximum' && n == 0)) {
              return k == 'maximum'
                  ? tr('Enter a number above zero', 'أدخل رقماً أكبر من صفر')
                  : tr('Enter zero or more', 'أدخل صفراً أو أكثر');
            }
          }
          return null;
        },
        obscureText: secret,
        enableSuggestions: !secret,
        autocorrect: !secret,
        textDirection: ltr || numeric ? TextDirection.ltr : null,
        maxLines: lines,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        decoration: InputDecoration(
          labelText: title ?? label(k),
          alignLabelWithHint: lines > 1,
        ),
        onChanged: (v) {
          data[k] = numeric ? parseNumber(v) : v;
          if (numeric) update(() {});
          change?.call(v);
        },
      ),
    );
  }

  Widget pick(
    String k,
    Map<dynamic, String> items, {
    Data? source,
    bool any = false,
    ValueChanged<dynamic>? change,
    String? title,
  }) {
    final data = source ?? draft;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: DropdownButtonFormField<dynamic>(
        key: ValueKey('$k-${data[k]}-${items.length}'),
        initialValue: items.containsKey(data[k]) ? data[k] : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: title ?? label(k)),
        items: [
          if (any) DropdownMenuItem(value: '*', child: Text(tr('All', 'الكل'))),
          for (final e in items.entries)
            DropdownMenuItem(
              value: e.key,
              child: Text(e.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) => update(() {
          data[k] = v == '*' ? null : v;
          change?.call(data[k]);
        }),
      ),
    );
  }

  Map<dynamic, String> options(String k, {bool Function(dynamic)? where}) => {
    for (final a in rows(k))
      if (where == null || where(a))
        a['id']: k == 'sections'
            ? section(a['id'])
            : k == 'accounts' || k == 'people'
            ? "${a['name']} · ${a['school_id'] ?? ''}"
            : a['name'],
  };
  Map<dynamic, String> words(List<String> keys) => {
    for (final k in keys) k: label(k),
  };
  Widget dayField(
    BuildContext ctx,
    String k, {
    Data? source,
    VoidCallback? change,
  }) {
    final data = source ?? draft;
    return Card(
      child: ListTile(
        leading: const Icon(PhosphorIconsBold.calendarBlank),
        title: Text(label(k)),
        subtitle: Text(
          data[k] == null
              ? '—'
              : k == 'month'
              ? data[k]
              : date(data[k]),
        ),
        onTap: () async {
          final d = await showDatePicker(
            context: ctx,
            initialDate: DateTime.parse(
              data[k] == null
                  ? state['today']
                  : k == 'month'
                  ? "${data[k]}-01"
                  : data[k],
            ),
            firstDate: DateTime(1990),
            lastDate: DateTime(2150),
          );
          if (d != null) {
            update(() {
              data[k] = d.toIso8601String().substring(0, k == 'month' ? 7 : 10);
              change?.call();
            });
          }
        },
      ),
    );
  }

  Future<bool> confirm(BuildContext ctx, String key, [String? info]) async =>
      await showDialog<bool>(
        context: ctx,
        builder: (c) => AlertDialog(
          title: Text("${label(key)}؟"),
          content: Text(
            info ?? tr('Confirm this action?', 'هل تؤكد هذا الإجراء؟'),
          ),
          actions: [
            Magnetic(
              child: TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(label('cancel')),
              ),
            ),
            PrimaryButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(label(key)),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> download(String file, Uint8List bytes) async {
    await FilePicker.platform.saveFile(
      fileName: file.replaceAll(RegExp(r'[/\\:*?"<>|]'), '_'),
      bytes: bytes,
    );
  }

  List<Widget> downloads(List files) => [
    for (final f in files)
      ListTile(
        leading: const Icon(PhosphorIconsBold.fileArrowDown),
        title: Text(f['name']),
        onTap: () => run(() async {
          final r = await api.call('file', {'id': f['id']});
          await download(
            r['name'],
            base64Decode((r['data'] as String).replaceAll('\n', '')),
          );
        }),
      ),
  ];
  List<Widget> uploads() => [
    ...downloads(draft['existing'] ?? []),
    if ((draft['existing'] ?? []).isNotEmpty)
      CheckboxListTile(
        value: draft['replace'] == true,
        title: Text(tr('Remove previous files', 'إزالة الملفات السابقة')),
        onChanged: (v) => update(() => draft['replace'] = v),
      ),
    Magnetic(
      child: OutlinedButton.icon(
        onPressed: guest
            ? null
            : () => run(() async {
                final res = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
                  allowMultiple: true,
                  withData: true,
                );
                if (res == null) return;
                if (res.files.length > 3 ||
                    res.files.any((f) => f.bytes == null || f.size > 3145728)) {
                  throw 'file';
                }
                update(
                  () => draft['files'] = [
                    for (final f in res.files)
                      {'name': f.name, 'data': base64Encode(f.bytes!)},
                  ],
                );
              }),
        icon: const Icon(PhosphorIconsBold.paperclip),
        label: Text(label('file')),
      ),
    ),
    for (final f in draft['files'] ?? [])
      ListTile(
        title: Text(f['name']),
        trailing: Magnetic(
          child: IconButton(
            tooltip: tr('Remove attachment', 'إزالة المرفق'),
            icon: const Icon(PhosphorIconsBold.x),
            onPressed: () => update(() => draft['files'].remove(f)),
          ),
        ),
      ),
  ];
  Future<void> commit(
    String op,
    Data data, {
    String? target,
    bool celebrate = false,
  }) async {
    await api.call(op, data);
    fx('success');
    toast(label('saved'), ok: true, celebrate: celebrate);
    if (target != null) go(target);
    await sync();
  }

  Widget submit(String op) => action(
    label('save'),
    () => run(() => commit(op, draft, target: previous ?? 'home')),
    icon: PhosphorIconsBold.check,
  );
  bool get wideList =>
      MediaQuery.sizeOf(nav.currentContext!).width >= 850 &&
      !nav.currentContext!.bigText;
  bool containsQuery(List values) =>
      values.join(' ').toLowerCase().contains(query);
  Widget tableCells(List<Widget> values) => Table(
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    columnWidths: const {0: FlexColumnWidth(1.45)},
    children: [
      TableRow(
        children: [
          for (final cell in values)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: cell,
            ),
        ],
      ),
    ],
  );
  Widget tableHead(List<String> titles) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 58, 14),
    child: tableCells([
      for (final s in titles)
        Text(
          s,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
    ]),
  );
  Widget search() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      decoration: InputDecoration(
        prefixIcon: const Icon(PhosphorIconsBold.magnifyingGlass),
        labelText: label('search'),
      ),
      onChanged: (s) => update(() => query = s.toLowerCase()),
    ),
  );
  bool match(dynamic a) =>
      "${a['name']} ${a['school_id'] ?? ''}".toLowerCase().contains(query);
  List<Widget> listing(Iterable<Widget> list) => list.isEmpty
      ? [
          Panel(
            blank(
              query.isEmpty
                  ? label('empty')
                  : tr('No matching records', 'لا توجد نتائج مطابقة'),
              query.isEmpty
                  ? PhosphorIconsBold.tray
                  : PhosphorIconsBold.magnifyingGlassMinus,
            ),
          ),
        ]
      : list.toList();
  List<Widget> accounts(BuildContext ctx) => [
    Panel(
      stackOf([
        heading(
          tr('School directory', 'دليل المدرسة'),
          trailing: action(
            createUser,
            () => go('account', data: {'role': 'student'}, back: 'accounts'),
            icon: PhosphorIconsBold.userPlus,
          ),
        ),
        flow(
          [
            search(),
            pick('role', words(['student', 'teacher', 'admin']), any: true),
            pick('status', words(['active', 'disabled']), any: true),
          ],
          columns: 3,
          minWidth: 210,
          gap: 12,
        ),
      ], gap: 6),
    ),
    const SizedBox(height: 16),
    if (wideList)
      tableHead([
        label('name'),
        label('school_id'),
        label('role'),
        label('status'),
      ]),
    ...listing(
      rows('accounts')
          .where(
            (a) =>
                match(a) &&
                (draft['role'] == null || draft['role'] == a['role']) &&
                (draft['status'] == null ||
                    a['active'] == (draft['status'] == 'active')),
          )
          .map(
            (a) => Card(
              child: ExpansionTile(
                key: ValueKey(a['id']),
                leading: wideList ? null : avatar(a['name']),
                title: wideList
                    ? tableCells([
                        Row(
                          children: [
                            avatar(a['name'], size: 34),
                            const SizedBox(width: 10),
                            Expanded(child: Text(a['name'])),
                          ],
                        ),
                        Text("\u2066${a['school_id']}\u2069"),
                        Text(label(a['role'])),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Tag(
                            label(a['active'] ? 'active' : 'disabled'),
                            a['active'] ? 1 : 4,
                          ),
                        ),
                      ])
                    : Text(a['name']),
                subtitle: wideList
                    ? null
                    : Text(
                        "${label(a['role'])} · \u2066${a['school_id']}\u2069 · ${label(a['active'] ? 'active' : 'disabled')}",
                      ),
                children: [
                  if (a['section_id'] != null) Text(section(a['section_id'])),
                  if (a['device_count'] != null)
                    Text(
                      "${tr('Signed-in devices', 'الأجهزة المتصلة')} · ${a['device_count']}",
                    ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      Magnetic(
                        child: TextButton(
                          onPressed: () =>
                              go('account', back: 'accounts', data: {...a}),
                          child: Text(label('edit')),
                        ),
                      ),
                      if (a['role'] == 'teacher')
                        Magnetic(
                          child: TextButton(
                            onPressed: () {
                              kind = 'assignments';
                              go('catalog');
                            },
                            child: Text(label('assignments')),
                          ),
                        ),
                      for (final op in [
                        'reissue',
                        'reset',
                        a['active'] ? 'disable' : 'activate',
                        'delete',
                      ])
                        Magnetic(
                          child: TextButton(
                            onPressed: () => run(() async {
                              if (!await confirm(ctx, op, a['name'])) return;
                              final r = await api.call(op, {
                                'id': a['id'],
                                'confirm': true,
                              });
                              if (r['code'] != null && ctx.mounted) {
                                await credential(ctx, a, r['code']);
                              }
                              if (a['id'] == me['id'] && op != 'activate') {
                                await clear();
                                return;
                              }
                              toast(label('saved'), ok: true);
                              fx('success');
                              await sync();
                            }),
                            child: Text(label(op)),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    ),
  ];
  Future<void> credential(BuildContext ctx, Data person, String value) async {
    final boundary = GlobalKey();
    await showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                key: boundary,
                child: Container(
                  width: 300,
                  padding: const EdgeInsets.all(15),
                  color: Colors.white,
                  child: DefaultTextStyle(
                    style: const TextStyle(color: navy, fontSize: 16),
                    child: Column(
                      children: [
                        Text(school, textAlign: TextAlign.center),
                        Text(person['name']),
                        Text(
                          person['school_id'],
                          textDirection: TextDirection.ltr,
                        ),
                        SizedBox.square(
                          dimension: 220,
                          child: QrImageView(
                            data: value,
                            semanticsLabel: tr(
                              'Private sign-in QR code',
                              'رمز الدخول الخاص QR',
                            ),
                            size: 220,
                            padding: const EdgeInsets.all(28),
                            errorCorrectionLevel: QrErrorCorrectLevel.M,
                            backgroundColor: Colors.white,
                          ),
                        ),
                        Text(
                          value,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Text(tr('Private • Shown only once', 'سري • يظهر مرة واحدة فقط')),
            ],
          ),
        ),
        actions: [
          Magnetic(
            child: TextButton.icon(
              onPressed: () async {
                try {
                  final obj =
                      boundary.currentContext!.findRenderObject()
                          as RenderRepaintBoundary;
                  final img = await obj.toImage(pixelRatio: 3);
                  final bytes = await img.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  img.dispose();
                  await download('credential.png', bytes!.buffer.asUint8List());
                } catch (_) {
                  if (c.mounted) {
                    await showDialog(
                      context: c,
                      builder: (_) =>
                          AlertDialog(content: Text(label('retry'))),
                    );
                  }
                }
              },
              icon: const Icon(PhosphorIconsBold.downloadSimple),
              label: const Text('PNG'),
            ),
          ),
          Magnetic(
            child: TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(tr('Close', 'إغلاق')),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> accountForm(BuildContext ctx) => [
    flow([
      field('name', title: tr('Full name', 'الاسم الكامل')),
      field('school_id', ltr: true),
    ]),
    pick('role', words(['student', 'teacher', 'admin'])),
    if (draft['role'] == 'student') pick('section_id', options('sections')),
    if (draft['role'] == 'teacher')
      Text(
        tr(
          'After saving, open Teacher assignments in School management.',
          'بعد الحفظ، افتح توزيع المدرسين ضمن إدارة المدرسة.',
        ),
      ),
    if (draft['id'] == null) ...[
      field(
        'code',
        title: tr(
          'Optional code • blank to generate',
          'رمز اختياري • اتركه فارغاً للتوليد',
        ),
        ltr: true,
        secret: true,
      ),
      Text(label('weak'), style: ctx.meta),
    ],
    action(
      label('save'),
      () => run(() async {
        final r = await api.call('account', draft);
        fx('success');
        if (r['code'] != null && ctx.mounted) {
          await credential(ctx, draft, r['code']);
        }
        if (draft['id'] == me['id']) {
          await clear();
          return;
        }
        go('accounts');
        await sync();
        toast(label('saved'), ok: true);
      }),
      icon: PhosphorIconsBold.check,
    ),
  ];
  String catalogText(dynamic a) => switch (kind) {
    'assignments' =>
      "${name('accounts', a['teacher_id'])} · ${section(a['section_id'])} · ${name('subjects', a['subject_id'])}",
    'sections' => section(a['id']),
    'terms' => "${a['name']} · ${name('years', a['year_id'])}",
    'calendar' =>
      "${date(a['day'])} · ${a['name']} · ${label(a['school'] ? 'school' : 'holiday')}",
    _ => a['name'],
  };
  List<Widget> catalog(BuildContext ctx) => [
    Wrap(
      spacing: 6,
      children: [
        for (final k in catalogKeys)
          Magnetic(
            child: ChoiceChip(
              label: Text(label(k)),
              selected: kind == k,
              onSelected: (_) => update(() {
                kind = k;
                draft = {};
              }),
            ),
          ),
      ],
    ),
    const Divider(),
    if (kind != 'assignments') field('name'),
    if (['sections', 'terms'].contains(kind)) pick('year_id', options('years')),
    if (kind == 'sections') pick('class_id', options('classes')),
    if (kind == 'assignments') ...[
      pick(
        'teacher_id',
        options('accounts', where: (a) => a['role'] == 'teacher'),
      ),
      pick('section_id', options('sections')),
      pick('subject_id', options('subjects')),
    ],
    if (kind == 'calendar') ...[
      dayField(ctx, 'day'),
      SwitchListTile(
        title: Text(label('school')),
        value: draft['school'] == true,
        onChanged: (v) => update(() => draft['school'] = v),
      ),
    ],
    action(
      label(draft['id'] == null && draft['day'] == null ? 'add' : 'save'),
      () => run(() async {
        await commit('catalog', {'kind': kind, 'school': false, ...draft});
        update(() => draft = {});
      }),
      icon: PhosphorIconsBold.check,
    ),
    if (draft.isNotEmpty)
      Magnetic(
        child: TextButton(
          onPressed: () => update(() => draft = {}),
          child: Text(label('cancel')),
        ),
      ),
    ...listing(
      rows(kind).map(
        (a) => Card(
          child: ListTile(
            title: Text(catalogText(a)),
            leading: const Icon(PhosphorIconsBold.pencilSimple),
            onTap: () => update(() => draft = {...a}),
            trailing: Magnetic(
              child: IconButton(
                tooltip: label('remove'),
                icon: const Icon(PhosphorIconsBold.trash),
                onPressed: () => run(() async {
                  if (await confirm(ctx, 'remove', catalogText(a))) {
                    await commit('remove', {'kind': kind, ...a});
                    draft = {};
                  }
                }),
              ),
            ),
          ),
        ),
      ),
    ),
  ];
  List<Widget> schedules() => [
    search(),
    if (draft['month'] != null)
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: InputChip(
          label: Text(monthTitle(draft['month'])),
          onDeleted: () => update(() => draft.remove('month')),
        ),
      ),
    action(
      tr('Add monthly schedule', 'إضافة جدول شهري'),
      () => go(
        'monthly',
        back: 'schedule',
        data: {
          'month': draft['month'] ?? state['today'].substring(0, 7),
          'csv': '$header\n',
        },
      ),
    ),
    ...listing(
      rows('schedules')
          .where(
            (s) =>
                (draft['month'] == null ||
                    s['month'].startsWith(draft['month'])) &&
                containsQuery([section(s['section_id']), s['month']]),
          )
          .map(
            (s) => Card(
              child: ListTile(
                leading: const Glyph(PhosphorIconsBold.calendarBlank, 1),
                title: Text(section(s['section_id'])),
                subtitle: Text(monthTitle(s['month'].substring(0, 7))),
                trailing: const Icon(PhosphorIconsBold.pencilSimple),
                onTap: () => run(() async {
                  final data = await api.call('monthly', {'id': s['id']});
                  final group = find('sections', s['section_id']);
                  final lines = asCsv([
                    for (final l in data['rows'])
                      [
                        l['day'],
                        l['slot'],
                        name('subjects', l['subject_id']),
                        find('accounts', l['teacher_id'])['school_id'] ?? '',
                        l['start_time']?.substring(0, 5) ?? '',
                        l['end_time']?.substring(0, 5) ?? '',
                      ],
                  ]);
                  go(
                    'monthly',
                    back: 'schedule',
                    data: {
                      'existing': data['files'],
                      'csv': '$header\n$lines',
                      'month': s['month'].substring(0, 7),
                      'year_id': group['year_id'],
                      'class_id': group['class_id'],
                      'section_id': s['section_id'],
                    },
                  );
                }),
              ),
            ),
          ),
    ),
  ];
  List<Widget> manualLesson(BuildContext ctx) {
    final Data line = draft.putIfAbsent('_line', () => <String, dynamic>{});
    return [
      ExpansionTile(
        title: Text(tr('Add or correct a lesson', 'إضافة حصة أو تصحيحها')),
        leading: const Icon(PhosphorIconsBold.calendarPlus),
        children: [
          dayField(ctx, 'day', source: line),
          pick(
            'slot',
            {for (int i = 1; i <= 7; i++) i: '$i'},
            source: line,
            title: tr('Lesson number', 'رقم الحصة'),
          ),
          pick(
            'subject_id',
            options('subjects'),
            source: line,
            change: (_) => line.remove('teacher_id'),
          ),
          pick(
            'teacher_id',
            options(
              'accounts',
              where: (a) =>
                  a['active'] &&
                  rows('assignments').any(
                    (x) =>
                        x['section_id'] == draft['section_id'] &&
                        x['subject_id'] == line['subject_id'] &&
                        x['teacher_id'] == a['id'],
                  ),
            ),
            source: line,
            any: true,
            title: tr('Teacher (optional)', 'المدرس (اختياري)'),
          ),
          field(
            'start',
            source: line,
            ltr: true,
            title: tr('Start HH:mm (optional)', 'البداية HH:mm (اختياري)'),
          ),
          field(
            'end',
            source: line,
            ltr: true,
            title: tr('End HH:mm (optional)', 'النهاية HH:mm (اختياري)'),
          ),
          action(
            tr('Apply to draft', 'تطبيق على المسودة'),
            () => run(() async {
              if (line['day'] == null ||
                  !line['day'].startsWith(draft['month']) ||
                  line['slot'] == null ||
                  line['subject_id'] == null) {
                throw 'invalid';
              }
              final List<List<dynamic>> data = const CsvToListConverter(
                eol: '\n',
                shouldParseNumbers: false,
              ).convert((draft['csv'] as String).replaceAll('\r', '').trim());
              if (data.isEmpty || data.first.join(',') != header) throw 'csv';
              final row = [
                line['day'],
                line['slot'],
                name('subjects', line['subject_id']),
                find('accounts', line['teacher_id'])['school_id'] ?? '',
                normalizeDigits(line['start'] ?? ''),
                normalizeDigits(line['end'] ?? ''),
              ];
              final n = data.indexWhere(
                (l) =>
                    l.length >= 2 &&
                    l.first == row.first &&
                    l[1].toString() == row[1].toString(),
              );
              if (n < 0) {
                data.add(row);
              } else {
                data[n] = row;
              }
              draft = {...draft, 'csv': asCsv(data)}..remove('preview');
            }),
            icon: PhosphorIconsBold.listChecks,
          ),
        ],
      ),
    ];
  }

  List<Widget> monthly(BuildContext ctx) {
    void reset() => draft.remove('preview');
    final preview = draft['preview'];
    return [
      heading(tr('1. Class and month', '١. الصف والشهر')),
      dayField(ctx, 'month', change: reset),
      for (final k in ['years', 'classes'])
        pick(
          k == 'years' ? 'year_id' : 'class_id',
          options(k),
          change: (_) {
            draft.remove('section_id');
            reset();
          },
        ),
      pick(
        'section_id',
        options(
          'sections',
          where: (a) =>
              a['class_id'] == draft['class_id'] &&
              a['year_id'] == draft['year_id'],
        ),
        change: (_) => reset(),
      ),
      Wrap(
        spacing: 8,
        children: [
          Magnetic(
            child: OutlinedButton.icon(
              onPressed: () =>
                  run(() => download('template.csv', utf8.encode('$header\n'))),
              icon: const Icon(PhosphorIconsBold.downloadSimple),
              label: Text(tr('CSV template', 'نموذج CSV')),
            ),
          ),
          Magnetic(
            child: OutlinedButton.icon(
              onPressed: guest
                  ? null
                  : () => run(() async {
                      final f = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['csv'],
                        withData: true,
                      );
                      if (f != null) {
                        if (f.files.single.size > 100000) throw 'csv';
                        try {
                          draft = {
                            ...draft,
                            'csv': utf8.decode(f.files.single.bytes!),
                          };
                          reset();
                        } catch (_) {
                          throw 'csv';
                        }
                      }
                    }),
              icon: const Icon(PhosphorIconsBold.uploadSimple),
              label: Text(tr('Import CSV', 'استيراد CSV')),
            ),
          ),
        ],
      ),
      Text(
        tr(
          'Type or edit rows below. Use YYYY-MM-DD, lesson 1–7, exact subject name, optional teacher school ID and 24-hour times. Keep commas for empty fields.',
          'أدخل الصفوف أو عدّلها. استخدم YYYY-MM-DD والحصة 1–7 واسم المادة المطابق ورقم المدرس الاختياري ووقت 24 ساعة. أبقِ الفواصل للحقول الفارغة.',
        ),
      ),
      heading(tr('2. Lesson plan', '٢. خطة الدروس')),
      ...manualLesson(ctx),
      field(
        'csv',
        title: 'CSV',
        lines: 7,
        ltr: true,
        change: (_) {
          if (draft.containsKey('preview')) update(reset);
        },
      ),
      const Divider(),
      Text(tr('Optional reference only', 'مرفق مرجعي اختياري فقط')),
      ...uploads(),
      action(
        label('preview'),
        () => run(() async {
          draft['preview'] = await api.call('preview', draft);
        }),
        icon: PhosphorIconsBold.eye,
      ),
      if (preview != null) ...[
        heading(
          tr('3. Check before publishing', '٣. المراجعة قبل النشر'),
          trailing: Tag("${preview['rows'].length} ${tr('lessons', 'حصة')}", 1),
        ),
        if (preview['errors'].isNotEmpty)
          Text(
            "${label('csv')} · ${tr('Rows', 'الصفوف')} ${preview['errors'].join(', ')}",
          ),
        for (final l in preview['rows'])
          ListTile(
            leading: CircleAvatar(child: Text("${l['slot']}")),
            title: Text(
              "${date(l['day'])} · ${name('subjects', l['subject_id'])}",
            ),
            subtitle: Text(
              "${name('accounts', l['teacher_id'])}   ${l['start_time'] ?? ''} – ${l['end_time'] ?? ''}",
            ),
          ),
        if (preview['errors'].isEmpty)
          action(
            label('publish'),
            () => run(() async {
              if (await confirm(
                ctx,
                'publish',
                tr(
                  'Replace this section’s entire month?',
                  'استبدال كامل الشهر لهذه الشعبة؟',
                ),
              )) {
                await commit(
                  'publish',
                  draft,
                  target: 'schedule',
                  celebrate: true,
                );
              }
            }),
            icon: PhosphorIconsBold.checkCircle,
          ),
      ],
    ];
  }
}
