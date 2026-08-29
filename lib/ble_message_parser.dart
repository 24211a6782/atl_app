class BleMessageParser {
  static Map<String, dynamic>? parse(String message) {
    message = message.trim();

    if (message.isEmpty) {
      return null;
    }

    // ---------------------------------------------------------
    // MODE|2
    // ---------------------------------------------------------

    if (message.startsWith('MODE|')) {
      final parts = message.split('|');

      if (parts.length < 2) {
        return null;
      }

      final mode = int.tryParse(parts[1].trim());

      if (mode == null) {
        return null;
      }

      return {
        'type': 'MODE',
        'mode': mode,
      };
    }

    // ---------------------------------------------------------
    // START|2
    // ---------------------------------------------------------

    if (message.startsWith('START|')) {
      final parts = message.split('|');

      if (parts.length < 2) {
        return null;
      }

      final mode = int.tryParse(parts[1].trim());

      if (mode == null) {
        return null;
      }

      return {
        'type': 'START',
        'mode': mode,
      };
    }

    // ---------------------------------------------------------
    // LEVEL_SELECTION
    // ---------------------------------------------------------

    if (message == 'LEVEL_SELECTION') {
      return {
        'type': 'LEVEL_SELECTION',
      };
    }

    // ---------------------------------------------------------
    // PATTERN_SHOW
    //
    // PATTERN_SHOW|Mode:2|Pattern-no:1|Length:4|Pattern:8,2,3,2
    // ---------------------------------------------------------

    if (message.startsWith('PATTERN_SHOW|')) {
      final parts = message.split('|');

      if (parts.length < 5) {
        return null;
      }

      final mode = _extractInt(parts[1]);
      final patternNumber = _extractInt(parts[2]);
      final length = _extractInt(parts[3]);

      final patternText =
          parts[4].replaceFirst('Pattern:', '').trim();

      final pattern = patternText
          .split(',')
          .map((value) => int.tryParse(value.trim()))
          .whereType<int>()
          .toList();

      if (mode == null ||
          patternNumber == null ||
          length == null) {
        return null;
      }

      return {
        'type': 'PATTERN_SHOW',
        'mode': mode,
        'patternNumber': patternNumber,
        'length': length,
        'pattern': pattern,
      };
    }

    // ---------------------------------------------------------
    // BUTTON
    //
    // BUTTON|Mode:2|Button:5|Correct:1|ResponseTime:2473
    // ---------------------------------------------------------

    if (message.startsWith('BUTTON|')) {
      final parts = message.split('|');

      if (parts.length < 5) {
        return null;
      }

      final mode = _extractInt(parts[1]);
      final button = _extractInt(parts[2]);
      final correct = _extractInt(parts[3]);
      final responseTime = _extractInt(parts[4]);

      if (mode == null ||
          button == null ||
          correct == null ||
          responseTime == null) {
        return null;
      }

      return {
        'type': 'BUTTON',
        'mode': mode,
        'button': button,
        'correct': correct == 1,
        'responseTime': responseTime,
      };
    }

    // ---------------------------------------------------------
    // PATTERN PERFORMANCE
    //
    // PATTERN PERFORMANCE|
    // Mode: 2, Pattern: 5, Total Attempts: 4,
    // Correct Attempts: 4, Wrong Attempts: 0,
    // Accuracy: 100.0%, Completion Time: 11 seconds
    // ---------------------------------------------------------

    if (message.startsWith('PATTERN PERFORMANCE|')) {
      final data = _parsePerformanceMessage(message);

      if (data == null) {
        return null;
      }

      return {
        'type': 'PATTERN_PERFORMANCE',
        ...data,
      };
    }

    // ---------------------------------------------------------
    // LEVEL PERFORMANCE
    //
    // LEVEL PERFORMANCE|
    // Mode: 2, Total Patterns: 5, Total Attempts: 20,
    // Correct Attempts: 20, Wrong Attempts: 0,
    // Accuracy: 100.0%, Total Completion Time: 98 seconds
    // ---------------------------------------------------------

    if (message.startsWith('LEVEL PERFORMANCE|')) {
      final data = _parsePerformanceMessage(message);

      if (data == null) {
        return null;
      }

      return {
        'type': 'LEVEL_PERFORMANCE',
        ...data,
      };
    }

    // ---------------------------------------------------------
    // UNKNOWN MESSAGE
    // ---------------------------------------------------------

    return {
      'type': 'UNKNOWN',
      'raw': message,
    };
  }

  // ---------------------------------------------------------
  // EXTRACT INTEGER AFTER :
  // ---------------------------------------------------------

  static int? _extractInt(String value) {
    final index = value.indexOf(':');

    if (index == -1) {
      return int.tryParse(value.trim());
    }

    return int.tryParse(
      value.substring(index + 1).trim(),
    );
  }

  // ---------------------------------------------------------
  // PARSE PERFORMANCE MESSAGE
  // ---------------------------------------------------------

  static Map<String, dynamic>? _parsePerformanceMessage(
    String message,
  ) {
    final separatorIndex = message.indexOf('|');

    if (separatorIndex == -1) {
      return null;
    }

    final dataText =
        message.substring(separatorIndex + 1);

    final fields = <String, dynamic>{};

    for (final field in dataText.split(',')) {
      final separator = field.indexOf(':');

      if (separator == -1) {
        continue;
      }

      final key = field
          .substring(0, separator)
          .trim();

      var value = field
          .substring(separator + 1)
          .trim();

      // Remove units
      value = value
          .replaceAll('%', '')
          .replaceAll('seconds', '')
          .trim();

      final number = num.tryParse(value);

      fields[key] = number ?? value;
    }

    return fields;
  }
}