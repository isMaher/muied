/// Wraps [s] in a left-to-right isolate (LRI ... PDI) so phone numbers
/// such as "+966 5x" keep their order inside Arabic text.
String ltrIsolate(String s) => s.isEmpty ? s : '\u2066$s\u2069';
