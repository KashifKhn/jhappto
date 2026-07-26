import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Currency and typical delivery-order cost for a country.
///
/// [avgOrder] is a rough local price for one delivery meal — it drives the
/// "estimated saved" figure, so it is deliberately conservative.
class Money {
  final String code;
  final String symbol;
  final double avgOrder;

  /// Whether the symbol is written before the amount ($8) or after (8 zł).
  final bool symbolLeads;

  const Money({
    required this.code,
    required this.symbol,
    required this.avgOrder,
    this.symbolLeads = true,
  });

  /// Whole units only — nobody needs cents on a running total.
  String format(double amount) {
    final n = _grouped(amount.round());
    return symbolLeads ? '$symbol$n' : '$n $symbol';
  }

  /// Used for the "avg order cost" tile, where the decimal matters.
  String formatPrecise(double amount) {
    // Minor units are meaningless for the high-denomination currencies here.
    final n = avgOrder >= 500
        ? _grouped(amount.round())
        : amount.toStringAsFixed(2);
    return symbolLeads ? '$symbol$n' : '$n $symbol';
  }

  static String _grouped(int value) {
    final digits = value.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buf.write(',');
      }
      buf.write(digits[i]);
    }
    return '${value < 0 ? '-' : ''}$buf';
  }
}

class CurrencyService {
  static const _ch = MethodChannel('dev.kashifkhan.jhappto/permissions');
  static const _keyCountry = 'jhappto_country_code';

  static const fallback = Money(code: 'USD', symbol: '\$', avgOrder: 8);

