import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/features/ai_apps/data/agent_endpoint.dart';

void main() {
  test('takes the resource of the metadata', () {
    expect(
      endpointOf({'resource': 'https://schplitt.example/mcp'}),
      Uri.parse('https://schplitt.example/mcp'),
    );
  });

  test('refuses anything else', () {
    for (final metadata in [
      null,
      'https://schplitt.example/mcp',
      <String, Object?>{},
      {'resource': 42},
      {'resource': 'not a url'},
      {'resource': 'javascript:alert(1)'},
    ]) {
      expect(endpointOf(metadata), isNull, reason: '$metadata');
    }
  });
}
