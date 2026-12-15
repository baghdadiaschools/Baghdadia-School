part of 'main.dart';

extension AccountSecurity on SchoolState {
  Future<void> privacy(BuildContext ctx) => showDialog<void>(
    context: ctx,
    builder: (c) => AlertDialog(
      scrollable: true,
      title: Text(label('privacy')),
      content: Text(
        tr(
          'The school keeps identity, class, grades, attendance, posts, attachments and messages to run school services. Assigned staff can access the relevant records. Messages are stored on the server and shown to participants. Closing an account revokes access but keeps school records. Ask the school about correction, removal and retention.\n\nThis device stores session and preference data. Sign out on shared devices. QR scanning runs on this device. Security controls use network addresses and usage counts. Hosting providers may process connection logs. The web app can fetch missing fonts from Google. This app uses no advertising or analytics cookies.',
          'تحتفظ المدرسة ببيانات الهوية والصف والدرجات والحضور والمنشورات والمرفقات والرسائل لتقديم خدماتها. يطّلع الموظفون المكلّفون على السجلات المعنية. تُخزّن الرسائل على الخادم وتُعرض للمشاركين. يؤدي إغلاق الحساب إلى إيقاف الدخول مع الاحتفاظ بالسجلات المدرسية. راجع المدرسة للتصحيح أو الحذف أو معرفة مدة الاحتفاظ.\n\nيحفظ الجهاز بيانات الجلسة والتفضيلات. سجّل خروجك من الأجهزة المشتركة. يُمسح رمز QR على الجهاز. تستخدم وسائل الحماية عناوين الشبكة وعدد الطلبات. قد يعالج مزوّد الاستضافة سجلات الاتصال وقد يحمّل الموقع خطوطاً إضافية من Google. لا يستخدم التطبيق ملفات تعريف ارتباط للإعلانات أو التحليلات.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: Text(MaterialLocalizations.of(c).closeButtonLabel),
        ),
      ],
    ),
  );

  Future<String?> promptSecret({bool otp = false, String? uri}) async {
    final field = GlobalKey<FormState>();
    String value = '';
    return showDialog<String>(
      context: nav.currentState!.overlay!.context,
      builder: (c) {
        void submit() {
          if (field.currentState!.validate()) Navigator.pop(c, value.trim());
        }

        return AlertDialog(
          scrollable: true,
          title: Text(
            otp
                ? label('otpRequired')
                : tr('Confirm your login code', 'تأكيد رمز الدخول'),
          ),
          content: Form(
            key: field,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (uri != null) ...[
                  Text(
                    tr(
                      'Scan in an authenticator app within 10 minutes. Keep the setup key private. Other devices will be signed out.',
                      'امسح الرمز بتطبيق المصادقة خلال عشر دقائق. حافظ على سرية المفتاح. سيتم تسجيل الخروج من الأجهزة الأخرى.',
                    ),
                  ),
                  Center(
                    child: QrImageView(
                      data: uri,
                      size: 198,
                      padding: const EdgeInsets.all(16),
                      backgroundColor: Colors.white,
                      semanticsLabel: tr(
                        'Authenticator setup QR',
                        'رمز إعداد المصادقة',
                      ),
                    ),
                  ),
                  ExpansionTile(
                    title: Text(tr('Manual setup key', 'مفتاح الإعداد اليدوي')),
                    children: [
                      SelectableText(
                        Uri.parse(uri).queryParameters['secret']!,
                        textDirection: TextDirection.ltr,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  autofocus: uri == null,
                  obscureText: !otp,
                  enableSuggestions: false,
                  autocorrect: false,
                  textDirection: TextDirection.ltr,
                  keyboardType: otp
                      ? TextInputType.number
                      : TextInputType.visiblePassword,
                  decoration: InputDecoration(
                    labelText: otp
                        ? tr('Six-digit code', 'رمز من ستة أرقام')
                        : label('code'),
                    errorMaxLines: 4,
                  ),
                  onChanged: (v) => value = otp ? normalizeDigits(v) : v,
                  onFieldSubmitted: (_) => submit(),
                  validator: (_) => otp
                      ? !RegExp(r'^\d{6}$').hasMatch(value.trim())
                            ? label('otpRequired')
                            : null
                      : value.trim().isEmpty
                      ? label('invalid')
                      : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(label('cancel')),
            ),
            FilledButton(
              style: c.dark
                  ? FilledButton.styleFrom(backgroundColor: gold)
                  : null,
              onPressed: submit,
              child: Text(tr('Continue', 'متابعة')),
            ),
          ],
        );
      },
    );
  }

  String normalizeDigits(String s) => String.fromCharCodes(
    s.runes.map(
      (r) => r >= 0x660 && r <= 0x669
          ? r - 0x660 + 48
          : r >= 0x6f0 && r <= 0x6f9
          ? r - 0x6f0 + 48
          : r,
    ),
  );

  Future<void> changeFactor(bool enabled) => run(() async {
    final credential = await promptSecret();
    if (credential == null) return;
    String? uri;
    if (!enabled) {
      uri = (await api.call('mfaStart', {'code': credential}))['uri'];
    }
    if (!mounted || state.isEmpty) return;
    final token = await promptSecret(otp: true, uri: uri);
    if (token == null) return;
    await api.call(enabled ? 'mfaDisable' : 'mfaEnable', {
      'otp': token,
      if (enabled) 'code': credential,
    });
    await sync();
    fx('success');
    toast(label('saved'), ok: true);
  });

  List<Widget> securityRows(BuildContext ctx) {
    final enabled = me['mfa'] == true;
    return [
      if (admin && !guest)
        ListTile(
          leading: const Icon(PhosphorIconsBold.shieldCheck),
          title: Text(
            enabled
                ? tr('Turn off two-step sign-in', 'إيقاف التحقق بخطوتين')
                : tr('Set up two-step sign-in', 'إعداد التحقق بخطوتين'),
          ),
          subtitle: Text(
            tr(
              'Use an authenticator app. Changes sign out other devices.',
              'استخدم تطبيق المصادقة. التغيير يسجّل خروج الأجهزة الأخرى.',
            ),
          ),
          onTap: () => changeFactor(enabled),
        ),
      if (!guest)
        ListTile(
          leading: const Icon(PhosphorIconsBold.downloadSimple),
          title: Text(label('export')),
          onTap: () => run(() async {
            if (!await confirm(
              ctx,
              'export',
              tr(
                'Save your profile, results, attendance, sent messages and publications only on a private device.',
                'احفظ ملفك ودرجاتك وحضورك ورسائلك الصادرة ومنشوراتك على جهاز خاص فقط.',
              ),
            )) {
              return;
            }
            final data = await api.call('export');
            await download(
              'baghdadia.json',
              utf8.encode(const JsonEncoder.withIndent('  ').convert(data)),
            );
          }),
        ),
      ListTile(
        leading: const Icon(PhosphorIconsBold.info),
        title: Text(label('privacy')),
        onTap: () => privacy(ctx),
      ),
    ];
  }
}
