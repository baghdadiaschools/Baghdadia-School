import 'dart:io';
import 'package:baghdadia/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Flutter HTTP client with PostgreSQL and CSV export', () async {
    HttpOverrides.global = null;
    final api = Api()..device = 'a' * 64;
    final login = await api.call('login', {
      'code': Platform.environment['SCHOOL_TEST_CODE'],
    });
    api.token = login['session'];
    final s = await api.call('state');
    expect(s['me']['role'], 'admin');
    final other = Api()..device = 'b' * 64;
    other.token = (await other.call('login', {
      'code': Platform.environment['SCHOOL_TEST_CODE'],
    }))['session'];
    expect((await other.call('state'))['me']['id'], s['me']['id']);
    final day = s['tomorrow'];
    final records = (await api.call('history', {
      'from': day,
      'to': day,
      'status': 'late',
    }))['records'];
    final csv = attendanceCsv(
      records,
      (id) => s['sections'].firstWhere((a) => a['id'] == id)['name'],
    );
    expect(csv, contains('003,Sara,late,Principal'));
    for (final mode in ['system', 'light', 'dark']) {
      await api.call('prefs', {
        'prefs': {
          'lang': 'en',
          'theme': mode,
          'motion': 'reduced',
          'volume': 0.4,
          'sound': true,
        },
      });
      final next = Api()
        ..device = api.device
        ..token = api.token;
      final prefs = (await next.call('state'))['me']['prefs'];
      expect(prefs['theme'], mode);
      expect(prefs['lang'], 'en');
      expect(prefs['sound'], isTrue);
    }
    await api.call('logout');
    expect((await other.call('state'))['me']['id'], s['me']['id']);
    await other.call('logout');
  });
}
