// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// The hypergeometric functions. Each is its power series, which is all a
// hypergeometric is, plus the transformation that keeps the series inside the
// radius where it converges quickly: `1F1` moves a negative argument to a
// positive one by Kummer, and `2F1` moves an argument past a half to `1 - x` by
// the linear transformation.
//
// Both also report the largest magnitude the run formed beside the value. That
// pair is what lets a double-precision caller decide whether the double it holds
// is worth returning, and it is the whole of the escalation story: a sum whose
// terms ran `10^d` past its result kept `width - d` digits of that result, and a
// caller with a wider type can spend `d` more digits and round once.

///|
/// The confluent limit `0F1(; b; x) = Σ x^k / ((b)_k k!)`.
pub fn[T] hyper0f1(b : T, x : T, ops : Ops[T]) -> T {
  let hold = settle([b], ops)
  let mut term = ops.one
  let mut sum = ops.one
  let mut k : Int32 = 0
  while k < 5000 {
    k = k + 1
    term = (ops.div)(
      (ops.mul)(term, x),
      (ops.mul)((ops.add)(b, (ops.from_int)(k - 1)), (ops.from_int)(k)),
    )
    sum = (ops.add)(sum, term)
    if k > hold &&
      (ops.lt)((ops.abs)(term), (ops.mul)((ops.abs)(sum), tiny(ops))) {
      break
    }
  }
  sum
}

///|
/// Kummer's confluent hypergeometric `1F1(a; b; x) = Σ (a)_k / ((b)_k k!) x^k`.
///
/// A large negative argument makes the series alternate with terms much larger
/// than the result; Kummer's transformation `1F1(a; b; x) = e^x 1F1(b - a; b; -x)`
/// turns it into a positive argument, where every term adds.
pub fn[T] hyper1f1(a : T, b : T, x : T, ops : Ops[T]) -> T {
  hyper1f1_scaled(a, b, x, ops).0
}

///|
/// `1F1` together with the largest term the sum formed.
///
/// The pair is what a caller needs to judge the answer: a sum whose terms ran
/// past the result by `10^d` kept `width - d` digits of it, and a caller with a
/// wider type available can spend them. The double-precision face does exactly
/// that — see `special/hypergeom.mbt`.
pub fn[T] hyper1f1_scaled(a : T, b : T, x : T, ops : Ops[T]) -> (T, T) {
  // A series whose numerator ends before its denominator's own pole is a
  // polynomial and is summed as one; without that, a `b` at a non-positive
  // integer has no value here, and the sum would divide by the zero.
  let ends = last_term(a, ops)
  let pole = last_term(b, ops)
  if pole >= 0 && (ends < 0 || ends > pole) {
    abort(
      "hyper1f1: the second parameter is a non-positive integer and the series does not end before it",
    )
  }
  // Past the parameters the plain series answers, the terms grow far past the
  // result and cancel, and the width is not wide enough to hold them: the run
  // walks off rather than to the value. The uniform methods answer that region
  // — see `hypergeom_large` — and are run at whatever width this is called with,
  // so the wide precision the escalation reaches is what earns the digits. The
  // gate is on the parameters rather than the argument, because a large-parameter
  // point can sit at a tiny argument and still be the one the series cannot
  // reach.
  let large = if (ops.to_double)(a).abs() > 100.0 ||
    (ops.to_double)(b).abs() > 100.0 {
    true
  } else {
    false
  }
  if large {
    return hyper1f1_uniform(a, b, x, ops)
  }
  // The switch is where the series would start to cancel; below it the direct
  // sum is already the better of the two. Kummer's transformation moves a
  // negative argument to a positive one, but it is an identity of the infinite
  // series: at a `b` of a non-positive integer the series ends early and the two
  // sides part company, so that case is summed where it stands.
  let threshold = (ops.neg)((ops.from_int)(4))
  if (ops.lt)(x, threshold) && pole < 0 {
    // The prefactor rides on the first term rather than multiplying the sum, for
    // the reason `2F1` gives: `e^-1043` is below what a narrow width holds while
    // the answer is of order one, and a run that multiplies afterwards loses it.
    let scale = (ops.exp)(x)
    return with_scope(
      hyper1f1_series(
        (ops.sub)(b, a),
        b,
        (ops.neg)(x),
        last_term((ops.sub)(b, a), ops),
        scale,
        ops,
      ),
      scale,
      ops,
    )
  }
  hyper1f1_series(a, b, x, ends, ops.one, ops)
}

