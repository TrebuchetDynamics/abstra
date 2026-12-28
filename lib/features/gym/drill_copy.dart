import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../core/drills/claim.dart';
import '../../core/drills/estimate.dart';
import '../../core/drills/hold.dart';
import '../../core/drills/rule.dart';
import '../../l10n/l10n.dart';

/// Numeric keys have a single meaning. Preserve trailing zeros and the
/// decimal separator while editing, independently of the app language.
class GymNumbers {
  GymNumbers(Locale region)
      : _format = NumberFormat.decimalPattern(
          region.countryCode == 'ES'
              ? 'es_ES'
              : region.countryCode == 'MX'
                  ? 'es_MX'
                  : region.languageCode == 'es' && region.countryCode == null
                      ? 'es_MX'
                      : NumberFormat.localeExists(region.toString())
                          ? region.toString()
                          : 'en_US',
        );
  factory GymNumbers.of(BuildContext context) => GymNumbers(
      WidgetsBinding.instance.platformDispatcher.locales.firstOrNull ??
          Localizations.localeOf(context));
  final NumberFormat _format;
  String get decimal => _format.symbols.DECIMAL_SEP;

  String typing(String raw) {
    if (raw.isEmpty) return '';
    final parts = raw.split('.');
    final whole = _format.format(int.parse(parts.first));
    return parts.length == 1 ? whole : '$whole$decimal${parts.last}';
  }

  String value(num number, [int places = 10]) {
    if (number is int || number == number.roundToDouble()) {
      return _format.format(number);
    }
    final fixed = number.toStringAsFixed(places);
    return typing(
        places == 0 ? fixed : fixed.replaceFirst(RegExp(r'\.?0+$'), ''));
  }

  String percent(double number, {int? missedLimit}) {
    if (number > 0 && number < 0.05) return '<${value(0.1)}';
    // A miss by a fraction of a percent mustn't read like a passing answer.
    if (missedLimit != null && number < missedLimit + 0.05) {
      return '>${value(missedLimit)}';
    }
    return value(number, 1);
  }

  String _exponent(int n) =>
      n.toString().split('').map((d) => '⁰¹²³⁴⁵⁶⁷⁸⁹'[int.parse(d)]).join();

  String expression(Estimate e) {
    final a = value(e.a);
    final b = value(e.b);
    final c = value(e.c);
    return switch (e.kind) {
      EstimateKind.product => '$a × $b',
      EstimateKind.root => '√$a',
      EstimateKind.quotient => '$a ÷ $b',
      EstimateKind.ratio => '$a × $b ÷ $c',
      EstimateKind.power => '2${_exponent(e.a)}',
      EstimateKind.growth => '$a × ${value(1 + e.b / 100, 2)}${_exponent(e.c)}',
    };
  }

  String spoken(AppLocalizations s, Estimate e) => switch (e.kind) {
        EstimateKind.product => s.gymProductSpoken(value(e.a), value(e.b)),
        EstimateKind.root => s.gymRootSpoken(value(e.a)),
        EstimateKind.quotient => s.gymDivideSpoken(value(e.a), value(e.b)),
        EstimateKind.ratio =>
          s.gymRatioSpoken(value(e.a), value(e.b), value(e.c)),
        EstimateKind.power => s.gymPowerSpoken(e.a),
        EstimateKind.growth => s.gymGrowth(value(e.a), e.b, e.c),
      };

  String tip(AppLocalizations s, Estimate e) {
    final f = value;
    final result = f(e.shortcut, 2);
    switch (e.kind) {
      case EstimateKind.product:
        final r = e.roundedProduct;
        if (r.left == e.a && r.right == e.b) {
          return s.gymSplitProduct(f(e.a), f(e.b ~/ 10 * 10), f(e.b % 10));
        }
        return s.gymRoundProduct(f(r.left), f(r.right), result);
      case EstimateKind.quotient:
        return s.gymRoundDivide(result, f(e.b), f(e.shortcut * e.b), f(e.a));
      case EstimateKind.ratio:
        final r = e.roundedRatio;
        return s.gymRoundRatio(f(e.a), f(e.c), f(r.factor), f(r.other), result);
      case EstimateKind.root:
        return s.gymRoundRoot(result, f(e.shortcut * e.shortcut), f(e.a));
      case EstimateKind.power:
        final multiplier = 1 << (e.a % 10);
        return s.gymRoundPower(
            f(1000), f(multiplier), f(e.shortcut ~/ multiplier), result);
      case EstimateKind.growth:
        final steps = e.growthSteps;
        final extra = f(e.b * steps.yearsLeft);
        if (steps.multiple == 1) {
          return s.gymRoundGrowth(e.b, e.c, extra, f(e.a), result);
        }
        if (steps.yearsLeft == 0) {
          return s.gymDoubles(
              e.b, f(steps.period), f(e.a), f(steps.multiple), result);
        }
        return s.gymDoublePlus(
            e.b, f(steps.period), f(steps.yearsLeft), extra, result);
    }
  }
}

extension DrillCopy on AppLocalizations {
  String operation(HoldStep step) => switch (step.operation) {
        Operation.add => gymAdd(step.operand.toString()),
        Operation.subtract => gymSubtract(step.operand.toString()),
        Operation.multiply => gymMultiply(step.operand.toString()),
        Operation.divide => gymDivide(step.operand.toString()),
      };

  String domain(Claim claim) {
    final low = claim.minimum.toString();
    final high = claim.maximum.toString();
    return switch (claim.domain) {
      ClaimDomain.whole => gymWhole(low, high),
      ClaimDomain.prime => gymPrime(low, high),
      ClaimDomain.even => gymEven(low, high),
      ClaimDomain.odd => gymOdd(low, high),
    };
  }

  String worked(Claim claim, int n) {
    final check = claim.test(n)!;
    final math = check.math;
    final result = switch (check.evidence) {
      Evidence.arithmetic => math,
      Evidence.even => gymEvenResult(math),
      Evidence.odd => gymOddResult(math),
      Evidence.sameRemainder => gymRemainders(math, (n % 3).toString()),
      Evidence.digitSums => gymDigitSums((2 * n).toString(), math),
      Evidence.prime => gymPrimeValue(math),
      Evidence.composite => gymComposite(math),
      Evidence.conditionAbsent => gymCondition(math),
      Evidence.noSquares => gymNoSquares(math),
      Evidence.palindrome => gymPalindrome(math),
      Evidence.asymmetric => gymAsymmetric(math),
      Evidence.bothPrime => gymBothPrime(math),
      Evidence.firstPrime => gymFirstPrime(math),
      Evidence.secondPrime => gymSecondPrime(math),
      Evidence.neitherPrime => gymNeitherPrime(math),
      Evidence.commonDivisor => gymGcd(math),
    };
    return gymClaimLine(n, result);
  }

  String triple(Triple t) =>
      gymTriple(t.$1.toString(), t.$2.toString(), t.$3.toString());
  String spokenTriple(Triple t) =>
      gymTripleSpoken(t.$1.toString(), t.$2.toString(), t.$3.toString());
}
