/// Safe offline arithmetic expression evaluator for the Quick-Add amount input.
/// Supports `+`, `-`, `*`, `/`, decimals, parentheses, and unary `+`/`-`.
double? evaluateAmountExpression(String raw) {
  final cleaned = raw.replaceAll(',', '').replaceAll(' ', '').trim();
  if (cleaned.isEmpty) return null;
  final parser = _ExprParser(cleaned);
  final value = parser.parse();
  if (value == null || !value.isFinite) return null;
  return (value * 100).roundToDouble() / 100;
}

class _ExprParser {
  _ExprParser(this.input);

  final String input;
  int _pos = 0;

  double? parse() {
    try {
      final result = _parseExpression();
      if (_pos != input.length) return null;
      return result;
    } catch (_) {
      return null;
    }
  }

  double _parseExpression() {
    var value = _parseTerm();
    while (_pos < input.length) {
      final ch = input[_pos];
      if (ch == '+') {
        _pos++;
        value += _parseTerm();
      } else if (ch == '-') {
        _pos++;
        value -= _parseTerm();
      } else {
        break;
      }
    }
    return value;
  }

  double _parseTerm() {
    var value = _parseFactor();
    while (_pos < input.length) {
      final ch = input[_pos];
      if (ch == '*' || ch == '×') {
        _pos++;
        value *= _parseFactor();
      } else if (ch == '/' || ch == '÷') {
        _pos++;
        final denom = _parseFactor();
        if (denom == 0) throw StateError('division by zero');
        value /= denom;
      } else {
        break;
      }
    }
    return value;
  }

  double _parseFactor() {
    if (_pos >= input.length) throw StateError('unexpected end');
    final ch = input[_pos];
    if (ch == '+') {
      _pos++;
      return _parseFactor();
    }
    if (ch == '-') {
      _pos++;
      return -_parseFactor();
    }
    if (ch == '(') {
      _pos++;
      final value = _parseExpression();
      if (_pos >= input.length || input[_pos] != ')') {
        throw StateError('missing )');
      }
      _pos++;
      return value;
    }
    final start = _pos;
    var hasDot = false;
    while (_pos < input.length) {
      final c = input[_pos];
      final isDigit = c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
      if (isDigit) {
        _pos++;
      } else if (c == '.' && !hasDot) {
        hasDot = true;
        _pos++;
      } else {
        break;
      }
    }
    if (start == _pos) throw StateError('expected number');
    return double.parse(input.substring(start, _pos));
  }
}
