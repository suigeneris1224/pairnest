import 'package:flutter/widgets.dart';

/// Every icon in the app, by meaning. Screens use these, never Phosphor or
/// Material directly, so the set can change in one place.
///
/// Glyphs are Phosphor Icons (MIT, assets/fonts/phosphor), bundled as fonts
/// rather than through phosphor_flutter, whose IconData subclass no longer
/// compiles now that IconData is final.
///
/// Regular is the default, Fill marks selected/active states and glyphs on
/// tinted badges, Bold is for small chevrons and controls.
abstract final class AppIcons {
  static const activity = IconData(0xe2f2, fontFamily: 'PhosphorRegular');
  static const activityFill = IconData(0xe2f2, fontFamily: 'PhosphorFill');
  static const add = IconData(0xe3d4, fontFamily: 'PhosphorBold');

  /// Archived / removed items.
  static const archive = IconData(0xe00c, fontFamily: 'PhosphorRegular');
  static const arrowDown = IconData(0xe03e, fontFamily: 'PhosphorBold');
  static const arrowRight = IconData(0xe06c, fontFamily: 'PhosphorBold');
  static const arrowUp = IconData(0xe08e, fontFamily: 'PhosphorBold');

  /// iOS-style back chevron.
  static const back = IconData(0xe138, fontFamily: 'PhosphorBold');
  static const bell = IconData(0xe0ce, fontFamily: 'PhosphorRegular');
  static const bellRinging = IconData(0xe5e8, fontFamily: 'PhosphorFill');

  /// Budgets.
  static const budget = IconData(0xe15a, fontFamily: 'PhosphorRegular');

  /// Date fields, month pill.
  static const calendar = IconData(0xe10a, fontFamily: 'PhosphorRegular');
  static const calendarMonth = IconData(0xe7b4, fontFamily: 'PhosphorRegular');
  static const camera = IconData(0xe10e, fontFamily: 'PhosphorRegular');
  static const cameraFill = IconData(0xe10e, fontFamily: 'PhosphorFill');
  static const cancel = IconData(0xe4f8, fontFamily: 'PhosphorRegular');

  /// Cash, paydays.
  static const cash = IconData(0xe588, fontFamily: 'PhosphorRegular');
  static const cashFill = IconData(0xe588, fontFamily: 'PhosphorFill');
  static const chart = IconData(0xe150, fontFamily: 'PhosphorRegular');

  /// Money Talks.
  static const chat = IconData(0xe168, fontFamily: 'PhosphorRegular');
  static const chatFill = IconData(0xe168, fontFamily: 'PhosphorFill');
  static const chats = IconData(0xe17c, fontFamily: 'PhosphorRegular');
  static const check = IconData(0xe184, fontFamily: 'PhosphorRegular');

  /// Selected state.
  static const checkFill = IconData(0xe184, fontFamily: 'PhosphorFill');
  static const chevronDown = IconData(0xe136, fontFamily: 'PhosphorBold');
  static const chevronLeft = IconData(0xe138, fontFamily: 'PhosphorBold');
  static const chevronRight = IconData(0xe13a, fontFamily: 'PhosphorBold');

  /// Unselected radio.
  static const circle = IconData(0xe18a, fontFamily: 'PhosphorRegular');
  static const close = IconData(0xe4f6, fontFamily: 'PhosphorBold');
  static const cloud = IconData(0xe1aa, fontFamily: 'PhosphorRegular');
  static const contactless = IconData(0xed42, fontFamily: 'PhosphorRegular');
  static const copy = IconData(0xe1ca, fontFamily: 'PhosphorRegular');
  static const dateRange = IconData(0xe108, fontFamily: 'PhosphorRegular');
  static const delete = IconData(0xe4a6, fontFamily: 'PhosphorRegular');
  static const devices = IconData(0xeba4, fontFamily: 'PhosphorRegular');
  static const edit = IconData(0xe3b4, fontFamily: 'PhosphorRegular');

  /// Life plans, goal deadlines.
  static const flagFill = IconData(0xe244, fontFamily: 'PhosphorFill');

  /// Category glyphs (Fill, on tinted circles).
  static const food = IconData(0xe262, fontFamily: 'PhosphorFill');
  static const goalBaby = IconData(0xe774, fontFamily: 'PhosphorFill');
  static const goalBusiness = IconData(0xe470, fontFamily: 'PhosphorFill');
  static const goalCar = IconData(0xe112, fontFamily: 'PhosphorFill');
  static const goalEducation = IconData(0xe62c, fontFamily: 'PhosphorFill');
  static const goalEmergency = IconData(0xe40c, fontFamily: 'PhosphorFill');
  static const goalHome = IconData(0xe2c4, fontFamily: 'PhosphorFill');
  static const goalPet = IconData(0xe648, fontFamily: 'PhosphorFill');
  static const goalRetire = IconData(0xe5b6, fontFamily: 'PhosphorFill');

