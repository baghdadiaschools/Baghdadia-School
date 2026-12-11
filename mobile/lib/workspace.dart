part of 'main.dart';

extension Workspace on SchoolState {
  String get overview => admin
      ? tr('School Overview', 'نظرة عامة على المدرسة')
      : teacher
      ? tr('Teaching overview', 'لوحة المدرّس')
      : tr('My school', 'مدرستي');
  String get messageKey => admin
      ? 'send'
      : student
      ? 'messages'
      : 'students';
  int get unread => rows('counts').fold<int>(0, (n, c) => n + (c['n'] as int));
  String get createUser => tr('Create account', 'إنشاء حساب');
  String get newPost => tr('Create announcement', 'إنشاء إعلان');
  String get title => switch (page) {
    'home' => overview,
    'account' =>
      draft['id'] == null ? createUser : tr('Edit account', 'تعديل الحساب'),
    'post' =>
      draft['audience'] == 'homework'
          ? label('homework')
          : draft['id'] == null
          ? newPost
          : tr('Edit announcement', 'تعديل الإعلان'),
    'grade' => tr('Assessment details', 'تفاصيل التقييم'),
    _ => label(page),
  };
  Widget enter(Widget child, int i) => reduced
      ? child
      : child
            .animate(delay: (min(i, 8) * 36).ms)
            .fadeIn(duration: Ui.shift)
            .slideY(
              begin: prefs['motion'] == 'full' ? .28 : .15,
              end: 0,
              duration: 420.ms,
              curve: Curves.easeOutBack,
            )
            .scale(
              begin: const Offset(.94, .94),
              duration: 410.ms,
              curve: Curves.easeOutBack,
            );
  Widget blank(String text, [IconData icon = Icons.inbox_outlined]) => Builder(
    builder: (ctx) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      child: Column(
        children: [
          Glyph(icon, 0, size: 42),
          const SizedBox(height: 10),
          Text(text, style: ctx.meta, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
  Future<void> refreshPage() => run(() async {
    await sync();
    if (page == 'thread') await loadChat();
    if (['attendance', 'history'].contains(page)) await history();
  });
  void navigate(String key) {
    if (busy) return;
    if (key == 'settings') {
      settings();
      return;
    }
    if (page == key) {
      refreshPage();
      return;
    }
    go(key);
    if (key == 'home') refreshPage();
  }

  Widget sidebar(BuildContext ctx) {
    final groups = {
      tr('Workspace', 'مساحة العمل'): [
        'home',
        if (admin) ...[
          'accounts',
          'catalog',
          'schedule',
          'history',
        ] else if (teacher) ...[
          'assign',
          'manage',
          'attendance',
        ] else ...[
          'grades',
          'homework',
        ],
      ],
      tr('Communication', 'التواصل'): [
        messageKey,
        if (admin) ...[
          'news',
          'staff',
          'broadcast',
        ] else if (teacher) ...[
          'broadcast',
          'office',
        ] else
          'announcements',
      ],
    };
    final active = page == 'thread'
        ? messageKey
        : previous != null &&
              ['account', 'monthly', 'grade', 'post'].contains(page)
        ? previous
        : page;
    void select(String k) {
      workspaceKey.currentState?.closeDrawer();
      navigate(k);
    }

    Widget item(String k) {
      final current = k == active;
      final color = current ? ctx.colors.primary : ctx.colors.onSurfaceVariant;
      final name = switch (k) {
        'home' => tr('Overview', 'الرئيسية'),
        'schedule' => tr('Schedules', 'الجداول الدراسية'),
        'send' => tr('Messages', 'الرسائل'),
        'staff' => tr('Teacher notices', 'إعلانات المدرسين'),
        'broadcast' => tr('School notices', 'إعلانات المدرسة'),
        'news' => label('announcements'),
        'catalog' => tr('School setup', 'إعداد المدرسة'),
        _ => label(k),
      };
      return Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Semantics(
          selected: current,
          child: AnimatedContainer(
            duration: reduced ? Duration.zero : Ui.shift,
            decoration: BoxDecoration(
              color: current
                  ? ctx.colors.secondaryContainer
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => select(k),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(5, 12, 12, 12),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: reduced ? Duration.zero : Ui.shift,
                        width: 4,
                        height: current ? 24 : 0,
                        decoration: BoxDecoration(
                          color: current ? gold : Colors.transparent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 11),
                      badge(
                        count(k),
                        Icon(
                          k == 'home'
                              ? Icons.grid_view_rounded
                              : k == 'news'
                              ? Icons.newspaper_outlined
                              : icons[k],
                          size: 21,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontWeight: current
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: color,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: ctx.colors.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  brandLogo(50),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      school,
                      style: Ui.strong.copyWith(
                        color: ctx.colors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(ctx).closeButtonTooltip,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => workspaceKey.currentState?.closeDrawer(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final group in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          24,
                          8,
                          10,
                        ),
                        child: Text(
                          group.key.toUpperCase(),
                          style: ctx.meta.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: ar ? 0 : .65,
                          ),
                        ),
                      ),
                      for (final (i, k) in group.value.indexed)
                        enter(item(k), i),
                    ],
                  ],
                ),
              ),
              const Divider(),
              if (MediaQuery.sizeOf(ctx).height > 500)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 6,
                  ),
                  child: Row(
                    children: [
                      avatar(me['name']),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              me['name'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Ui.strong,
                            ),
                            Text(label(role), style: ctx.meta),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              logout(ctx),
            ],
          ),
        ),
      ),
    );
  }

  Widget toolbar(BuildContext ctx, bool desktop) {
    final compact = MediaQuery.sizeOf(ctx).width < 620 || ctx.bigText;
    final pending = alertsCount;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ctx.colors.surface,
        border: Border(bottom: BorderSide(color: ctx.colors.outlineVariant)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: desktop ? 28 : 6,
          vertical: desktop ? 12 : 6,
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 48,
              child: Builder(
                builder: (sc) => IconButton(
                  tooltip: MaterialLocalizations.of(sc).openAppDrawerTooltip,
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    Scaffold.of(sc).openDrawer();
                  },
                ),
              ),
            ),
            if (!compact && page == 'home') ...[
              const SizedBox(width: 8),
              brandLogo(42),
              const SizedBox(width: 12),
            ],
            if (page != 'home')
              SizedBox.square(
                dimension: 48,
                child: BackButton(onPressed: back),
              ),
            Expanded(
              child: !compact && page == 'home'
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(school, style: Ui.title),
                        Text(overview, style: ctx.meta),
                      ],
                    )
                  : Text(title, style: compact ? Ui.strong : Ui.heading),
            ),
            if (!compact)
              IconButton(
                tooltip: tr('Refresh', 'تحديث'),
                onPressed: refreshPage,
                icon: const Icon(Icons.refresh_rounded, size: 21),
              ),
            if (compact && page == 'home')
              SizedBox.square(
                dimension: 48,
                child: IconButton(
                  tooltip: ar ? 'English' : 'العربية',
                  icon: const Icon(Icons.language),
                  onPressed: () => savePref('lang', ar ? 'en' : 'ar'),
                ),
              )
            else if (!compact)
              TextButton(
                onPressed: () => savePref('lang', ar ? 'en' : 'ar'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!compact) ...[
                      const Icon(Icons.language_rounded, size: 18),
                      const SizedBox(width: 7),
                    ],
                    Text(
                      ar
                          ? compact
                                ? 'EN'
                                : 'English'
                          : 'العربية',
                    ),
                  ],
                ),
              ),
            SizedBox.square(
              dimension: 48,
              child: IconButton(
                tooltip: tr(
                  'Notifications and updates',
                  'التنبيهات والمستجدات',
                ),
                icon: badge(
                  pending,
                  const Icon(Icons.notifications_none_rounded),
                ),
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  workspaceKey.currentState?.openEndDrawer();
                },
              ),
            ),
            if (!compact)
              Container(
                height: 25,
                width: 1,
                color: ctx.colors.outlineVariant,
                margin: const EdgeInsets.symmetric(horizontal: 14),
              ),
            if (!compact && MediaQuery.sizeOf(ctx).width > 900)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      me['name'],
                      style: Ui.strong,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(label(role), style: ctx.meta),
                  ],
                ),
              ),
            SizedBox(
              width: compact ? 44 : 76,
              child: PopupMenuButton<String>(
                tooltip: label('account'),
                onSelected: (k) {
                  if (k == 'logout') {
                    signOut(ctx);
                  } else {
                    navigate(k);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'settings',
                    child: Text(label('settings')),
                  ),
                  PopupMenuItem(value: 'logout', child: Text(label('logout'))),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Row(
                    children: [
                      avatar(me['name'], size: compact ? 32 : 38),
                      if (!compact) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.expand_more, size: 19),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget shell(BuildContext ctx) {
    if (state.isEmpty) return const SizedBox.shrink();
    final desktop =
        MediaQuery.sizeOf(ctx).width >= 1100 &&
        MediaQuery.sizeOf(ctx).height > 480;
    final home = page == 'home',
        form = ['grade', 'account', 'post', 'monthly'].contains(page);
    final compact = MediaQuery.sizeOf(ctx).width < 620;
    final gutter = compact
        ? 16.0
        : desktop
        ? 32.0
        : 24.0;
    final bottom = MediaQuery.paddingOf(ctx).bottom;
    final clearance = badgeExtent(ctx) + bottom + 26;
    final reserve =
        page == 'thread' || MediaQuery.viewInsetsOf(ctx).bottom > 0 || form;
    final content = KeyedSubtree(
      key: ValueKey(page),
      child: page == 'thread'
          ? conversation(ctx)
          : RefreshIndicator(
              onRefresh: refreshPage,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: home
                        ? 1060
                        : form
                        ? 840
                        : 1200,
                  ),
                  child: ListView(
                    key: home
                        ? PageStorageKey("home-${me['id']}")
                        : ValueKey('list-$page'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      gutter,
                      gutter,
                      gutter,
                      reserve ? gutter : clearance + 10,
                    ),
                    children: [
                      if (form)
                        Panel(
                          stackOf([
                            Row(
                              children: [
                                Glyph(
                                  icons[previous] ?? Icons.edit_note_rounded,
                                  0,
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Text(title, style: Ui.title)),
                              ],
                            ),
                            const Divider(),
                            ...body(ctx),
                          ], gap: 10),
                          padding: compact ? 16 : 24,
                        )
                      else
                        ...body(ctx),
                    ],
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
        key: workspaceKey,
        drawerEnableOpenDragGesture: !busy,
        endDrawerEnableOpenDragGesture: !busy,
        drawerEdgeDragWidth: 28,
        onDrawerChanged: (opened) => fx(opened ? 'open' : 'close'),
        onEndDrawerChanged: (opened) => fx(opened ? 'open' : 'close'),
        drawer: Drawer(
          width: min(324.0, MediaQuery.sizeOf(ctx).width * .9),
          child: Builder(builder: sidebar),
        ),
        endDrawer: Drawer(
          width: min(410.0, MediaQuery.sizeOf(ctx).width * .94),
          child: Builder(
            builder: (ctx) => SafeArea(
              child: Column(
                children: [
                  ListTile(
                    title: Text(label('alerts'), style: Ui.title),
                    trailing: IconButton(
                      tooltip: MaterialLocalizations.of(ctx).closeButtonTooltip,
                      onPressed: () =>
                          workspaceKey.currentState?.closeEndDrawer(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        stackOf([
                          ...notifications(ctx),
                          ...sideUpdates(ctx),
                        ], gap: 16),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ScrollHeader(
                page: page,
                reduced: reduced,
                header: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IgnorePointer(ignoring: busy, child: toolbar(ctx, desktop)),
                    SizedBox(
                      height: 2,
                      child: busy ? const LinearProgressIndicator() : null,
                    ),
                  ],
                ),
                content: Padding(
                  padding: EdgeInsets.only(bottom: reserve ? clearance : 0),
                  child: IgnorePointer(
                    ignoring: busy,
                    child: AnimatedSwitcher(
                      duration: reduced ? 60.ms : 410.ms,
                      reverseDuration: reduced ? Duration.zero : 150.ms,
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: reduced
                            ? child
                            : SlideTransition(
                                position:
                                    Tween(
                                      begin: Offset(
                                        0,
                                        child.key == const ValueKey('settings')
                                            ? .14
                                            : .055,
                                      ),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: a,
                                        curve: Curves.easeOutBack,
                                        reverseCurve: Curves.easeIn,
                                      ),
                                    ),
                                child: child,
                              ),
                      ),
                      child: content,
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: bottom + 12,
                child: Center(
                  child: enter(
                    GlassSettings(
                      key: const ValueKey('glass-settings'),
                      text: label('settings'),
                      onTap: busy ? null : settings,
                      selected: page == 'settings',
                      reduced: reduced,
                      solid: solidGlass,
                    ),
                    0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget loginView(BuildContext ctx) {
    final large = MediaQuery.sizeOf(ctx).width >= 960;
    final loginPanel = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Panel(
        stackOf([
          if (!large) Center(child: brandLogo(72)),
          Text(
            school,
            style: Ui.strong.copyWith(color: ctx.colors.primary),
            textAlign: large ? TextAlign.start : TextAlign.center,
          ),
          Text(
            tr('Welcome back', 'مرحباً بعودتك'),
            style: Ui.heading.copyWith(fontSize: 28),
          ),
          Text(
            tr(
              'Use the private code or QR card issued by your school.',
              'استخدم رمز الدخول الخاص أو بطاقة QR الصادرة من المدرسة.',
            ),
            style: ctx.meta.copyWith(fontSize: 15),
          ),
          if (offline)
            FilledButton(
              onPressed: busy ? null : () => run(restore),
              child: Text(label('retry')),
            )
          else ...[
            const SizedBox(height: 2),
            TextField(
              controller: code,
              textDirection: TextDirection.ltr,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              onSubmitted: login,
              decoration: InputDecoration(
                labelText: label('code'),
                prefixIcon: const Icon(Icons.key_rounded),
              ),
            ),
            FilledButton.icon(
              onPressed: busy ? null : () => login(code.text),
              label: Text(label('login')),
              icon: const Icon(Icons.arrow_forward_rounded),
              iconAlignment: IconAlignment.end,
            ),
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      final scan = await Navigator.push<String>(
                        ctx,
                        MaterialPageRoute(builder: (_) => Scanner(ar: ar)),
                      );
                      if (scan != null) {
                        fx('scan');
                        await login(scan);
                      }
                    },
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(tr('Scan QR code', 'مسح رمز QR')),
            ),
          ],
          if (busy) const LinearProgressIndicator(),
          if (problem.isNotEmpty)
            Text(problem, style: TextStyle(color: ctx.colors.error)),
          TextButton.icon(
            onPressed: () => update(() => prefs['lang'] = ar ? 'en' : 'ar'),
            icon: const Icon(Icons.language),
            label: Text(ar ? 'English' : 'العربية'),
          ),
        ]),
        padding: large ? 36 : 24,
      ),
    );
    return Scaffold(
      key: const ValueKey('login'),
      body: SafeArea(
        child: Row(
          children: [
            if (large)
              Expanded(
                child: Container(
                  color: blue,
                  child: Stack(
                    children: [
                      Align(
                        alignment: const Alignment(0, -.34),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset('assets/logo.png', width: 160),
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                school,
                                textAlign: TextAlign.center,
                                style: Ui.heading.copyWith(
                                  color: Colors.white,
                                  fontSize: 28,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: AspectRatio(
                          aspectRatio: 480 / 190,
                          child: CustomPaint(painter: Campus()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: enter(loginPanel, 0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void signOut(BuildContext ctx) => run(() async {
    if (await confirm(ctx, 'logout')) {
      await api.call('logout');
      await clear();
    }
  });
}

extension Preferences on SchoolState {
  List<Widget> preferences(BuildContext ctx) {
    Widget choices(String k, List<String> options) => stackOf([
      Text(label(k), style: Ui.strong),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final v in options)
            ChoiceChip(
              label: Text(
                v == 'ar'
                    ? 'العربية'
                    : v == 'en'
                    ? 'English'
                    : label(v),
              ),
              selected: (prefs[k] ?? options.first) == v,
              onSelected: (_) => savePref(k, v),
            ),
        ],
      ),
    ], gap: 6);
    Widget toggle(String k) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(k == 'messages' ? tr('Messages', 'الرسائل') : label(k)),
      value: prefs[k] ?? !['sound', 'haptic'].contains(k),
      onChanged: (v) => savePref(k, v),
    );
    return [
      flow([
        stackOf([
          Panel(
            stackOf([
              Row(
                children: [
                  avatar(me['name'], size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(me['name'], style: Ui.title),
                        Text(label(role), style: ctx.meta),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(),
              Text(school, style: Ui.strong),
              SelectableText(
                "${label('school_id')}   \u2066${me['school_id']}\u2069",
              ),
              if (student) Text(section(me['section_id'])),
              if (teacher)
                for (final a in rows('assignments'))
                  Text(
                    "${section(a['section_id'])} · ${name('subjects', a['subject_id'])}",
                  ),
              Row(
                children: [
                  const Glyph(Icons.verified_user_outlined, 1, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "${label('enrolled')} · ${date(me['enrolled'], time: true)}",
                      style: ctx.meta,
                    ),
                  ),
                ],
              ),
            ], gap: 10),
          ),
          Panel(
            stackOf([
              choices('lang', ['ar', 'en']),
              choices('theme', ['system', 'light', 'dark']),
              choices('motion', ['system', 'full', 'reduced']),
            ]),
          ),
        ]),
        stackOf([
          Panel(
            stackOf([
              heading(tr('Interaction', 'التفاعل')),
              toggle('sound'),
              if (prefs['sound'] == true)
                Volume(
                  value: (prefs['volume'] ?? .35).toDouble(),
                  title: tr('Effect volume', 'مستوى المؤثرات'),
                  save: (v) => savePref('volume', v),
                ),
              if (!kIsWeb) toggle('haptic'),
              const Divider(),
              const SizedBox(height: 6),
              heading(tr('In-app alerts', 'التنبيهات داخل التطبيق')),
              toggle('messages'),
              if (student) toggle('homework'),
              toggle('announcements'),
            ], gap: 4),
          ),
          Panel(
            stackOf([
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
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
              const Divider(),
              logout(ctx),
            ], gap: 4),
          ),
        ]),
      ], minWidth: 385),
    ];
  }
}
