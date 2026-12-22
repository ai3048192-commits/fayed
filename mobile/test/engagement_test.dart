import 'package:fayed/data/engagement_models.dart';
import 'package:fayed/state/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('app_config versions', () {
    test('compares numerically, not as text', () {
      expect(compareVersions('1.10.0', '1.9.3'), 1);
      expect(compareVersions('0.1.0', '0.1.0+1'), -1);
      expect(compareVersions('2', '2.0.0'), 0);
    });

    test('below min_version must update; force_update also blocks older than latest', () {
      expect(const AppConfig(minVersion: '0.2.0').mustUpdate('0.1.0'), isTrue);
      expect(const AppConfig(minVersion: '0.1.0').mustUpdate('0.1.0'), isFalse);
      expect(const AppConfig(latestVersion: '0.3.0').mustUpdate('0.1.0'), isFalse);
      expect(const AppConfig(latestVersion: '0.3.0').canUpdate('0.1.0'), isTrue);
      expect(const AppConfig(latestVersion: '0.3.0', forceUpdate: true).mustUpdate('0.1.0'), isTrue);
    });

    test('missing admin switches default to on', () {
      final c = AppConfig.fromRow(const {'app_name_ar': 'فايض'});
      expect(c.darkModeEnabled && c.largeTextEnabled && c.donationsEnabled, isTrue);
      expect(c.maintenanceMode, isFalse);
    });
  });

  test('handover receipt: QR payload and readable code', () {
    const h = Handover(requestId: 'r1', code: 'ABCDEF012345');
    expect(h.payload, 'fayed:handover:r1:ABCDEF012345');
    expect(h.displayCode, 'ABCD-EF01-2345');
  });

  test('expiry reminder: due window and donatable months', () {
    final now = DateTime.now();
    final soon = DateTime(now.year, now.month + 4);
    final r = ExpiryReminder(id: '1', medicineName: 'x', expiryYear: soon.year, expiryMonth: soon.month);
    expect(r.monthsLeft, 4);
    expect(r.due, isTrue);
    expect(r.stillDonatable, isTrue);
    final late = DateTime(now.year, now.month + 1);
    expect(ExpiryReminder(id: '2', medicineName: 'x', expiryYear: late.year, expiryMonth: late.month).stillDonatable, isFalse);
  });

  test('campaign progress is capped at 100%', () {
    expect(const Campaign(id: 'c', title: 't', targetBoxes: 10, boxesCollected: 25).progress, 1.0);
    expect(const Campaign(id: 'c', title: 't', targetBoxes: 10, boxesCollected: 5).progress, .5);
  });
}
