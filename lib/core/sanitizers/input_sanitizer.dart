class InputSanitizer {
  const InputSanitizer._();

  static final RegExp _controlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');
  static final RegExp _excessiveHorizontalSpace = RegExp(r'[ \t]{2,}');
  static final RegExp _blankLines = RegExp(r'\n{3,}');
  static final RegExp _dangerousProtocol =
      RegExp(r'javascript\s*(?:\:|\()', caseSensitive: false);
  static final RegExp _scriptTags =
      RegExp(r'<\s*/?\s*script\b[^>]*>', caseSensitive: false);
  static final RegExp _htmlTags = RegExp(r'<[^>]+>');

  static String sanitize(String input) {
    var value = input
        .replaceAll(_controlChars, '')
        .replaceAll(_scriptTags, '')
        .replaceAll(_dangerousProtocol, '')
        .replaceAll(_htmlTags, '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trim();

    value = value
        .split('\n')
        .map((line) => line.trim().replaceAll(_excessiveHorizontalSpace, ' '))
        .join('\n')
        .replaceAll(_blankLines, '\n\n')
        .trim();

    return value;
  }

  static bool containsBlockedPattern(String input) {
    return _dangerousProtocol.hasMatch(input) || _scriptTags.hasMatch(input);
  }
}
