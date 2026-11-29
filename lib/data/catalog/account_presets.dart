import '../../domain/entities/account.dart';

/// A recognizable starting point for a new account. Presets only pre-fill
/// the editor (name, kind, icon, color); the saved account is a plain,
/// fully editable record. Colors approximate the providers' identities but
/// no logos or trademarks are bundled. No preset implies an integration:
/// all balances are tracked manually (PHASE_02_MARKET_RESEARCH).
class AccountPreset {
  const AccountPreset({
    required this.id,
    required this.kind,
    required this.nameAr,
    required this.nameEn,
    required this.iconKey,
    required this.colorValue,
  });

  final String id;
  final AccountKind kind;
  final String nameAr;
  final String nameEn;
  final String iconKey;
  final int colorValue;

  String nameFor(String localeCode) => localeCode == 'en' ? nameEn : nameAr;
}

/// Ordered by everyday relevance in Egypt (NTRA H1 2026 wallet shares).
const accountPresets = <AccountPreset>[
  AccountPreset(
    id: 'cash',
    kind: AccountKind.cash,
    nameAr: 'كاش',
    nameEn: 'Cash',
    iconKey: 'payments',
    colorValue: 0xFF2A9D8F,
  ),
  AccountPreset(
    id: 'vodafone_cash',
    kind: AccountKind.mobileWallet,
    nameAr: 'فودافون كاش',
    nameEn: 'Vodafone Cash',
    iconKey: 'phone_android',
    colorValue: 0xFFC62828,
  ),
  AccountPreset(
    id: 'instapay',
    kind: AccountKind.bank,
    nameAr: 'إنستاباي',
    nameEn: 'InstaPay',
    iconKey: 'bolt',
    colorValue: 0xFF5E35B1,
  ),
  AccountPreset(
    id: 'etisalat_cash',
    kind: AccountKind.mobileWallet,
    nameAr: 'e& كاش',
    nameEn: 'e& Cash',
    iconKey: 'phone_android',
    colorValue: 0xFF2E7D32,
  ),
  AccountPreset(
    id: 'orange_cash',
    kind: AccountKind.mobileWallet,
    nameAr: 'أورنج كاش',
    nameEn: 'Orange Cash',
    iconKey: 'phone_android',
    colorValue: 0xFFE65100,
  ),
  AccountPreset(
    id: 'we_pay',
    kind: AccountKind.mobileWallet,
    nameAr: 'وي باي',
    nameEn: 'WE Pay',
    iconKey: 'phone_android',
    colorValue: 0xFF6A1B9A,
  ),
  AccountPreset(
    id: 'bank',
    kind: AccountKind.bank,
    nameAr: 'حساب بنكي',
    nameEn: 'Bank account',
    iconKey: 'account_balance',
    colorValue: 0xFF1565C0,
  ),
  AccountPreset(
    id: 'meeza',
    kind: AccountKind.debitCard,
    nameAr: 'كارت ميزة',
    nameEn: 'Meeza card',
    iconKey: 'credit_card',
    colorValue: 0xFF00838F,
  ),
  AccountPreset(
    id: 'credit_card',
    kind: AccountKind.creditCard,
    nameAr: 'كريدت كارد',
    nameEn: 'Credit card',
    iconKey: 'credit_card',
    colorValue: 0xFF37474F,
  ),
  AccountPreset(
    id: 'savings',
    kind: AccountKind.savings,
    nameAr: 'حساب توفير',
    nameEn: 'Savings',
    iconKey: 'savings',
    colorValue: 0xFF6D4C41,
  ),
];

AccountPreset? accountPresetById(String? id) {
  for (final preset in accountPresets) {
    if (preset.id == id) {
      return preset;
    }
  }
  return null;
}

/// The accounts that replace the schema ≤ 4 wallets (DECISIONS D-026).
const legacyWalletPresets = <String, String>{
  LegacyAccountIds.cash: 'cash',
  LegacyAccountIds.instaPay: 'instapay',
  LegacyAccountIds.vodafoneCash: 'vodafone_cash',
};
