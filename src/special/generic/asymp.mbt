// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// The large-parameter side of Kummer's confluent hypergeometric `1F1`.
//
// The plain series answers the parameters the table reaches without a uniform
// method, but once `a`, `b` and `x` run into the hundreds and millions the
// series terms grow far past the result and cancel, and the width is not wide
// enough to hold them: the run walks off to the ceiling rather than to the
// value. This file answers that region with the methods that do, each written
// once against `Ops[T]` like the rest of the package, and the routing in
// `hypergeom` says which for a point.
//
// Every method reports the value together with the largest magnitude it formed
// beside it, the same contract the series reports. That pair is what the
// double-precision face reads to decide whether its double is worth returning:
// a factor that underflowed to zero on the way — `e^-1043` at a width that
// cannot hold it — takes the whole value with it, and is reported as a loss so
// that the caller widens and the run is redone at a width that holds the
// factor. At the wide precision the escalation reaches, a value a double cannot
// hold is held easily, so the factors are formed directly and only the width of
// the running sum has to be earned.

///|
/// Whether a parameter sits on a non-positive integer, where the series of a
/// `1F1` whose numerator is such an integer ends — and the reflection and the
/// uniform methods are no longer identities, so the series where the argument
/// stands is the answer. The value is read as a double, which is enough to name
/// the integer and is what `to_double` is for.
fn[T] nonpos_int(x : T, ops : Ops[T]) -> Bool {
  let value = (ops.to_double)(x)
  value <= 0.0 && value > -1.0e15 && value == @math.floor(value)
}

