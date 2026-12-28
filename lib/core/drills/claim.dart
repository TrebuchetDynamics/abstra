import 'dart:math' as math;

import 'station.dart';

enum ClaimDomain { whole, prime, even, odd }

enum Evidence {
  arithmetic,
  even,
  odd,
  sameRemainder,
  digitSums,
  prime,
  composite,
  conditionAbsent,
  firstPrime,
  secondPrime,
  bothPrime,
  neitherPrime,
  commonDivisor,
  noSquares,
  palindrome,
  asymmetric
}

class Check {
  const Check(this.holds, this.math, [this.evidence = Evidence.arithmetic]);
  final bool holds;
  final String math;
  final Evidence evidence;
}

/// A null counterexample denotes a theorem. Bounds limit the size of a
/// player's computation, not the scope of the proof.
enum Claim {
  squareGreater(1, 1),
  consecutiveEven(1, null),
  consecutiveOdd(1, null),
  tripleLarger(1, 3, minimum: 1),

  digitDouble(2, 5),
  squareEnd(2, null),
  divisibleThree(2, null),
  sameDigit(2, 2),

  oddSum(3, null, minimum: 1),
  twelve(3, 6),
  coprime(3, null),
  evenDigitSum(3, 11),

  sixCube(4, null),
  digitSeven(4, 16),
  evenSquare(4, null, domain: ClaimDomain.even),
  doublePrime(4, 4, minimum: 1),

  sixSquare(5, null),
  elevenPrime(5, 11, minimum: 1),
  consecutiveProduct(5, null, minimum: 1),
  evenPlusOne(5, 8, minimum: 2, domain: ClaimDomain.even),

  factorial(6, 4, minimum: 1, maximum: 13),
  threeSquares(6, 7, minimum: 1),
  oddSquare(6, null, minimum: 1, domain: ClaimDomain.odd),
  oddPower(6, null, minimum: 1, maximum: 31, domain: ClaimDomain.odd),

  sixNeighbors(7, 20, minimum: 1),
  mersenne(7, 11, minimum: 2, maximum: 31, domain: ClaimDomain.prime),
  fourthRemainder(7, null),
  oddPlusTwo(7, 5, minimum: 1, domain: ClaimDomain.odd),

  fourSquare(8, null),
  primeDifference(8, 7, minimum: 2, maximum: 19, domain: ClaimDomain.prime),
  fourProduct(8, null),
  sixApart(8, 3, minimum: 1, domain: ClaimDomain.odd),

  twentyFour(9, null, minimum: 5, domain: ClaimDomain.prime),
  ones(9, 10, minimum: 1, maximum: 14),
  nextPrime(9, 23, minimum: 5, domain: ClaimDomain.prime),
  twentyFive(9, 7),

  thirty(10, null),
  fortyOne(10, 40),
  oddFourth(10, null, minimum: 1, domain: ClaimDomain.odd),
  reverseSquare(10, 14, minimum: 10, maximum: 99);

  const Claim(
    this.level,
    this.counterexample, {
    this.minimum = 0,
    this.maximum = 999,
    this.domain = ClaimDomain.whole,
  });
  final int level;
  final int? counterexample;
  final int minimum;
  final int maximum;
  final ClaimDomain domain;

  bool inDomain(int n) =>
      n >= minimum &&
      n <= maximum &&
      switch (domain) {
        ClaimDomain.whole => true,
        ClaimDomain.prime => _prime(n),
        ClaimDomain.even => n.isEven,
        ClaimDomain.odd => n.isOdd,
      };

