/// Converts a user-provided name (snake, kebab, camel or Pascal case) to
/// `snake_case`.
String toSnakeCase(String raw) {
  final normalized = raw.trim().replaceAll(RegExp(r'[\s\-]+'), '_');
  final withUnderscores = normalized.replaceAllMapped(
    RegExp(r'([a-z0-9])([A-Z])'),
    (m) => '${m[1]}_${m[2]}',
  );
  return withUnderscores
      .toLowerCase()
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
}

/// Converts a user-provided name to `PascalCase`.
String toPascalCase(String raw) {
  final parts = toSnakeCase(raw).split('_').where((p) => p.isNotEmpty);
  return parts.map((p) => p[0].toUpperCase() + p.substring(1)).join();
}

/// Converts a user-provided name to `camelCase`.
String toCamelCase(String raw) {
  final pascal = toPascalCase(raw);
  if (pascal.isEmpty) return pascal;
  return pascal[0].toLowerCase() + pascal.substring(1);
}

/// Whether [name] is a usable Dart package name.
bool isValidPackageName(String name) =>
    RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(name) &&
    !_reservedWords.contains(name);

const _reservedWords = {
  'abstract', 'as', 'assert', 'async', 'await', 'break', 'case', 'catch', //
  'class', 'const', 'continue', 'covariant', 'default', 'deferred', 'do',
  'dynamic', 'else', 'enum', 'export', 'extends', 'extension', 'external',
  'factory', 'false', 'final', 'finally', 'for', 'function', 'get', 'hide',
  'if', 'implements', 'import', 'in', 'interface', 'is', 'late', 'library',
  'mixin', 'new', 'null', 'of', 'on', 'operator', 'part', 'required',
  'rethrow', 'return', 'set', 'show', 'static', 'super', 'switch', 'sync',
  'this', 'throw', 'true', 'try', 'typedef', 'var', 'void', 'while', 'with',
  'yield', 'test', 'flutter',
};