///|
/// The uniform dispatcher for the large-parameter region: the routing that
/// chooses a method for a point, mirroring how the methods split the plane. It
/// is reached only for parameters well past the ones the plain series answers
/// (the caller gates it), and it falls back to the series — run at whatever
/// width the caller gave it — for the points it has no method for yet, so a
/// missing method degrades to the width's best effort rather than to a wrong
/// answer.
pub fn[T] hyper1f1_uniform(a : T, b : T, x : T, ops : Ops[T]) -> (T, T) {
  let one = ops.one
  let zero = ops.zero
  let bma = (ops.sub)(b, a)
  // The closed forms that are answers at any parameter size.
  if (ops.is_zero)(x) || (ops.is_zero)(a) {
    return (one, one)
  }
  if (ops.is_zero)(bma) {
    return ((ops.exp)(x), (ops.exp)(x))
  }
  // A numerator under a hundredth against a `b` past one. The terms fall a
  // factor `|a| (|x|/b)^k / k` apart once the numerator's own product has
  // settled, so the sum is a few dozen terms when the argument is small against
  // `b` and thousands when it is not — either way a count this can work out, and
  // the reflection in particular would carry a `e^x` that a narrow width cannot
  // hold. Note the `(k-1)!` of `(a)_k` cancels only one `k!`: with `|x|` past
  // `b` the terms climb to `10^122` before they turn over, and the answer with
  // them.
  if (ops.lt)((ops.abs)(a), (ops.from_decimal)("0.01")) && (ops.lt)(one, b) {
    let count = series_count(a, b, x, ops)
    if count > 0 {
      return hyper1f1_terms(a, b, x, count, count, one, ops)
    }
  }
  if (ops.is_zero)((ops.sub)(bma, (ops.neg)(one))) {
    if (ops.lt)(a, zero) {
      let whole = (ops.to_double)(a)
      if whole == @math.ceil(whole) && (ops.lt)(a, (ops.neg)(one)) {
        // A negative integer numerator ends the series, so sum it as the
        // polynomial it is rather than take the closed form, which the pole
        // beside it would divide by.
        return hyper1f1_series(a, b, x, last_term(a, ops), one, ops)
      }
    }
    let value = (ops.div)((ops.mul)((ops.add)(b, x), (ops.exp)(x)), b)
    return (value, (ops.abs)(value))
  }
  // A numerator small against the denominator at a negative argument. The terms
  // fall a factor about `|a||x|/(|b|k)` apart, so the sum settles in a few
  // hundred terms whatever the argument is, and nothing is formed on its own to
  // underflow. It is checked before the asymptotic, which also accepts these
  // points and answers them from the wrong side: its series is in powers of
  // `1/z` and needs `a` far smaller than this to be the better tool.
  if (ops.lt)(x, zero) &&
    (ops.lt)((ops.mul)((ops.abs)(a), (ops.from_int)(50)), (ops.abs)(b)) {
    let count = series_count(a, b, x, ops)
    if count > 0 {
      return hyper1f1_terms(a, b, x, count, count, one, ops)
    }
  }
  // The large-argument asymptotic, where the argument dominates both
  // parameters: a small `a` against a `z` of four hundred or more.
  if is_large_z_region(a, b, x, ops) {
    return hyper1f1_asym_z(a, b, x, ops)
  }
  // The uniform Bessel expansion, A&S 13.3.6, for a negative argument where `a`
  // is tiny against `b`: the argument is moved to a positive one and the `e^x`
  // of the reflection rides the first term. It is checked before the rational
  // approximation, which would also accept the point, because its tenth-term
  // ratio is the better tool where the Bessel terms shrink fast.
  if is_1336_region(a, b, x, ops) {
    let scale = (ops.exp)(x)
    let inner = hyper1f1_bessel_i(bma, b, (ops.neg)(x), a, ops)
    let value = (ops.mul)(scale, inner.0)
    let mut largest = (ops.abs)(scale)
    if (ops.lt)(largest, (ops.abs)(value)) {
      largest = (ops.abs)(value)
    }
    // The expansion's own worst term rides the same `e^x`, and it is the one the
    // caller has to hear about: a series that climbed past its answer inside the
    // bracket lost that many digits of it, whatever the bracket multiplied out to.
    let carried = (ops.mul)((ops.abs)(scale), inner.1)
    if (ops.lt)(largest, carried) {
      largest = carried
    }
    return (value, largest)
  }
  // The rational approximation, where its continued fraction converges: the
  // argument small against `b`, the first term of order one or smaller, and
  // `a` not so small as to be swallowed in the first step (or `b` deep enough
  // that the small `a` does not matter).
  if (ops.lt)(
      (ops.abs)((ops.div)((ops.mul)(a, x), b)),
      (ops.from_decimal)("3.5"),
    ) &&
    (ops.lt)((ops.mul)((ops.abs)(x), (ops.from_int)(100)), (ops.abs)(b)) &&
    (
      (ops.lt)((ops.abs)(a), (ops.from_decimal)("0.01")) == false ||
      (ops.lt)(b, (ops.from_int)(-5))
    ) {
    return hyper1f1_rational(a, b, x, ops)
  }
  // A negative `a` against a positive `b` at a negative argument: `(a)_k` and
  // `x^k` take their signs together at every `k`, so every term of the series is
  // positive. Nothing cancels and the running sum never passes the answer, so
  // no width is spent on digits that are then thrown away; the only question is
  // how far the terms climb before they turn over, and that is a count this can
  // work out. The reflection below would answer the same point by moving it to
  // an `a` and a `b` within a percent of each other at a positive argument,
  // where the series climbs to the argument itself — an order of magnitude
  // further — before it comes back down.
  if (ops.lt)(a, zero) && (ops.lt)(zero, b) && (ops.lt)(x, zero) {
    let count = series_count(a, b, x, ops)
    if count > 0 {
      return hyper1f1_terms(a, b, x, count, count, one, ops)
    }
  }
  // A negative argument is the trouble: Kummer's relation
  // `1F1(a;b;z) = e^z 1F1(b-a; b; -z)` brings it to a positive one, and the
  // reflected point is answered by the same routing.
  if needs_kummer(a, b, x, ops) {
    if nonpos_int(b, ops) {
      // At a `b` of a non-positive integer the relation is no longer an
      // identity: the series ends before the reflection's pole, so it is summed
      // where it stands.
      return hyper1f1_series(a, b, x, last_term(a, ops), one, ops)
    }
    let scale = (ops.exp)(x)
    // A `e^x` that underflowed to zero at this width took the value with it:
    // the true answer is small but not zero, and the run here cannot say how
    // small, so report a loss and let the caller widen rather than return zero.
    if (ops.is_zero)(scale) && (ops.lt)(x, (ops.neg)((ops.from_int)(50))) {
      return (zero, (ops.from_decimal)("1e999"))
    }
    let inner = hyper1f1_uniform((ops.sub)(b, a), b, (ops.neg)(x), ops)
    let value = (ops.mul)(scale, inner.0)
    let mut largest = (ops.abs)(scale)
    if (ops.lt)(largest, (ops.abs)(value)) {
      largest = (ops.abs)(value)
    }
    // The reflected run's own worst term rides the same `e^x`. Reporting only the
    // bracket would say the reflection kept every digit when the sum inside it
    // kept none, and the caller would never be told to widen.
    let carried = (ops.mul)((ops.abs)(scale), inner.1)
    if (ops.lt)(largest, carried) {
      largest = carried
    }
    // The reflected point is not always the kinder one. Where `b - a` lands
    // within a percent of `b` at a positive argument, the series there climbs to
    // the argument itself before it turns over and comes back down to a value it
    // has long since passed: the run reports a factor far above its answer, and
    // what it carries of that answer is what the two ends had in common. The
    // point as it stands is often the cheaper sum. Both are tried when the
    // reflection comes back that way, and the one that kept more of its digits is
    // the one returned.
    if (ops.lt)((ops.mul)((ops.abs)(value), (ops.from_decimal)("1e6")), largest) {
      let count = series_count(a, b, x, ops)
      if count > 0 {
        let direct = hyper1f1_terms(a, b, x, count, count, one, ops)
        if (ops.lt)(
            (ops.mul)(direct.1, (ops.abs)(value)),
            (ops.mul)(largest, (ops.abs)(direct.0)),
          ) {
          return direct
        }
      }
    }
    return (value, largest)
  }
  // Otherwise the series, run at the width the caller gave it: at the wide
  // precision the escalation reaches, its terms are held rather than
  // overflowed, and this is the best effort for the points no uniform method
  // has been written for yet. It is given the count its own ratio walk asks for
  // rather than the five-thousand borrow of a series that has not settled: a
  // point with `a` within a percent of `b` at a large positive argument climbs to
  // the argument itself before it turns over, and five thousand terms stop it
  // half way up.
  let ends = last_term(a, ops)
  let reach = series_count(a, b, x, ops)
  let stop = if reach > 0 { reach } else { 5000 }
  // A run whose term count this worked out has already looked past the peak, so
  // the convergence test may look from there; a terminating polynomial must not
  // be tested before its own end.
  let hold = if ends >= 0 || reach > 0 { stop } else { settle([a, b], ops) }
  hyper1f1_terms(a, b, x, hold, stop, one, ops)
}