  Check? test(int n) {
    if (!inDomain(n)) return null;
    final sq = n * n;
    final sum = _digitSum(n);
    final four = n * (n + 1) * (n + 2) * (n + 3);
    switch (this) {
      case squareGreater:
        return Check(sq > n, '$n² = $sq');
      case consecutiveEven:
        // Of n and n+1 one is even, so n(n+1) is even.
        return Check((sq + n).isEven, '$n² + $n = ${sq + n}', Evidence.even);
      case consecutiveOdd:
        // n + (n+1) = 2n+1 is odd.
        return Check(
            (2 * n + 1).isOdd, '$n + ${n + 1} = ${2 * n + 1}', Evidence.odd);
      case tripleLarger:
        return Check(3 * n > sq, '3 × $n = ${3 * n}, $n² = $sq');
      case digitDouble:
        final doubled = _digitSum(n * 2);
        return Check(doubled > sum, '$sum → $doubled', Evidence.digitSums);
      case squareEnd:
        // The squares of the ten residues mod 10 end in 0,1,4,9,6,5,6,9,4,1.
        return Check(!const {2, 3, 7, 8}.contains(sq % 10), '$n² = $sq');
      case divisibleThree:
        // Every power of 10 is 1 mod 3. Summing digits preserves the residue.
        return Check(n % 3 == sum % 3, '$sum', Evidence.sameRemainder);
      case sameDigit:
        return Check(sq % 10 == n % 10, '$n² = $sq');
      case oddSum:
        // Each odd addend 2k-1 = k²-(k-1)². The sum telescopes to n².
        final total = n * (1 + (2 * n - 1)) ~/ 2;
        final terms = n <= 4
            ? [for (var i = 1; i <= n; i++) 2 * i - 1].join(' + ')
            : '1 + 3 + … + ${2 * n - 1}';
        return Check(_square(total), '$terms = $total = $n²');
      case twelve:
        return _squareImplies(n, 12);
      case coprime:
        // Any common divisor divides the difference 1.
        return _coprime(n, n + 1);
      case evenDigitSum:
        return sum.isOdd
            ? Check(true, '$sum', Evidence.conditionAbsent)
            : Check(n.isEven, '$n → $sum');
      case sixCube:
        // (n-1)n(n+1) contains a multiple of 2 and a multiple of 3.
        return _divides(n * sq - n, 6);
      case digitSeven:
        return sum % 7 != 0
            ? Check(true, '$sum', Evidence.conditionAbsent)
            : Check(n % 7 == 0, '$n → $sum, $n ≡ ${n % 7} (mod 7)');
      case evenSquare:
        // n = 2k implies n² = 4k².
        return _divides(sq, 4);
      case doublePrime:
        return _isPrime('2 × $n + 1', 2 * n + 1);
      case sixSquare:
        // If 2 and 3 divide n² then each prime divides n, hence so does 6.
        return _squareImplies(n, 6);
      case elevenPrime:
        return _isPrime('$n² − $n + 11', sq - n + 11);
      case consecutiveProduct:
        // For n>0, n² < n(n+1) < (n+1)², between consecutive squares.
        return Check(!_square(sq + n), '$n × ${n + 1} = ${sq + n}');
      case evenPlusOne:
        return _isPrime('$n² + 1', sq + 1);
      case factorial:
        var f = 1;
        for (var k = 2; k <= n; k++) {
          f *= k;
        }
        return _isPrime('$n! + 1', f + 1);
      case threeSquares:
        for (var i = 0; 3 * i * i <= n; i++) {
          for (var j = i; i * i + 2 * j * j <= n; j++) {
            final rest = n - i * i - j * j;
            if (_square(rest)) {
              return Check(
                  true, '$i² + $j² + ${math.sqrt(rest).toInt()}² = $n');
            }
          }
        }
        return Check(false, '$n', Evidence.noSquares);
      case oddSquare:
        // n=2k+1 gives n²−1=4k(k+1). One of k and k+1 is even.
        return _divides(sq - 1, 8);
      case oddPower:
        // 2 ≡ −1 (mod 3), so any odd power is −1 mod 3.
        return _divides((1 << n) + 1, 3);
      case sixNeighbors:
        final lo = 6 * n - 1;
        final hi = lo + 2;
        return _primePair(lo, hi);
      case mersenne:
        return _isPrime('2^$n − 1', (1 << n) - 1);
      case fourthRemainder:
        // The residues 0, ±1, ±2 have fourth powers 0, 1, 16 mod 5.
        final p = sq * sq;
        return Check(p % 5 <= 1, '$n⁴ ≡ ${p % 5} (mod 5)');
      case oddPlusTwo:
        return _isPrime('$n² + 2', sq + 2);
      case fourSquare:
        // n(n+1)(n+2)(n+3)+1 = (n²+3n+1)² by expansion.
        return Check(
            _square(four + 1), '${four + 1} = ${math.sqrt(four + 1).toInt()}²');
      case primeDifference:
        return _isPrime('3^$n − 2^$n', math.pow(3, n).toInt() - (1 << n));
      case fourProduct:
        // Four consecutive integers contain a multiple of 4, another even
        // number and a multiple of 3. Thus 8 and 3 both divide their product.
        return _divides(four, 24);
      case sixApart:
        return _coprime(n, n + 6);
      case twentyFour:
        // p≥5 prime is odd, so 8 | p²−1. Also p ≡ ±1 mod 3, giving 24.
        return _divides(sq - 1, 24);
      case ones:
        final ones = BigInt.parse('1' * n);
        final digits = (ones * ones).toString();
        final palindrome = digits == digits.split('').reversed.join();
        return Check(palindrome, digits,
            palindrome ? Evidence.palindrome : Evidence.asymmetric);
      case nextPrime:
        return _primePair(n + 2, n + 4);
      case twentyFive:
        return Check(
            (sq + 1) % 25 != 0, '${sq + 1} ≡ ${(sq + 1) % 25} (mod 25)');
      case thirty:
        // n⁵−n=n(n−1)(n+1)(n²+1) is divisible by 2 and 3.
        // Mod 5, n is 0, ±1 or ±2. In each case one factor vanishes.
        return _divides(n * sq * sq - n, 30);
      case fortyOne:
        return _isPrime('$n² + $n + 41', sq + n + 41);
      case oddFourth:
        // n⁴−1=(n²−1)(n²+1). The factors are multiples of 8 and 2.
        return _divides(sq * sq - 1, 16);
      case reverseSquare:
        int reverse(int x) => int.parse(x.toString().split('').reversed.join());
        final reversed = reverse(n);
        return Check(reversed * reversed == reverse(sq),
            '$reversed² = ${reversed * reversed}, $sq → ${reverse(sq)}');
    }
  }
}