  /// Country code -> local currency and a typical delivery-order price.
  /// Offline by design: no exchange-rate lookup, no network call ever.
  static const _byCountry = <String, Money>{
    // South Asia
    'PK': Money(code: 'PKR', symbol: 'Rs ', avgOrder: 1200),
    'IN': Money(code: 'INR', symbol: '₹', avgOrder: 350),
    'BD': Money(code: 'BDT', symbol: '৳', avgOrder: 400),
    'LK': Money(code: 'LKR', symbol: 'Rs ', avgOrder: 1500),
    'NP': Money(code: 'NPR', symbol: 'Rs ', avgOrder: 600),
    // Middle East
    'AE': Money(code: 'AED', symbol: 'AED ', avgOrder: 35),
    'SA': Money(code: 'SAR', symbol: 'SAR ', avgOrder: 40),
    'KW': Money(code: 'KWD', symbol: 'KD ', avgOrder: 3),
    'QA': Money(code: 'QAR', symbol: 'QR ', avgOrder: 40),
    'BH': Money(code: 'BHD', symbol: 'BD ', avgOrder: 3),
    'OM': Money(code: 'OMR', symbol: 'OMR ', avgOrder: 4),
    'JO': Money(code: 'JOD', symbol: 'JD ', avgOrder: 7),
    'EG': Money(code: 'EGP', symbol: 'E£', avgOrder: 250),
    'TR': Money(code: 'TRY', symbol: '₺', avgOrder: 300),
    // Europe
    'GB': Money(code: 'GBP', symbol: '£', avgOrder: 12),
    'IE': Money(code: 'EUR', symbol: '€', avgOrder: 14),
    'DE': Money(code: 'EUR', symbol: '€', avgOrder: 13),
    'FR': Money(code: 'EUR', symbol: '€', avgOrder: 14),
    'ES': Money(code: 'EUR', symbol: '€', avgOrder: 12),
    'IT': Money(code: 'EUR', symbol: '€', avgOrder: 12),
    'NL': Money(code: 'EUR', symbol: '€', avgOrder: 14),
    'BE': Money(code: 'EUR', symbol: '€', avgOrder: 14),
    'PT': Money(code: 'EUR', symbol: '€', avgOrder: 11),
    'AT': Money(code: 'EUR', symbol: '€', avgOrder: 13),
    'GR': Money(code: 'EUR', symbol: '€', avgOrder: 10),
    'PL': Money(code: 'PLN', symbol: 'zł', avgOrder: 45, symbolLeads: false),
    'SE': Money(code: 'SEK', symbol: 'kr', avgOrder: 130, symbolLeads: false),
    'NO': Money(code: 'NOK', symbol: 'kr', avgOrder: 180, symbolLeads: false),
    'DK': Money(code: 'DKK', symbol: 'kr', avgOrder: 95, symbolLeads: false),
    'CH': Money(code: 'CHF', symbol: 'CHF ', avgOrder: 22),
    'CZ': Money(code: 'CZK', symbol: 'Kč', avgOrder: 250, symbolLeads: false),
    'RO': Money(code: 'RON', symbol: 'lei', avgOrder: 45, symbolLeads: false),
    'UA': Money(code: 'UAH', symbol: '₴', avgOrder: 300),
    'RU': Money(code: 'RUB', symbol: '₽', avgOrder: 700),
    // Americas
    'US': fallback,
    'CA': Money(code: 'CAD', symbol: 'C\$', avgOrder: 18),
    'MX': Money(code: 'MXN', symbol: 'MX\$', avgOrder: 180),
    'BR': Money(code: 'BRL', symbol: 'R\$', avgOrder: 40),
    'AR': Money(code: 'ARS', symbol: 'AR\$', avgOrder: 8000),
    'CL': Money(code: 'CLP', symbol: 'CLP ', avgOrder: 9000),
    'CO': Money(code: 'COP', symbol: 'COP ', avgOrder: 30000),
    'PE': Money(code: 'PEN', symbol: 'S/', avgOrder: 30),
    // Asia-Pacific
    'SG': Money(code: 'SGD', symbol: 'S\$', avgOrder: 15),
    'MY': Money(code: 'MYR', symbol: 'RM', avgOrder: 20),
    'ID': Money(code: 'IDR', symbol: 'Rp', avgOrder: 50000),
    'TH': Money(code: 'THB', symbol: '฿', avgOrder: 180),
    'PH': Money(code: 'PHP', symbol: '₱', avgOrder: 350),
    'VN': Money(code: 'VND', symbol: '₫', avgOrder: 90000, symbolLeads: false),
    'HK': Money(code: 'HKD', symbol: 'HK\$', avgOrder: 90),
    'TW': Money(code: 'TWD', symbol: 'NT\$', avgOrder: 250),
    'CN': Money(code: 'CNY', symbol: '¥', avgOrder: 45),
    'JP': Money(code: 'JPY', symbol: '¥', avgOrder: 1500),
    'KR': Money(code: 'KRW', symbol: '₩', avgOrder: 18000),
    'AU': Money(code: 'AUD', symbol: 'A\$', avgOrder: 20),
    'NZ': Money(code: 'NZD', symbol: 'NZ\$', avgOrder: 22),
    // Africa
    'ZA': Money(code: 'ZAR', symbol: 'R', avgOrder: 150),
    'NG': Money(code: 'NGN', symbol: '₦', avgOrder: 6000),
    'KE': Money(code: 'KES', symbol: 'KSh ', avgOrder: 900),
    'GH': Money(code: 'GHS', symbol: 'GH₵', avgOrder: 80),
    'MA': Money(code: 'MAD', symbol: 'MAD ', avgOrder: 70),
  };

  static Money? _cached;

  static Money get currentOrFallback => _cached ?? fallback;

  /// Resolves once per launch and caches. The country is persisted so the very
  /// first frame after a cold start can render without a channel round-trip.
  static Future<Money> resolve() async {
    final cached = _cached;
    if (cached != null) {
      return cached;
    }

    final prefs = await SharedPreferences.getInstance();
    String? code;
    try {
      code = await _ch.invokeMethod<String>('getCountryCode');
    } on PlatformException {
      code = null;
    } on MissingPluginException {
      code = null;
    }

    if (code == null || code.isEmpty) {
      code = prefs.getString(_keyCountry);
    } else {
      await prefs.setString(_keyCountry, code);
    }

    final money = _byCountry[code?.toUpperCase()] ?? fallback;
    _cached = money;
    return money;
  }

  static Money forCountry(String code) =>
      _byCountry[code.toUpperCase()] ?? fallback;

  static void resetForTest() => _cached = null;
}