///|
/// The `1F1` series, without the transformation, with its largest term.
fn[T] hyper1f1_series(
  a : T,
  b : T,
  x : T,
  ends : Int32,
  start : T,
  ops : Ops[T],
) -> (T, T) {
  // A numerator at a non-positive integer ends the series at that count, and the
  // count is also the point past which the convergence test may look: before it
  // the terms are still the ones the sum is made of.
  let stop = if ends >= 0 { ends + 2 } else { 5000 }
  let hold = if ends >= 0 { stop } else { settle([a, b], ops) }
  hyper1f1_terms(a, b, x, hold, stop, start, ops)
}

///|
/// The same series, summed no further than a count the caller names.
///
/// The default five thousand is a guard against a series that has not settled:
/// past it the answer is not the sum anyway, and the width — not the term count
/// — is what a caller with a better method should be raising. But a series
/// whose terms are all one sign has no cancellation to lose, so its only cost
/// is the count, and a caller that has computed how far its terms climb can
/// say so.
fn[T] hyper1f1_terms(
  a : T,
  b : T,
  x : T,
  hold : Int32,
  stop : Int32,
  start : T,
  ops : Ops[T],
) -> (T, T) {
  let mut term = start
  let mut sum = start
  let mut largest = (ops.abs)(start)
  let mut k : Int32 = 0
  while k < stop {
    k = k + 1
    let numerator = (ops.mul)((ops.add)(a, (ops.from_int)(k - 1)), x)
    let denominator = (ops.mul)(
      (ops.add)(b, (ops.from_int)(k - 1)),
      (ops.from_int)(k),
    )
    term = (ops.mul)(term, (ops.div)(numerator, denominator))
    sum = (ops.add)(sum, term)
    let size = (ops.abs)(term)
    if (ops.lt)(largest, size) {
      largest = size
    }
    if (ops.is_zero)(term) {
      break
    }
    if k > hold && (ops.lt)(size, (ops.mul)((ops.abs)(sum), tiny(ops))) {
      break
    }
  }
  (sum, largest)
}

///|
/// The Gauss hypergeometric `2F1(a, b; c; x) = Σ (a)_k (b)_k / ((c)_k k!) x^k`,
/// for `|x| < 1`.
///
/// Three representations cover the unit interval, and the argument decides which:
///
/// - a negative one takes Pfaff's transformation
///   `2F1(a,b;c;x) = (1-x)^(-a) 2F1(a,c-b;c;x/(x-1))`, which halves it and
///   leaves a positive one;
/// - up to a half the series is summed where it stands, at a ratio no larger
///   than a half;
/// - past a half the linear transformation around one is used,
///   `2F1(a,b;c;x) = Γ(c)Γ(c-a-b)/(Γ(c-a)Γ(c-b)) 2F1(a,b;a+b-c+1;1-x)
///    + (1-x)^(c-a-b) Γ(c)Γ(a+b-c)/(Γ(a)Γ(b)) 2F1(c-a,c-b;c-a-b+1;1-x)`,
///   whose two series run on `1 - x`.
///
/// Every scale is folded into the first term of the series it multiplies rather
/// than applied afterwards. That is not a detail: with parameters of order a
/// hundred a scale is `10^-60` while the terms of the series it multiplies reach
/// `10^55`, and a type that has to hold both at once needs a hundred and thirty
/// digits before it can add them. Multiplying as the series runs keeps every
/// partial sum at the size of the answer, and leaves only the cancellation the
/// answer itself is made of.
pub fn[T] hyper2f1(a : T, b : T, c : T, x : T, ops : Ops[T]) -> T {
  hyper2f1_scaled(a, b, c, x, ops).0
}

