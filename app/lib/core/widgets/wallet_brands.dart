import 'package:flutter/material.dart';

/// How a brand's card face is painted, after the real card.
enum CardFace {
  /// Light to dark across the card.
  gradient,

  /// A thin band along the top in the brand's second colour (BDO's yellow).
  stripe,

  /// Near-black with a neon glow and edge in the brand colour (Maya, Atome).
  ink,

  /// Two tones split on a diagonal, the second colour in the corner (GoTyme).
  duo,
}

/// Turns the bundled brand logos on or off. They're the brands' own
/// trademarks (see assets/brands/SOURCES.md); with this off, badges show
/// initials instead.
const showBrandLogos = true;

/// A local bank, e-wallet or pay-later app: its name, card colours and logo.
/// Each base and dark colour keeps white text readable (4.5:1 or more).
class WalletBrand {
  const WalletBrand(
    this.key,
    this.name,
    this.group,
    this.kind,
    this.light,
    this.base,
    this.dark, {
    this.accent,
    this.short,
    this.face = CardFace.gradient,
    this.logoKey,
    this.hasLogo = true,
  });

  final String key;
  final String name;

  /// E-wallets, Digital banks, Pay later, Banks or Other, for the editor's grid.
  final String group;

  /// The kind a new wallet of this brand starts as.
  final String kind;
  final Color light;
  final Color base;
  final Color dark;

  /// The brand's second colour: the stripe, glow or corner of [face].
  final Color? accent;

  /// Up to 3 letters for the badge when there's no logo.
  final String? short;

  final CardFace face;

  /// Another brand whose logo this one shares (GGives uses GCash's).
  final String? logoKey;
  final bool hasLogo;

  List<Color> get colors => [light, base, dark];

  /// The bundled logo, or null when there's none (or logos are off).
  String? get logo => showBrandLogos && hasLogo ? 'assets/brands/${logoKey ?? key}.png' : null;

  String get badge {
    if (short != null) return short!;
    final words = name.split(RegExp(r'[\s.]+')).where((w) => w.isNotEmpty).toList();
    return words.length > 1 ? words.take(2).map((w) => w[0]).join().toUpperCase() : name.substring(0, name.length.clamp(0, 2));
  }
}

const walletGroups = ['E-wallets', 'Digital banks', 'Pay later', 'Banks', 'Other'];

