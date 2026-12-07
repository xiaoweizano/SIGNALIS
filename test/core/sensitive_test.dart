import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/core/sensitive.dart';

void main() {
  test('redacts OpenAI, GitHub and Bearer tokens', () {
    expect(
      Sensitive.redact('key=sk-abcdefghijklmnopqrstuvwx'),
      isNot(contains('sk-abcdefghijklmnopqrstuvwx')),
    );
    expect(
      Sensitive.redact('token ghp_abcdefghijklmnopqrstuvwx1234'),
      isNot(contains('ghp_abcdefghijklmnopqrstuvwx1234')),
    );
    expect(
      Sensitive.redact('Authorization: Bearer abcdefghijklmnopqrstuvwxyz'),
      isNot(contains('abcdefghijklmnopqrstuvwxyz')),
    );
  });

  test('leaves normal text untouched', () {
    const String text = '端侧多模态推理进入 3B 参数时代';
    expect(Sensitive.redact(text), text);
  });

  test('scrubs Windows and POSIX home paths', () {
    expect(
      Sensitive.scrubPaths(r'C:\Users\alice\AppData\Roaming\SIGNALIS\a.json'),
      isNot(contains('alice')),
    );
    expect(
      Sensitive.scrubPaths('/home/bob/.local/share/signalis/a.json'),
      isNot(contains('bob')),
    );
  });

  test('safe combines redaction and path scrubbing', () {
    final String input =
        r'failed with sk-abcdefghijklmnopqrstuvwx at C:\Users\x\AppData\Roaming\SIGNALIS\a.json';
    final String output = Sensitive.safe(input);
    expect(output, isNot(contains('sk-abcdefghijklmnopqrstuvwx')));
    expect(output, isNot(contains(r'\Users\x')));
  });

  test('redaction handles real-world error text', () {
    final String error =
        'HTTP 401: {"error":"invalid api key sk-proj-abcdefghijklmnopqrstuv"}';
    expect(
      Sensitive.safe(error),
      isNot(contains('sk-proj-abcdefghijklmnopqrstuv')),
    );
  });
}
