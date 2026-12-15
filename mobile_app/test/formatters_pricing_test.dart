import 'package:fahh_app/core/models/pricing_rule.dart';
import 'package:fahh_app/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FahhFormat money', () {
    test('formats integer rupees without decimals', () {
      expect(FahhFormat.pkr(420), 'PKR 420');
      expect(FahhFormat.pkr(1234), 'PKR 1,234');
      expect(FahhFormat.pkr(null), 'PKR —');
    });

    test('formats wallet balances with two decimals', () {
      expect(FahhFormat.pkr(4850, decimals: true), 'PKR 4,850.00');
      expect(FahhFormat.amountOnly(4850, decimals: true), '4,850.00');
    });

    test('signed amounts use a typographic minus for debits', () {
      expect(FahhFormat.signedPkr(250), '+ PKR 250');
      expect(FahhFormat.signedPkr(-250), '− PKR 250');
    });

    test('masks phone numbers and builds initials', () {
      expect(FahhFormat.maskPhone('+923001234567'), '+••• ••• 567');
      expect(FahhFormat.maskPhone(null), '—');
      expect(FahhFormat.initials('Ali Raza'), 'AR');
      expect(FahhFormat.initials('fahh'), 'F');
      expect(FahhFormat.initials(''), 'F');
    });
  });

  group('FahhFormat.normalisePhone', () {
    test('converts a local 03xx number to E.164', () {
      expect(
        FahhFormat.normalisePhone('+92', '0300 1234567'),
        '+923001234567',
      );
    });

    test('keeps an already-international number intact', () {
      expect(
        FahhFormat.normalisePhone('+92', '+92 300 1234567'),
        '+923001234567',
      );
    });
  });

  group('PricingRule', () {
    const intraCity = PricingRule(
      id: 'intra',
      corridorType: 'INTRA_CITY',
      baseFare: 100,
      perKmRate: 40,
      commissionPct: 15,
      tier1CodLimit: 5000,
      tier2CodLimit: 20000,
    );

    test('matches the SQL fare formula for a 5 km detour', () {
      expect(intraCity.fareForDetourMeters(5000), 300);
    });

    test('clamps sub-100 m detours to 100 m', () {
      expect(intraCity.fareForDetourMeters(0), 104);
    });

    test('fee and net follow the server calculation', () {
      expect(intraCity.feeForFare(300), 45);
      expect(intraCity.netForFare(300), 255);
      expect(intraCity.feeForFare(333.33), 50);
    });

    test('COD limit depends on trust tier', () {
      expect(intraCity.codLimitForTier(1), 5000);
      expect(intraCity.codLimitForTier(2), 20000);
      expect(intraCity.codLimitForTier(3), 20000);
    });

    test('parses numeric strings from PostgREST', () {
      final parsed = PricingRule.fromMap({
        'id': 'food',
        'corridor_type': 'FOOD_EXPRESS',
        'base_fare': '60',
        'per_km_rate': '25.5',
        'commission_pct': '12',
        'tier1_cod_limit': '3000',
        'tier2_cod_limit': '10000',
      });

      expect(parsed.baseFare, 60);
      expect(parsed.perKmRate, 25.5);
      expect(parsed.commissionPct, 12);
      expect(parsed.tier2CodLimit, 10000);
    });
  });
}