/// Colours follow each brand's current card and app (see SOURCES.md).
const walletBrands = <WalletBrand>[
  // E-wallets
  WalletBrand('gcash', 'GCash', 'E-wallets', 'ewallet', Color(0xFF2A8BFF), Color(0xFF0061D5), Color(0xFF003F94), short: 'G'),
  WalletBrand(
    'maya',
    'Maya',
    'E-wallets',
    'ewallet',
    Color(0xFF1C2421),
    Color(0xFF0B0F0D),
    Color(0xFF000000),
    accent: Color(0xFF31F9A4),
    face: CardFace.ink,
    short: 'M',
  ),
  WalletBrand('grabpay', 'GrabPay', 'E-wallets', 'ewallet', Color(0xFF00B14F), Color(0xFF00803A), Color(0xFF004D23)),
  WalletBrand(
    'shopeepay',
    'ShopeePay',
    'E-wallets',
    'ewallet',
    Color(0xFFF26B4A),
    Color(0xFFC7361A),
    Color(0xFF8F2410),
    short: 'SP',
    logoKey: 'shopee',
  ),
  WalletBrand('coins', 'Coins.ph', 'E-wallets', 'ewallet', Color(0xFF3D6DF5), Color(0xFF1446C8), Color(0xFF0B2A80), short: 'C'),
  WalletBrand(
    'palawanpay',
    'PalawanPay',
    'E-wallets',
    'ewallet',
    Color(0xFF1E8A4A),
    Color(0xFF116B35),
    Color(0xFF0A4221),
    accent: Color(0xFFF2C94C),
    face: CardFace.stripe,
    short: 'PP',
  ),
  WalletBrand(
    'lazadawallet',
    'Lazada Wallet',
    'E-wallets',
    'ewallet',
    Color(0xFFF5317F),
    Color(0xFFB3135A),
    Color(0xFF0F136D),
    short: 'LZ',
    logoKey: 'lazada',
  ),
  WalletBrand(
    'diskartech',
    'DiskarTech',
    'E-wallets',
    'ewallet',
    Color(0xFF19B5A5),
    Color(0xFF00756B),
    Color(0xFF00443E),
    accent: Color(0xFFFDB913),
    face: CardFace.stripe,
    short: 'DT',
  ),
  // Digital banks
  WalletBrand(
    'maribank',
    'MariBank',
    'Digital banks',
    'debit',
    Color(0xFFEE6B1E),
    Color(0xFFC2410C),
    Color(0xFF7A2706),
    accent: Color(0xFF3B82F6),
    face: CardFace.duo,
    short: 'MB',
  ),
  WalletBrand(
    'gotyme',
    'GoTyme',
    'Digital banks',
    'debit',
    Color(0xFF0E5A66),
    Color(0xFF0A3D4A),
    Color(0xFF041F26),
    accent: Color(0xFF07E0F8),
    face: CardFace.duo,
    short: 'GT',
  ),
  WalletBrand('tonik', 'Tonik', 'Digital banks', 'debit', Color(0xFF8F75FF), Color(0xFF5B3FD9), Color(0xFF34106E), short: 'T'),
  WalletBrand(
    'uno',
    'UNO',
    'Digital banks',
    'debit',
    Color(0xFF2A2433),
    Color(0xFF191919),
    Color(0xFF000000),
    accent: Color(0xFFC04CFD),
    face: CardFace.ink,
    short: 'U',
  ),
  WalletBrand('cimb', 'CIMB', 'Digital banks', 'debit', Color(0xFFE5343B), Color(0xFFB3141A), Color(0xFF6E0A0E), short: 'C'),
  WalletBrand(
    'uniondigital',
    'UnionDigital',
    'Digital banks',
    'debit',
    Color(0xFF6C52A1),
    Color(0xFF443170),
    Color(0xFF241A40),
    short: 'UD',
  ),
  WalletBrand(
    'ofbank',
    'OFBank',
    'Digital banks',
    'debit',
    Color(0xFF3150D8),
    Color(0xFF1232C1),
    Color(0xFF0A1E78),
    accent: Color(0xFFFDC34F),
    face: CardFace.stripe,
    short: 'OF',
  ),
  WalletBrand(
    'mayabank',
    'Maya Bank',
    'Digital banks',
    'bank',
    Color(0xFF1C2421),
    Color(0xFF0B0F0D),
    Color(0xFF000000),
    accent: Color(0xFF31F9A4),
    face: CardFace.duo,
    short: 'MB',
    logoKey: 'maya',
  ),
  WalletBrand('komo', 'Komo', 'Digital banks', 'debit', Color(0xFFAB1F63), Color(0xFF8A265A), Color(0xFF4A1430), short: 'K'),
  // Pay later
  WalletBrand(
    'atome',
    'Atome',
    'Pay later',
    'credit',
    Color(0xFF1F1F1A),
    Color(0xFF0E0E0B),
    Color(0xFF000000),
    accent: Color(0xFFF0FF5F),
    face: CardFace.ink,
    short: 'A',
  ),
  WalletBrand('billease', 'BillEase', 'Pay later', 'credit', Color(0xFF588AF9), Color(0xFF3157C8), Color(0xFF1E2F78), short: 'BE'),
  WalletBrand('homecredit', 'Home Credit', 'Pay later', 'credit', Color(0xFFE21E35), Color(0xFFB5121F), Color(0xFF6E0A12), short: 'HC'),
  WalletBrand(
    'ggives',
    'GGives',
    'Pay later',
    'credit',
    Color(0xFF1D72FB),
    Color(0xFF0B3FA8),
    Color(0xFF06215C),
    accent: Color(0xFF7EE0FF),
    face: CardFace.duo,
    short: 'GG',
    logoKey: 'gcash',
  ),
  // Shopee's two credit lines: SPayLater for checkout, SLoan for cash.
  WalletBrand(
    'spaylater',
    'SPayLater',
    'Pay later',
    'credit',
    Color(0xFFF26B4A),
    Color(0xFFC7361A),
    Color(0xFF8F2410),
    accent: Color(0xFFFFC2AE),
    face: CardFace.duo,
    short: 'SPL',
    logoKey: 'shopee',
  ),
  WalletBrand(
    'sloan',
    'SLoan',
    'Pay later',
    'credit',
    Color(0xFFE2582F),
    Color(0xFFA8361A),
    Color(0xFF6E1F0C),
    accent: Color(0xFFFFD27A),
    face: CardFace.stripe,
    short: 'SL',
    logoKey: 'shopee',
  ),
  // Lazada's pink-to-blue.
  WalletBrand(
    'lazpaylater',
    'LazPayLater',
    'Pay later',
    'credit',
    Color(0xFFF5317F),
    Color(0xFFB3135A),
    Color(0xFF0F136D),
    accent: Color(0xFF3D4BF2),
    face: CardFace.duo,
    short: 'LPL',
    logoKey: 'lazada',
  ),
  // TikTok's black with its cyan and pink glow.
  WalletBrand(
    'tiktokpaylater',
    'TikTok PayLater',
    'Pay later',
    'credit',
    Color(0xFF1C1C22),
    Color(0xFF0E0E12),
    Color(0xFF000000),
    accent: Color(0xFF25F4EE),
    face: CardFace.ink,
    short: 'TT',
    logoKey: 'tiktok',
  ),
  // Banks
  WalletBrand('bpi', 'BPI', 'Banks', 'debit', Color(0xFFEA4444), Color(0xFFA3141A), Color(0xFF5E0A0E)),
  WalletBrand(
    'bdo',
    'BDO',
    'Banks',
    'debit',
    Color(0xFF1D4FC4),
    Color(0xFF0033A0),
    Color(0xFF001E5E),
    accent: Color(0xFFFDB913),
    face: CardFace.stripe,
  ),
  WalletBrand('metrobank', 'Metrobank', 'Banks', 'debit', Color(0xFF5B74D0), Color(0xFF3A4AA8), Color(0xFF2A1F6E), short: 'MB'),
  WalletBrand('unionbank', 'UnionBank', 'Banks', 'debit', Color(0xFFFC690D), Color(0xFFB04E00), Color(0xFF6B2F00), short: 'UB'),
  WalletBrand(
    'securitybank',
    'Security Bank',
    'Banks',
    'debit',
    Color(0xFF3E5170),
    Color(0xFF314057),
    Color(0xFF1D2636),
    accent: Color(0xFF6AAB80),
    face: CardFace.stripe,
  ),
  WalletBrand(
    'landbank',
    'Landbank',
    'Banks',
    'debit',
    Color(0xFF16A34A),
    Color(0xFF00753A),
    Color(0xFF00421F),
    accent: Color(0xFFF5C518),
    face: CardFace.stripe,
    short: 'LB',
  ),
  WalletBrand(
    'pnb',
    'PNB',
    'Banks',
    'debit',
    Color(0xFF3D4C92),
    Color(0xFF313D77),
    Color(0xFF1B2347),
    accent: Color(0xFFD7262D),
    face: CardFace.stripe,
  ),
  WalletBrand('rcbc', 'RCBC', 'Banks', 'debit', Color(0xFF1488D1), Color(0xFF0E6AA8), Color(0xFF0A4C7A), short: 'RC'),
  WalletBrand('chinabank', 'Chinabank', 'Banks', 'debit', Color(0xFFF23B3B), Color(0xFFC40A0A), Color(0xFF6B0817), short: 'CB'),
  WalletBrand(
    'eastwest',
    'EastWest',
    'Banks',
    'debit',
    Color(0xFF940D85),
    Color(0xFF671E8D),
    Color(0xFF3A0F52),
    accent: Color(0xFFE1E49C),
    face: CardFace.stripe,
    short: 'EW',
  ),
  WalletBrand('psbank', 'PSBank', 'Banks', 'debit', Color(0xFFE43125), Color(0xFFB72814), Color(0xFF6E180C), short: 'PS'),
  WalletBrand(
    'aub',
    'AUB',
    'Banks',
    'debit',
    Color(0xFFD62726),
    Color(0xFFA60D12),
    Color(0xFF5E070A),
    accent: Color(0xFFDAB752),
    face: CardFace.stripe,
  ),
  WalletBrand(
    'maybank',
    'Maybank',
    'Banks',
    'debit',
    Color(0xFF3D3000),
    Color(0xFF2F2500),
    Color(0xFF1A1400),
    accent: Color(0xFFFFC600),
    face: CardFace.ink,
    short: 'MY',
  ),
  WalletBrand(
    'hsbc',
    'HSBC',
    'Banks',
    'debit',
    Color(0xFFE4202C),
    Color(0xFFB0000B),
    Color(0xFF600006),
    accent: Color(0xFFFFFFFF),
    face: CardFace.duo,
  ),
  WalletBrand(
    'dbp',
    'DBP',
    'Banks',
    'debit',
    Color(0xFF2D6BC9),
    Color(0xFF0D47A1),
    Color(0xFF062A61),
    accent: Color(0xFFF5C518),
    face: CardFace.stripe,
    hasLogo: false,
  ),
  WalletBrand(
    'bankcom',
    'Bank of Commerce',
    'Banks',
    'debit',
    Color(0xFF2B2B8A),
    Color(0xFF1A1A6E),
    Color(0xFF000040),
    accent: Color(0xFFEAC83F),
    face: CardFace.stripe,
    short: 'BC',
  ),
  WalletBrand(
    'sterling',
    'Sterling Bank',
    'Banks',
    'debit',
    Color(0xFF49668A),
    Color(0xFF222D42),
    Color(0xFF141B29),
    accent: Color(0xFFF5C84A),
    face: CardFace.stripe,
    short: 'SB',
  ),
  WalletBrand('pbcom', 'PBCOM', 'Banks', 'debit', Color(0xFF6E7273), Color(0xFF4A4D4E), Color(0xFF2A2C2D), short: 'PB'),
  WalletBrand(
    'bdonetwork',
    'BDO Network',
    'Banks',
    'debit',
    Color(0xFF1D4FC4),
    Color(0xFF0033A0),
    Color(0xFF001E5E),
    accent: Color(0xFFFDB913),
    face: CardFace.stripe,
    short: 'BN',
    hasLogo: false,
  ),
  // Other
  WalletBrand('cash', 'Cash', 'Other', 'cash', Color(0xFFB08A5B), Color(0xFF7A5C3A), Color(0xFF4A3622), short: '₱', hasLogo: false),
  WalletBrand('other', 'Other', 'Other', 'debit', Color(0xFF64748B), Color(0xFF475569), Color(0xFF283240), short: '•', hasLogo: false),
];

final _byKey = {for (final b in walletBrands) b.key: b};

/// Old keys still found in saved data: SeaBank is now MariBank.
const _renamed = {'seabank': 'maribank'};

WalletBrand brandOf(String key) => _byKey[_renamed[key] ?? key] ?? _byKey['other']!;

const walletKinds = {'debit': 'Debit', 'credit': 'Credit', 'ewallet': 'E-wallet', 'bank': 'Savings', 'cash': 'Cash'};

/// WCAG contrast ratio between two colours.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}
