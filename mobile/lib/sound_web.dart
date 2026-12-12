import 'dart:js_interop';

@JS('schoolPlay')
external void webSound(String id, double volume);

@JS('matchMedia')
external JSObject _query(String condition);
extension type _Preference(JSObject _) implements JSObject {
  external bool get matches;
  external void addEventListener(String name, JSFunction listener);
  external void removeEventListener(String name, JSFunction listener);
}
final _transparency = _Preference(
  _query('(prefers-reduced-transparency: reduce), (forced-colors: active)'),
);

bool webSolid() => _transparency.matches;

void Function() watchWebTransparency(void Function() refresh) {
  final listener = ((JSObject _) => refresh()).toJS;
  _transparency.addEventListener('change', listener);
  return () => _transparency.removeEventListener('change', listener);
}
