import 'dart:js_interop';

@JS('schoolPlay')
external void webSound(String id, double volume);

@JS('matchMedia')
external JSObject _query(String condition);
extension type _Preference(JSObject _) implements JSObject {
  external bool get matches;
}
bool webSolid() => _Preference(
  _query('(prefers-reduced-transparency: reduce), (forced-colors: active)'),
).matches;
