import 'package:flutter_test/flutter_test.dart';
import 'package:portscan/core/port_parser.dart';

void main() {
  group('PortParser.parse', () {
    test('parses a simple list', () {
      expect(PortParser.parse('22,80,443'), <int>[22, 80, 443]);
    });

    test('sorts and removes duplicates', () {
      expect(PortParser.parse('443,80,22,80'), <int>[22, 80, 443]);
    });

    test('expands ranges', () {
      expect(PortParser.parse('8000-8003'), <int>[8000, 8001, 8002, 8003]);
    });

    test('parses mixed expressions', () {
      expect(PortParser.parse('8000-8002,8080,443,443'), <int>[
        443,
        8000,
        8001,
        8002,
        8080,
      ]);
    });

    test('accepts full width commas and whitespace', () {
      expect(PortParser.parse(' 22， 80 、443 '), <int>[22, 80, 443]);
    });

    test('accepts the whole port space', () {
      final ports = PortParser.parse('1-65535');
      expect(ports.length, 65535);
      expect(ports.first, 1);
      expect(ports.last, 65535);
    });

    test('rejects empty input', () {
      expect(() => PortParser.parse(''), throwsA(isA<PortParseException>()));
    });

    test('rejects out of range ports', () {
      expect(() => PortParser.parse('0'), throwsA(isA<PortParseException>()));
      expect(
        () => PortParser.parse('65536'),
        throwsA(isA<PortParseException>()),
      );
      expect(
        () => PortParser.parse('1-70000'),
        throwsA(isA<PortParseException>()),
      );
    });

    test('rejects reversed ranges', () {
      expect(
        () => PortParser.parse('100-50'),
        throwsA(isA<PortParseException>()),
      );
      expect(
        () => PortParser.parse('1--2'),
        throwsA(isA<PortParseException>()),
      );
    });

    test('rejects non numeric parts', () {
      expect(() => PortParser.parse('abc'), throwsA(isA<PortParseException>()));
      expect(
        () => PortParser.parse('22,http'),
        throwsA(isA<PortParseException>()),
      );
    });

    test('tryParse returns null instead of throwing', () {
      expect(PortParser.tryParse('22,80'), <int>[22, 80]);
      expect(PortParser.tryParse('nope'), isNull);
    });
  });
}