///|
/// `2F1` together with the largest magnitude any term of the run reached.
pub fn[T] hyper2f1_scaled(a : T, b : T, c : T, x : T, ops : Ops[T]) -> (T, T) {
  let one = ops.one
  let zero = ops.zero
  if (ops.le)(one, (ops.abs)(x)) {
    abort("hyper2f1: the argument must lie inside -1 .. 1")
  }
  // A numerator that is a non-positive integer ends the series, and a `c` at one
  // of its own poles does not matter then: the sum stops before the denominator
  // it would have divided by reaches zero.
  let ends = last_term(a, ops)
  let from_b = last_term(b, ops)
  let stop = if ends < 0 {
    from_b
  } else if from_b < 0 {
    ends
  } else if ends < from_b {
    ends
  } else {
    from_b
  }
  let pole = last_term(c, ops)
  if pole >= 0 && (stop < 0 || stop > pole) {
    abort(
      "hyper2f1: the third parameter is a non-positive integer and the series does not end before it",
    )
  }
  if stop >= 0 {
    return hyper2f1_series(a, b, c, x, stop + 2, one, ops)
  }
  if (ops.lt)(x, zero) {
    // Pfaff. The argument becomes `x/(x-1)`, inside `-1/2 .. 0`, and the
    // prefactor is folded into the first term of the sum.
    let argument = (ops.div)(x, (ops.sub)(x, one))
    let exponent = (ops.mul)((ops.neg)(a), (ops.ln)((ops.sub)(one, x)))
    return scaled_series(
      a,
      (ops.sub)(c, b),
      c,
      argument,
      (ops.exp)(exponent),
      20000,
      ops,
    )
  }
  let half = (ops.from_decimal)("0.5")
  if (ops.le)(x, half) {
    return hyper2f1_series(a, b, c, x, 20000, one, ops)
  }
  let gap = (ops.sub)((ops.sub)(c, a), b)
  // The connection formula at one, and the one the argument is near. When
  // `c - a - b` is a non-negative integer the coefficient of the second power in
  // that formula collapses to zero and leaves a logarithm in its place: the two
  // powers are linearly dependent there, and the series at the argument answers
  // the case slowly — like `x^k`, so a run that reaches the answer needs terms
  // on the order of `1 / (1 - x)`, which walks off as the argument closes on one.
  // The logarithmic form answers it instead: a terminating sum on `1 - x` plus
  // one power of `1 - x` against its own logarithm, which stays bounded for every
  // argument inside the interval.
  let gap_int = gap_to_int(gap, ops)
  if gap_int >= 0 {
    return hyper2f1_degenerate(a, b, c, x, gap_int, ops)
  }
  // A gamma factor at a pole is the same degeneracy seen from the other side, and
  // there is no logarithmic form for it: the series at the argument is the only
  // answer, and it is slow.
  let unusable = at_pole((ops.sub)(c, a), ops) || at_pole((ops.sub)(c, b), ops)
  if unusable {
    return hyper2f1_series(a, b, c, x, series_limit(x, ops), one, ops)
  }
  let near = (ops.sub)(one, x)
  let first_log = gamma_log(
    [(c, true), (gap, true), ((ops.sub)(c, a), false), ((ops.sub)(c, b), false)],
    ops,
  )
  let second_log = gamma_log(
    [(c, true), ((ops.neg)(gap), true), (a, false), (b, false)],
    ops,
  )
  // `(1-x)^(c-a-b)` and the gamma ratio are one exponent, not two factors: an
  // `exp` truncates the mantissa where it lands, so forming one is half the loss
  // of forming two.
  let second_exponent = (ops.add)(second_log.0, (ops.mul)(gap, (ops.ln)(near)))
  let first = scaled_series(
    a,
    b,
    (ops.sub)(one, gap),
    near,
    (ops.mul)((ops.exp)(first_log.0), first_log.1),
    20000,
    ops,
  )
  let second = scaled_series(
    (ops.sub)(c, a),
    (ops.sub)(c, b),
    (ops.add)(gap, one),
    near,
    (ops.mul)((ops.exp)(second_exponent), second_log.1),
    20000,
    ops,
  )
  let value = (ops.add)(first.0, second.0)
  let mut largest = (ops.abs)(value)
  for candidate in [first.1, second.1] {
    if (ops.lt)(largest, candidate) {
      largest = candidate
    }
  }
  (value, largest)
}

///|
/// A `2F1` series whose every term is multiplied by `scale`, reporting the
/// largest term it reached.
///
/// The scale multiplies the first term and rides along, which is what keeps the
/// sum inside one dynamic range. It costs digits all the same: a scale below one
/// is held to `2^-bits` like everything else, so the sum carries the scale's own
/// relative error and that is the same as having multiplied a term as large as
/// the series itself. The largest term reported is therefore the larger of the
/// two readings — the scaled terms the run formed and the terms it would have
/// formed at unit scale — and a caller reading it sees the whole loss.
///
/// A scale that underflows to zero at this width takes the whole sum with it;
/// neither factor is zero mathematically, since a gamma at a pole and a zero
/// power were both turned away before this is reached, so the run reports a
/// largest term far above anything it formed and the caller widens.
fn[T] scaled_series(
  a : T,
  b : T,
  c : T,
  x : T,
  scale : T,
  stop : Int32,
  ops : Ops[T],
) -> (T, T) {
  with_scope(hyper2f1_series(a, b, c, x, stop, scale, ops), scale, ops)
}