///|
/// How many terms of `1F1(a; b; x)` the plain series needs before its terms
/// have fallen below the running sum, or `-1` where that is further than a run
/// can afford and a uniform method is the better tool.
///
/// The terms turn over where `(|a| + k)|x|` crosses `(|b| + k)(k + 1)`, so the
/// count is read by walking the ratio of one term's magnitude to the next until
/// their product has fallen by the working width. Where the terms are of one
/// sign the sum is at least the largest of them, so that product bounds the
/// fraction of the answer still to come; where they are not, the sum tests
/// against its own running total as it goes, and this only has to say how far it
/// may run. Either way it is done in double, because a count is all it decides
/// and the width of the sum is not.
fn[T] series_count(a : T, b : T, x : T, ops : Ops[T]) -> Int32 {
  let ad = (ops.to_double)(a)
  let bd = (ops.to_double)(b)
  let xd = (ops.to_double)(x)
  if ad != ad || bd != bd || xd != xd || bd == 0.0 || xd == 0.0 {
    return -1
  }
  // The product of the term ratios is followed as a logarithm, and the ratio is
  // the one the sum itself uses rather than its magnitude: with `a` within a
  // percent of `b` at an argument of `10^4` the product climbs past `10^7000` on
  // the way to the peak, which a double holds as an infinity and would read as a
  // walk that never comes down; and with `b` negative the `(b)_k` passes through
  // the origin at `k = -b`, where the ratio shoots up and only a walk that goes
  // past it finds the count the sum needs.
  let floor_log = -2.302585092994046 * (ops.digits + 2).to_double()
  // A negative denominator has a zero of its own at `k = -b`, and the terms climb
  // again after it: `1F1(-835; -1252.5; 1043.8)` is `-1.9e294`, and its terms fall
  // by eighteen orders before the crossing and then rise to `10^292`. The walk
  // may not stop on that first dip, so it is not allowed to stop before the
  // crossing at all.
  let crossing = if bd < 0.0 { -bd + 2.0 } else { 0.0 }
  let mut count : Int32 = 0
  let mut climb = 0.0
  while count < 60000 {
    count = count + 1
    let k = count.to_double()
    let numerator = (ad + k - 1.0) * xd
    let denominator = (bd + k - 1.0) * k
    if denominator == 0.0 {
      return -1
    }
    if numerator != 0.0 {
      climb = climb + @math.ln(numerator.abs()) - @math.ln(denominator.abs())
    }
    if climb <= floor_log && k >= crossing {
      break
    }
  }
  count = count + 20
  if count > 60000 {
    return -1
  }
  count
}
