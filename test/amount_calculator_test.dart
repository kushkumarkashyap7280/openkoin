import 'package:flutter_test/flutter_test.dart';
import 'package:openkoin/domain/amount_calculator.dart';

void main() {
  test('evaluates addition, subtraction, multiplication, division & decimals', () {
    expect(evaluateAmountExpression('120+45'), 165);
    expect(evaluateAmountExpression('120+45*2'), 210);
    expect(evaluateAmountExpression('(120+45)*2'), 330);
    expect(evaluateAmountExpression('100/4+12.5'), 37.5);
    expect(evaluateAmountExpression('1,200 + 300'), 1500);
  });

  test('returns null on invalid expressions or division by zero', () {
    expect(evaluateAmountExpression(''), isNull);
    expect(evaluateAmountExpression('100/0'), isNull);
    expect(evaluateAmountExpression('abc'), isNull);
    expect(evaluateAmountExpression('(10+5'), isNull);
  });
}