Check _coprime(int a, int b) =>
    Check(a.gcd(b) == 1, '($a, $b) = ${a.gcd(b)}', Evidence.commonDivisor);

Check _primePair(int lo, int hi) {
  final evidence = switch ((_prime(lo), _prime(hi))) {
    (true, true) => Evidence.bothPrime,
    (true, false) => Evidence.firstPrime,
    (false, true) => Evidence.secondPrime,
    _ => Evidence.neitherPrime,
  };
  return Check(evidence != Evidence.neitherPrime, '$lo, $hi', evidence);
}

Check _isPrime(String expr, int value) {
  final prime = _prime(value);
  return Check(
      prime, '$expr = $value', prime ? Evidence.prime : Evidence.composite);
}

Check _divides(int value, int divisor) =>
    Check(value % divisor == 0, '$value = $divisor × ${value ~/ divisor}');

Check _squareImplies(int n, int divisor) {
  if (n * n % divisor != 0) {
    return Check(true, '$n² = ${n * n}', Evidence.conditionAbsent);
  }
  return Check(
      n % divisor == 0, '$n² = ${n * n}, $n ≡ ${n % divisor} (mod $divisor)');
}

bool _square(int value) {
  final root = math.sqrt(value).toInt();
  return root * root == value;
}

int _digitSum(int n) {
  var total = 0;
  while (n > 0) {
    total += n % 10;
    n = n ~/ 10;
  }
  return total;
}

bool _prime(int n) {
  if (n < 2 || n.isEven) return n == 2;
  for (var d = 3; d * d <= n; d += 2) {
    if (n % d == 0) return false;
  }
  return true;
}

class ClaimPuzzle implements Puzzle {
  const ClaimPuzzle(this.claim);
  final Claim claim;

  @override
  Station get station => Station.claim;
  @override
  String get key => claim.name;
  static List<Claim> pool(int level) =>
      Claim.values.where((c) => (level - c.level).abs() <= 1).toList();
  factory ClaimPuzzle.generate(int level, int seed) {
    final choices = pool(level);
    return ClaimPuzzle(choices[seed % choices.length]);
  }
}
