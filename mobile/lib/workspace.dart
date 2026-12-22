part of 'main.dart';

extension Workspace on SchoolState {
  String get messageKey => admin
      ? 'send'
      : student
      ? 'messages'
      : 'students';
  int get unread => rows('counts').fold<int>(0, (n, c) => n + (c['n'] as int));
  String get createUser => tr('Create account', 'إنشاء حساب');
  String get newPost => tr('Create announcement', 'إنشاء إعلان');
  String get title => switch (page) {
    'home' => school,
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
  Widget blank(String text, [IconData icon = PhosphorIconsBold.tray]) =>
      Builder(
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
      final color = current
          ? (ctx.dark ? gold : ctx.colors.primary)
          : ctx.colors.onSurfaceVariant;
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
          child: Magnetic(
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
                  onTap: busy ? null : () => select(k),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      5,
                      12,
                      12,
                      12,
                    ),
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
                                ? PhosphorIconsBold.squaresFour
                                : k == 'news'
                                ? PhosphorIconsBold.newspaper
                                : icons[k],
                            size: 21,
                            color: ctx.dark && !current
                                ? Night.accent(k).line
                                : color,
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
        ),
      );
    }

    return Material(
      type: MaterialType.transparency,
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
                  Magnetic(
                    child: IconButton(
                      tooltip: MaterialLocalizations.of(ctx).closeButtonTooltip,
                      icon: const Icon(PhosphorIconsBold.x),
                      onPressed: () => workspaceKey.currentState?.closeDrawer(),
                    ),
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
              item('settings'),
              logout(ctx),
            ],
          ),
        ),
      ),
    );
  }

  Widget guestBar(BuildContext ctx) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 8),
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Text(tr('Guest · Read only', 'ضيف · للعرض فقط'), style: ctx.meta),
        for (final view in ['student', 'teacher', 'admin'])
          ChoiceChip(
            key: ValueKey('guest-$view'),
            selected: role == view,
            showCheckmark: false,
            selectedColor: gold,
            label: Text(
              label(view),
              style: role == view ? const TextStyle(color: navy) : null,
            ),
            onSelected: busy ? null : (_) => switchGuest(view),
          ),
      ],
    ),
  );

  Widget toolbar(BuildContext ctx, bool desktop) {
    final compact = MediaQuery.sizeOf(ctx).width < 620 || ctx.bigText;
    final pending = alertsCount;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: desktop ? 28 : 6,
        vertical: desktop ? 12 : 6,
      ),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 48,
            child: Builder(
              builder: (sc) => Magnetic(
                child: IconButton(
                  tooltip: MaterialLocalizations.of(sc).openAppDrawerTooltip,
                  icon: const Icon(PhosphorIconsBold.list),
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    Scaffold.of(sc).openDrawer();
                  },
                ),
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
              child: Magnetic(child: BackButton(onPressed: back)),
            ),
          Expanded(
            child: page == 'home'
                ? (compact
                      ? const SizedBox.shrink()
                      : Text(school, style: Ui.title))
                : Text(title, style: compact ? Ui.strong : Ui.heading),
          ),
          if (!compact)
            Magnetic(
              child: IconButton(
                tooltip: tr('Refresh', 'تحديث'),
                onPressed: refreshPage,
                icon: const Icon(PhosphorIconsBold.arrowClockwise, size: 21),
              ),
            ),
          SizedBox.square(
            dimension: 48,
            child: Magnetic(
              child: IconButton(
                tooltip: tr(
                  'Notifications and updates',
                  'التنبيهات والمستجدات',
                ),
                key: const ValueKey('show-alerts'),
                icon: badge(pending, const Icon(PhosphorIconsBold.bell)),
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  workspaceKey.currentState?.openEndDrawer();
                },
              ),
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
            child: Magnetic(
              child: PopupMenuButton<String>(
                key: const ValueKey('profile-menu'),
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
                        const Icon(PhosphorIconsBold.caretDown, size: 19),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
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
    final reserve = page == 'thread' || MediaQuery.viewInsetsOf(ctx).bottom > 0;
    final route = page;
    final floatInset = bottom + 12;
    final pillHeight = badgeExtent(ctx);
    final isDark = switch (prefs['theme']) {
      'dark' => true,
      'light' => false,
      _ => MediaQuery.platformBrightnessOf(ctx) == Brightness.dark,
    };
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
                  child: CustomScrollView(
                    clipBehavior: home ? Clip.none : Clip.hardEdge,
                    key: home
                        ? PageStorageKey("home-${me['id']}")
                        : ValueKey('list-$page'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          gutter,
                          gutter,
                          reserve ? gutter : 24,
                        ),
                        sliver: SliverList.list(
                          children: [
                            if (form)
                              Panel(
                                stackOf([
                                  Row(
                                    children: [
                                      Glyph(
                                        icons[previous] ??
                                            PhosphorIconsBold.notePencil,
                                        0,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(title, style: Ui.title),
                                      ),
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
                      if (!reserve)
                        SliverLayoutBuilder(
                          builder: (footer, constraints) {
                            // A departing route can still lay out during the crossfade.
                            if (route == page) {
                              dock.align(
                                Scrollable.of(footer).position,
                                constraints.remainingPaintExtent -
                                    pillHeight -
                                    floatInset,
                              );
                            }
                            return SliverToBoxAdapter(
                              child: SizedBox(
                                key: const ValueKey('pill-dock'),
                                height: pillHeight + floatInset + 44,
                              ),
                            );
                          },
                        ),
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
          backgroundColor: ctx.colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Ui.corner),
            side: BorderSide(color: ctx.frame, width: 2),
          ),
          elevation: 0,
          child: Builder(builder: sidebar),
        ),
        endDrawer: Drawer(
          width: min(410.0, MediaQuery.sizeOf(ctx).width * .94),
          backgroundColor: ctx.colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Ui.corner),
            side: BorderSide(color: ctx.frame, width: 2),
          ),
          elevation: 0,
          child: Builder(
            builder: (ctx) => SafeArea(
              child: Column(
                children: [
                  ListTile(
                    title: Text(label('alerts'), style: Ui.title),
                    trailing: Magnetic(
                      child: IconButton(
                        tooltip: MaterialLocalizations.of(
                          ctx,
                        ).closeButtonTooltip,
                        onPressed: () =>
                            workspaceKey.currentState?.closeEndDrawer(),
                        icon: const Icon(PhosphorIconsBold.x),
                      ),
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
        body: ColoredBox(
          color: Theme.of(ctx).scaffoldBackgroundColor,
          child: SafeArea(
            bottom: false,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: ScrollHeader(
                    page: '$role-$page',
                    reduced: reduced,
                    header: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IgnorePointer(
                          ignoring: busy,
                          child: toolbar(ctx, desktop),
                        ),
                        if (guest && !reserve) guestBar(ctx),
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
                                          begin: const Offset(0, .055),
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
                ),
                Flow(
                  delegate: PillPosition(dock, floatInset, reserve),
                  children: [
                    SettingsPill(
                      dock: reserve ? null : dock,
                      arabic: ar,
                      dark: isDark,
                      themeHint: isDark
                          ? tr(
                              'Switch to light mode',
                              'التبديل إلى الوضع الفاتح',
                            )
                          : tr(
                              'Switch to dark mode',
                              'التبديل إلى الوضع الداكن',
                            ),
                      switchLanguage: busy && !savingPrefs
                          ? null
                          : () {
                              fx('tap');
                              savePref('lang', ar ? 'en' : 'ar');
                            },
                      switchTheme: busy && !savingPrefs
                          ? null
                          : () {
                              fx('tap');
                              savePref('theme', isDark ? 'light' : 'dark');
                            },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget loginView(BuildContext ctx) {
    final large = MediaQuery.sizeOf(ctx).width >= 960;
    final loginPanel = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: FramedPanel(
        stackOf([
          if (!large) Center(child: brandLogo(72, useOriginal: true)),
          Text(
            school,
            style: Ui.strong.copyWith(color: ctx.colors.primary),
            textAlign: large ? TextAlign.start : TextAlign.center,
          ),
          Semantics(
            header: true,
            child: Text(
              tr('Welcome back', 'مرحباً بعودتك'),
              style: Ui.heading.copyWith(fontSize: 28),
            ),
          ),
          Text(
            tr(
              'Use the private code or QR card issued by your school.',
              'استخدم رمز الدخول الخاص أو بطاقة QR الصادرة من المدرسة.',
            ),
            style: ctx.meta.copyWith(fontSize: 15),
          ),
          if (offline)
            PrimaryButton(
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
                prefixIcon: const Icon(PhosphorIconsBold.key),
              ),
            ),
            PrimaryButton.icon(
              onPressed: busy ? null : () => login(code.text),
              label: Text(label('login')),
              icon: const Icon(PhosphorIconsBold.arrowRight),
              iconAlignment: IconAlignment.end,
            ),
            Magnetic(
              child: OutlinedButton.icon(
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
                icon: const Icon(PhosphorIconsBold.qrCode),
                label: Text(tr('Scan QR code', 'مسح رمز QR')),
              ),
            ),
            Magnetic(
              child: TextButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        String? value;
                        await run(() async {
                          try {
                            value = await pickQrImage();
                          } catch (_) {
                            throw 'qrImage';
                          }
                        });
                        if (mounted && value != null) {
                          fx('scan');
                          await login(value!);
                        }
                      },
                icon: const Icon(PhosphorIconsBold.downloadSimple),
                label: Text(imageHint(ar)),
              ),
            ),
          ],
          if (busy) const LinearProgressIndicator(),
          if (problem.isNotEmpty)
            Semantics(
              liveRegion: true,
              child: Text(problem, style: TextStyle(color: ctx.colors.error)),
            ),
          Magnetic(
            child: TextButton.icon(
              onPressed: () => update(() => loginArabic = !loginArabic),
              icon: const Icon(PhosphorIconsBold.translate),
              label: Text(ar ? 'English' : 'العربية'),
            ),
          ),
          TextButton(
            onPressed: () => privacy(ctx),
            child: Text(label('privacy')),
          ),
        ]),
        padding: large ? 36 : 24,
      ),
    );
    return Scaffold(
      key: const ValueKey('login'),
      body: ColoredBox(
        color: Theme.of(ctx).scaffoldBackgroundColor,
        child: SafeArea(
          child: Row(
            children: [
              if (large)
                Expanded(
                  child: Container(
                    color: ctx.dark ? Night.surface : startupBlue,
                    child: Stack(
                      children: [
                        Align(
                          alignment: const Alignment(0, -.34),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (ctx.dark)
                                brandLogo(160, useOriginal: true)
                              else
                                Image.asset(
                                  'assets/intro-logo.png',
                                  width: 160,
                                  excludeFromSemantics: true,
                                ),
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
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: AspectRatio(
                            aspectRatio: 480 / 190,
                            child: CustomPaint(
                              painter: Campus(night: ctx.dark),
                            ),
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
                    // The page already fades in over the held emblem.
                    child: loginPanel,
                  ),
                ),
              ),
            ],
          ),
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
  Future<void> settings() async {
    final ctx = workspaceKey.currentContext;
    if (busy || settingsOpen || ctx == null || state.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    settingsOpen = true;
    fx('open');
    try {
      await showModalBottomSheet<void>(
        context: ctx,
        isScrollControlled: true,
        useSafeArea: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        barrierColor: ctx.dark ? Colors.black54 : const Color(0x50071634),
        constraints: const BoxConstraints(maxWidth: 840),
        sheetAnimationStyle: reduced
            ? AnimationStyle.noAnimation
            : AnimationStyle(duration: Ui.page, reverseDuration: Ui.shift),
        builder: (ctx) => ListenableBuilder(
          listenable: settingsRevision,
          builder: (c, _) =>
              state.isEmpty ? const SizedBox.shrink() : settingsSheet(c),
        ),
      );
    } finally {
      settingsOpen = false;
      if (mounted && state.isNotEmpty) fx('close');
    }
  }

  Widget settingsSheet(BuildContext ctx) {
    final inset = MediaQuery.viewInsetsOf(ctx).bottom;
    final padding = MediaQuery.paddingOf(ctx).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(10, 8, 10, max(10.0, padding) + inset),
      child: FractionallySizedBox(
        heightFactor: .91,
        alignment: Alignment.bottomCenter,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: reduced ? 1.0 : .965, end: 1.0),
          duration: reduced ? Duration.zero : Ui.page,
          curve: Curves.easeOutBack,
          builder: (_, scale, child) => Transform.scale(
            scale: scale,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
          child: TactileSurface(
            color: Theme.of(ctx).scaffoldBackgroundColor,
            child: Column(
              key: const ValueKey('preferences-sheet'),
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ctx.colors.outlineVariant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(22, 6, 12, 8),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsBold.gearSix,
                        color: ctx.colors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(label('settings'), style: Ui.title)),
                      Magnetic(
                        child: IconButton(
                          key: const ValueKey('close-settings'),
                          onPressed: () => Navigator.pop(ctx),
                          tooltip: MaterialLocalizations.of(
                            ctx,
                          ).closeButtonTooltip,
                          icon: const Icon(PhosphorIconsBold.x, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 2,
                  child: busy ? const LinearProgressIndicator() : null,
                ),
                Expanded(
                  child: IgnorePointer(
                    ignoring: busy,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                      children: [
                        if (problem.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                problem,
                                style: TextStyle(color: ctx.colors.error),
                              ),
                            ),
                          ),
                        ...preferences(ctx),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> preferences(BuildContext ctx) {
    Widget choices(String k, List<String> options) => stackOf([
      Text(label(k), style: Ui.strong),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (final v in options)
            Magnetic(
              child: ChoiceChip(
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
            ),
        ],
      ),
    ], gap: 6);
    Widget toggle(String k) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(k == 'messages' ? tr('Messages', 'الرسائل') : label(k)),
      value: k == 'sound' ? soundEnabled : (prefs[k] ?? k != 'haptic'),
      onChanged: (v) => savePref(k, v),
    );
    return [
      flow([
        stackOf([
          Panel(
            padding: 16,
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
                  const Glyph(PhosphorIconsBold.shieldCheck, 1, size: 34),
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
            padding: 16,
            stackOf([
              choices('lang', ['ar', 'en']),
              choices('theme', ['system', 'light', 'dark']),
              choices('motion', ['system', 'full', 'reduced']),
            ]),
          ),
        ]),
        stackOf([
          Panel(
            padding: 16,
            stackOf([
              heading(tr('Interaction', 'التفاعل')),
              toggle('sound'),
              if (soundEnabled)
                Volume(
                  value: effectVolume,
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
            padding: 16,
            stackOf([
              ...securityRows(ctx),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(tr('Help', 'المساعدة')),
                children: [
                  Text(
                    tr(
                      'Pull down to refresh. Use the same code or QR on any number of devices. Sign out on each shared device. Keep your code private.',
                      'اسحب للأسفل للتحديث. استخدم رمز الدخول نفسه أو رمز QR على أي عدد من الأجهزة. سجّل الخروج من كل جهاز مشترك وحافظ على سرية رمزك.',
                    ),
                  ),
                ],
              ),
              ExpansionTile(
                key: const ValueKey('about-app'),
                tilePadding: EdgeInsets.zero,
                title: Text(tr('About the app', 'حول التطبيق')),
                childrenPadding: const EdgeInsets.only(bottom: 16),
                children: [
                  brandLogo(56, useOriginal: true),
                  const SizedBox(height: 12),
                  Text(school, style: Ui.strong, textAlign: TextAlign.center),
                  Text(tr('Version 1.0.2', 'الإصدار 1.0.2'), style: ctx.meta),
                  const SizedBox(height: 16),
                  Text(
                    tr(
                      'An app Built by Yousif Mustafa Faek',
                      'تطبيق من تطوير يوسف مصطفى فائق',
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    '07721604061',
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: Ui.strong.copyWith(color: ctx.colors.primary),
                  ),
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
