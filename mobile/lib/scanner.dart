part of 'main.dart';

// Include legacy bootstrap credentials as well as generated and custom codes.
// Reject unrelated URLs and barcode data before consuming a login attempt.
bool isSchoolQr(String? value) =>
    value != null && RegExp(r'^[A-Za-z0-9_-]{16,100}$').hasMatch(value);

Future<String?> pickQrImage() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.image,
    withData: kIsWeb,
  );
  if (result == null) return null;
  final file = result.files.single;
  if (file.size > 12 * 1024 * 1024) throw 'image';
  String? value;
  if (kIsWeb) {
    value = await readQrImage(file.bytes!).timeout(18.seconds);
  } else {
    final controller = MobileScannerController(autoStart: false);
    try {
      final capture = await controller.analyzeImage(
        file.path!,
        formats: [BarcodeFormat.qrCode],
      );
      value = capture?.barcodes
          .map((b) => b.rawValue)
          .where(isSchoolQr)
          .firstOrNull;
    } finally {
      await controller.dispose();
    }
  }
  if (!isSchoolQr(value)) throw 'image';
  return value;
}

String imageHint(bool ar) => ar ? 'اختيار صورة الرمز' : 'Choose QR image';
String imageProblem(bool ar) => ar
    ? 'تعذّرت قراءة الرمز. اختر صورة واضحة للبطاقة كاملة بحجم أقل من ١٢ ميغابايت أو أدخل رمز الدخول يدوياً.'
    : 'Could not read a login QR. Choose a clear image of the full card under 12 MB or enter its code manually.';

class Scanner extends StatefulWidget {
  final bool ar;
  const Scanner({super.key, required this.ar});
  @override
  State<Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<Scanner> {
  final camera = kIsWeb
      ? null
      : MobileScannerController(
          formats: const [BarcodeFormat.qrCode],
          facing: CameraFacing.back,
        );
  bool read = false, picking = false;
  String? error, hint;
  bool get ar => widget.ar;

  @override
  void dispose() {
    camera?.dispose();
    super.dispose();
  }

  void accept(String value) {
    if (!mounted ||
        read ||
        picking ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    if (!isSchoolQr(value)) {
      if (hint == null) setState(() => hint = imageProblem(ar));
      return;
    }
    read = true;
    Navigator.pop(context, value);
  }

  Future<void> photo() async {
    if (picking || read) return;
    setState(() {
      picking = true;
      hint = null;
    });
    try {
      final value = await pickQrImage();
      if (!mounted) return;
      setState(() => picking = false);
      if (value != null) accept(value);
    } catch (_) {
      if (mounted) {
        setState(() {
          picking = false;
          hint = imageProblem(ar);
        });
      }
    }
  }

  Widget failure(String kind) => Center(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              kind == 'reader'
                  ? (ar
                        ? 'تعذّر تشغيل قارئ الرمز. أعد المحاولة أو أدخل الرمز يدوياً.'
                        : 'QR reader unavailable. Retry or enter the code manually.')
                  : (ar
                        ? 'اسمح للموقع باستخدام الكاميرا أو اختر صورة الرمز.'
                        : 'Allow camera access for this site or choose a QR image.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            if (kIsWeb)
              Magnetic(
                child: TextButton(
                  onPressed: () => setState(() => error = null),
                  child: Text(
                    ar ? 'إعادة المحاولة' : 'Retry',
                    style: const TextStyle(color: gold),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(ar ? 'مسح رمز الدخول' : 'Scan login QR')),
    backgroundColor: context.dark ? Night.canvas : navy,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (ctx, b) {
          final side = min(
            520.0,
            min(b.maxWidth - 32, max(176.0, b.maxHeight - 234)),
          );
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    Text(
                      hint ??
                          (ar
                              ? 'ضع الرمز كاملاً مع الحواف البيضاء داخل الإطار. حرّك الهاتف للخلف قليلاً حتى تتضح الصورة.'
                              : 'Keep the whole QR and white border in view. Move back slightly until it looks sharp.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: hint == null ? Colors.white : gold,
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox.square(
                      dimension: side,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: error != null
                            ? failure(error!)
                            : kIsWeb
                            ? webCamera(accept, (kind) {
                                if (mounted && !read) {
                                  setState(() => error = kind);
                                }
                              })
                            : MobileScanner(
                                controller: camera,
                                errorBuilder: (ctx, e) => failure('camera'),
                                onDetect: (capture) {
                                  for (final b in capture.barcodes) {
                                    if (b.rawValue != null) accept(b.rawValue!);
                                  }
                                },
                              ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    PrimaryButton.icon(
                      onPressed: picking ? null : photo,
                      icon: picking
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(PhosphorIconsBold.qrCode),
                      label: Text(imageHint(ar)),
                    ),
                    const SizedBox(height: 10),
                    Magnetic(
                      child: TextButton.icon(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(PhosphorIconsBold.keyboard),
                        label: Text(
                          ar ? 'إدخال الرمز يدوياً' : 'Enter code manually',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
