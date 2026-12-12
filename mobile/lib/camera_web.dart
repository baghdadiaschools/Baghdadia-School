import 'dart:js_interop';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';

@JS('schoolQr.start')
external JSFunction _start(
  JSObject video,
  JSFunction onCode,
  JSFunction onError,
);
@JS('schoolQr.image')
external JSPromise<JSString?> _read(JSUint8Array bytes);

Future<String?> readQrImage(Uint8List bytes) async =>
    (await _read(bytes.toJS).toDart)?.toDart;

Widget webCamera(ValueChanged<String> onCode, ValueChanged<String> onError) =>
    _Preview(onCode, onError);

class _Preview extends StatefulWidget {
  const _Preview(this.onCode, this.onError);
  final ValueChanged<String> onCode, onError;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  JSFunction? stop;
  @override
  void dispose() {
    stop?.callAsFunction();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HtmlElementView.fromTagName(
    tagName: 'video',
    onElementCreated: (element) {
      if (!mounted) return;
      try {
        stop = _start(
          element as JSObject,
          ((JSString code) {
            if (mounted) widget.onCode(code.toDart);
          }).toJS,
          ((JSString reason) {
            if (mounted) widget.onError(reason.toDart);
          }).toJS,
        );
      } catch (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onError('reader');
        });
      }
    },
  );
}
