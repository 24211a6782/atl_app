// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:atl_app/ble_message_parser.dart';

void main() {
  test('parses a mode message', () {
    expect(BleMessageParser.parse('MODE|2'), {
      'type': 'MODE',
      'mode': 2,
    });
  });

  test('parses button response fields', () {
    expect(
      BleMessageParser.parse(
        'BUTTON|Mode:2|Button:5|Correct:1|ResponseTime:2473',
      ),
      {
        'type': 'BUTTON',
        'mode': 2,
        'button': 5,
        'correct': true,
        'responseTime': 2473,
      },
    );
  });

  test('parses level performance and strips units', () {
    expect(
      BleMessageParser.parse(
        'LEVEL PERFORMANCE|Mode: 2, Total Patterns: 5, '
        'Total Attempts: 20, Correct Attempts: 18, '
        'Wrong Attempts: 2, Accuracy: 90.0%, '
        'Total Completion Time: 98 seconds',
      ),
      {
        'type': 'LEVEL_PERFORMANCE',
        'Mode': 2,
        'Total Patterns': 5,
        'Total Attempts': 20,
        'Correct Attempts': 18,
        'Wrong Attempts': 2,
        'Accuracy': 90.0,
        'Total Completion Time': 98,
      },
    );
  });
}
