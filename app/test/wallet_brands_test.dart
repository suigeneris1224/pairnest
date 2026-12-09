import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairnest/core/theme/app_theme.dart';
import 'package:pairnest/core/theme/palettes.dart';
import 'package:pairnest/core/widgets/bank_card.dart';
import 'package:pairnest/core/widgets/nest_ui.dart';
import 'package:pairnest/core/widgets/wallet_brands.dart';
import 'package:pairnest/data/models.dart';

/// Must match the backend's Wallet::PROVIDERS.
const serverProviders = [
  'gcash', 'maya', 'grabpay', 'shopeepay', 'coins', 'palawanpay', 'lazadawallet', 'diskartech', //
  'maribank', 'gotyme', 'tonik', 'uno', 'cimb', 'uniondigital', 'ofbank', 'mayabank', 'komo',
  'atome', 'billease', 'homecredit', 'ggives', 'spaylater', 'sloan', 'lazpaylater', 'tiktokpaylater',
  'bpi', 'bdo', 'metrobank', 'unionbank', 'securitybank', 'landbank', 'pnb', 'rcbc', 'chinabank', 'eastwest', 'psbank', 'aub',
  'maybank', 'hsbc', 'dbp', 'bankcom', 'sterling', 'pbcom', 'bdonetwork',
  'cash', 'other',
];

void main() {
  test('every provider the server accepts has a brand, and nothing more', () {
    expect(walletBrands.map((b) => b.key), unorderedEquals(serverProviders));
    expect(brandOf('nope').key, 'other');
  });

  test('SeaBank is now MariBank', () {
    expect(brandOf('seabank').key, 'maribank');
    expect(walletBrands.where((b) => b.name.contains('SeaBank')), isEmpty);
  });

  test('every logo a brand points to is bundled', () {
    for (final b in walletBrands) {
      final logo = b.logo;
      if (logo != null) expect(File(logo).existsSync(), isTrue, reason: '${b.name}: $logo');
    }
    expect(brandOf('gcash').logo, isNotNull);
    expect(brandOf('cash').logo, isNull);
  });

  test('pay-later brands start as credit, in their own group', () {
    for (final key in ['atome', 'billease', 'homecredit', 'ggives', 'spaylater', 'sloan', 'lazpaylater', 'tiktokpaylater']) {
      expect(brandOf(key).group, 'Pay later');
      expect(brandOf(key).kind, 'credit');
    }
    expect(walletGroups, contains('Pay later'));
    for (final b in walletBrands) {
      expect(walletGroups, contains(b.group), reason: b.name);
    }
  });

  testWidgets('every brand card draws without overflow', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (final b in walletBrands) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(paletteById('sage'), brandFonts: false),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  WalletCard(
                    title: b.name,
                    holder: 'ALEX & SAM',
                    number: '0001',
                    colors: b.colors,
                    accent: b.accent,
                    face: b.face,
                    logo: b.logo,
                    child: const Text('₱12,500'),
                  ),
                  BrandBadge(b),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: b.name);
    }
  });

  test('white text stays readable on every brand card', () {
    for (final b in walletBrands) {
      expect(contrastRatio(Colors.white, b.base), greaterThanOrEqualTo(4.5), reason: '${b.name} base');
      expect(contrastRatio(Colors.white, b.dark), greaterThanOrEqualTo(4.5), reason: '${b.name} dark');
    }
  });

  test('badges are short', () {
    for (final b in walletBrands) {
      expect(b.badge.length, inInclusiveRange(1, 3), reason: b.name);
    }
    expect(brandOf('securitybank').badge, 'SB');
  });

  test('balance labels: owed on credit cards, private for a partner', () {
    Wallet w(String kind, double? balance) => Wallet(id: 1, name: 'W', kind: kind, balance: balance);
    expect(walletBalanceText(w('ewallet', 4200)), '₱4,200');
    expect(walletBalanceText(w('debit', -50)), '-₱50');
    expect(walletBalanceText(w('credit', -6300)), '₱6,300 owed');
    expect(walletBalanceText(w('credit', 0)), 'Nothing owed');
    expect(walletBalanceText(w('credit', 120)), '₱120 credit');
    expect(walletBalanceText(w('debit', null)), 'Balance private');
    expect(walletBalanceText(w('ewallet', 4200), hide: true), '₱••••');
    expect(walletBalanceText(w('credit', -6300), hide: true), '₱•••• owed');
  });
}