  /// Goals.
  static const goals = IconData(0xe47c, fontFamily: 'PhosphorRegular');
  static const goalsFill = IconData(0xe47c, fontFamily: 'PhosphorFill');

  /// Goal glyphs: always Fill, they sit on gradient badges.
  static const goalTravel = IconData(0xe5d6, fontFamily: 'PhosphorFill');
  static const goalWedding = IconData(0xe1ec, fontFamily: 'PhosphorFill');
  static const health = IconData(0xe570, fontFamily: 'PhosphorFill');
  static const heart = IconData(0xe2a8, fontFamily: 'PhosphorRegular');
  static const heartFill = IconData(0xe2a8, fontFamily: 'PhosphorFill');
  static const hide = IconData(0xe224, fontFamily: 'PhosphorRegular');
  static const history = IconData(0xe1a0, fontFamily: 'PhosphorRegular');
  static const home = IconData(0xe2c2, fontFamily: 'PhosphorRegular');
  static const homeFill = IconData(0xe2c2, fontFamily: 'PhosphorFill');
  static const key = IconData(0xe2d6, fontFamily: 'PhosphorRegular');
  static const lock = IconData(0xe2fa, fontFamily: 'PhosphorRegular');
  static const lockFill = IconData(0xe2fa, fontFamily: 'PhosphorFill');

  /// Mark a payday received.
  static const markReceived = IconData(0xe712, fontFamily: 'PhosphorRegular');
  static const moneyIn = IconData(0xe040, fontFamily: 'PhosphorBold');
  static const moneyOut = IconData(0xe092, fontFamily: 'PhosphorBold');
  static const more = IconData(0xe1fe, fontFamily: 'PhosphorBold');

  /// Moving money between wallets.
  static const move = IconData(0xe0a0, fontFamily: 'PhosphorRegular');
  static const offline = IconData(0xe1b6, fontFamily: 'PhosphorRegular');
  static const palette = IconData(0xe6c8, fontFamily: 'PhosphorRegular');
  static const payCard = IconData(0xe1d2, fontFamily: 'PhosphorRegular');
  static const people = IconData(0xe4d6, fontFamily: 'PhosphorRegular');
  static const peopleFill = IconData(0xe4d6, fontFamily: 'PhosphorFill');
  static const phone = IconData(0xe1e0, fontFamily: 'PhosphorRegular');

  /// A new device signed in.
  static const phoneLock = IconData(0xe1e2, fontFamily: 'PhosphorRegular');
  static const phoneRemove = IconData(0xee46, fontFamily: 'PhosphorRegular');
  static const phoneSetup = IconData(0xe1e4, fontFamily: 'PhosphorRegular');
  static const photos = IconData(0xe836, fontFamily: 'PhosphorRegular');

  /// Plan kinds: a date night, a life plan.
  static const planDate = IconData(0xe2a8, fontFamily: 'PhosphorFill');
  static const planLife = IconData(0xe89c, fontFamily: 'PhosphorFill');

  /// Date & Life Planner.
  static const planner = IconData(0xe8b0, fontFamily: 'PhosphorRegular');
  static const radioOn = IconData(0xeb08, fontFamily: 'PhosphorFill');

  /// Bills, expenses.
  static const receiptFill = IconData(0xe3ec, fontFamily: 'PhosphorFill');
  static const savings = IconData(0xea04, fontFamily: 'PhosphorRegular');
  static const savingsFill = IconData(0xea04, fontFamily: 'PhosphorFill');
  static const search = IconData(0xe30c, fontFamily: 'PhosphorRegular');

  /// Settle up.
  static const settle = IconData(0xe582, fontFamily: 'PhosphorRegular');
  static const settleFill = IconData(0xe582, fontFamily: 'PhosphorFill');
  static const share = IconData(0xeaf0, fontFamily: 'PhosphorRegular');
  static const shopping = IconData(0xe416, fontFamily: 'PhosphorFill');
  static const show = IconData(0xe220, fontFamily: 'PhosphorRegular');

  /// Insights, recap.
  static const sparkle = IconData(0xe6a2, fontFamily: 'PhosphorRegular');
  static const starFill = IconData(0xe46a, fontFamily: 'PhosphorFill');
  static const swapVert = IconData(0xe098, fontFamily: 'PhosphorRegular');

  /// Top up a wallet.
  static const topUp = IconData(0xe5fa, fontFamily: 'PhosphorRegular');
  static const transport = IconData(0xe112, fontFamily: 'PhosphorFill');
  static const tune = IconData(0xe434, fontFamily: 'PhosphorRegular');
  static const unlockFill = IconData(0xe306, fontFamily: 'PhosphorFill');

  /// Wallets, balances.
  static const wallet = IconData(0xe68a, fontFamily: 'PhosphorRegular');
  static const walletFill = IconData(0xe68a, fontFamily: 'PhosphorFill');

  /// Withdraw cash.
  static const withdraw = IconData(0xe78e, fontFamily: 'PhosphorRegular');
}
