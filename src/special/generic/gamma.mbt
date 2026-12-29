// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// The gamma family over `Ops`: the logarithm from the Stirling expansion with
// the Bernoulli corrections, everything else built from it. One body serves both
// precisions, and the expansion is chosen by `ops.digits` so a hundred-digit
// `BigFloat` runs it far enough out while a double stops after a dozen terms.

///|
/// `ln Γ(x)` for any real `x`, over `Ops`.
///
/// The Stirling expansion is asymptotic — its terms shrink, reach a minimum and
/// then grow — so the argument is first raised to `stirling_shift` by the
/// recurrence `Γ(x) = Γ(x + 1) / x`, and the logarithms the shift added are
/// subtracted at the end. The reflection `Γ(x) Γ(1 - x) = π / sin(π x)` covers
/// the half-line below one half. A pole at a non-positive integer is a division
/// by zero and comes back as an infinity, as it should.
pub fn[T] lgamma(x : T, ops : Ops[T]) -> T {
  let half = (ops.from_decimal)("0.5")
  if (ops.lt)(x, half) {
    let pi = ops.pi
    let sine = (ops.sin)((ops.mul)(pi, x))
    let first = (ops.sub)((ops.ln)(pi), (ops.ln)((ops.abs)(sine)))
    return (ops.sub)(first, lgamma((ops.sub)(ops.one, x), ops))
  }
  let shift = stirling_shift(ops.digits)
  let terms = stirling_terms(ops.digits)
  let mut z = x
  let mut correction = ops.zero
  while (ops.lt)(z, (ops.from_int)(shift)) {
    correction = (ops.add)(correction, (ops.ln)(z))
    z = (ops.add)(z, ops.one)
  }
  let two = (ops.from_int)(2)
  let mut sum = (ops.mul)((ops.sub)(z, half), (ops.ln)(z))
  sum = (ops.sub)(sum, z)
  sum = (ops.add)(sum, (ops.mul)(half, (ops.ln)((ops.mul)(two, ops.pi))))
  // The corrections are `B_2k / (2k (2k - 1) z^(2k - 1))`; `power` walks down
  // the odd powers of `1/z` and a matching term is one multiplication away.
  let inverse_square = (ops.div)(ops.one, (ops.mul)(z, z))
  let mut power = (ops.div)(ops.one, z)
  let mut k : Int32 = 1
  while k <= terms {
    let denominator = (ops.from_int)(2 * k * (2 * k - 1))
    let term = (ops.div)((ops.mul)((ops.bernoulli)(k), power), denominator)
    sum = (ops.add)(sum, term)
    power = (ops.mul)(power, inverse_square)
    k = k + 1
  }
  (ops.sub)(sum, correction)
}

///|
/// `Γ(x)`, the continuous extension of the factorial.
///
/// Above one half it is `exp(ln Γ(x))`; below, the reflection is used instead,
/// which keeps the sign of the result and avoids the cancellation that exponentiating
/// a large negative logarithm would bring for `x` just below a pole.
pub fn[T] gamma(x : T, ops : Ops[T]) -> T {
  let half = (ops.from_decimal)("0.5")
  if (ops.lt)(x, half) {
    let pi = ops.pi
    let sine = (ops.sin)((ops.mul)(pi, x))
    return (ops.div)(pi, (ops.mul)(sine, gamma((ops.sub)(ops.one, x), ops)))
  }
  (ops.exp)(lgamma(x, ops))
}

///|
/// `ln B(a, b)`, the logarithm of the Euler beta function.
pub fn[T] lbeta(a : T, b : T, ops : Ops[T]) -> T {
  let sum = (ops.add)(a, b)
  (ops.sub)((ops.add)(lgamma(a, ops), lgamma(b, ops)), lgamma(sum, ops))
}

///|
/// `B(a, b) = Γ(a) Γ(b) / Γ(a + b)`.
pub fn[T] beta(a : T, b : T, ops : Ops[T]) -> T {
  (ops.exp)(lbeta(a, b, ops))
}

///|
/// The digamma `ψ(x) = d/dx ln Γ(x)`.
///
/// The reflection `ψ(1 - x) - ψ(x) = π cot(π x)` reaches the half-line below one
/// half; above it the recurrence `ψ(x) = ψ(x + 1) - 1/x` raises the argument to
/// the asymptotic expansion `ln z - 1/(2z) - Σ B_2k / (2k z^(2k))`.
pub fn[T] digamma(x : T, ops : Ops[T]) -> T {
  let half = (ops.from_decimal)("0.5")
  if (ops.lt)(x, half) {
    let pi = ops.pi
    let angle = (ops.mul)(pi, x)
    let cotangent = (ops.div)((ops.cos)(angle), (ops.sin)(angle))
    return (ops.sub)(
      digamma((ops.sub)(ops.one, x), ops),
      (ops.mul)(pi, cotangent),
    )
  }
  let shift = stirling_shift(ops.digits)
  let terms = stirling_terms(ops.digits)
  let mut z = x
  let mut reciprocal = ops.zero
  while (ops.lt)(z, (ops.from_int)(shift)) {
    reciprocal = (ops.add)(reciprocal, (ops.div)(ops.one, z))
    z = (ops.add)(z, ops.one)
  }
  let two = (ops.from_int)(2)
  let mut sum = (ops.ln)(z)
  sum = (ops.sub)(sum, (ops.div)(ops.one, (ops.mul)(two, z)))
  let inverse_square = (ops.div)(ops.one, (ops.mul)(z, z))
  let mut power = (ops.div)(ops.one, (ops.mul)(z, z))
  let mut k : Int32 = 1
  while k <= terms {
    let term = (ops.div)(
      (ops.mul)((ops.bernoulli)(k), power),
      (ops.from_int)(2 * k),
    )
    sum = (ops.sub)(sum, term)
    power = (ops.mul)(power, inverse_square)
    k = k + 1
  }
  (ops.sub)(sum, reciprocal)
}

///|
/// The polygamma `ψ^(n)(x)`, the `n`-th derivative of the digamma.
///
/// `n = 0` is the digamma itself. For `n >= 1` the recurrence
/// `ψ^(n)(x) = ψ^(n)(x + 1) - (-1)^n n! / x^(n+1)` raises the argument, and the
/// expansion is the term-by-term derivative of the one `digamma` uses.
pub fn[T] polygamma(n : Int32, x : T, ops : Ops[T]) -> T {
  if n == 0 {
    return digamma(x, ops)
  }
  let shift = stirling_shift(ops.digits)
  let terms = stirling_terms(ops.digits)
  let mut z = x
  let mut factorial = ops.one
  let mut i : Int32 = 0
  while i < n {
    i = i + 1
    factorial = (ops.mul)(factorial, (ops.from_int)(i))
  }
  // The recurrence subtracts `(-1)^n n! / x^(n+1)` at every step up. It holds
  // for every `x` that is not a pole, so no reflection is needed here.
  let mut reciprocal = ops.zero
  while (ops.lt)(z, (ops.from_int)(shift)) {
    let mut power = ops.one
    let mut j : Int32 = 0
    while j <= n {
      power = (ops.mul)(power, z)
      j = j + 1
    }
    let term = (ops.div)(factorial, power)
    if n % 2 == 0 {
      reciprocal = (ops.add)(reciprocal, term)
    } else {
      reciprocal = (ops.sub)(reciprocal, term)
    }
    z = (ops.add)(z, ops.one)
  }
  // `(-1)^(n-1) (n-1)! / z^n`
  let mut leading = ops.one
  let mut j : Int32 = 1
  while j < n {
    leading = (ops.mul)(leading, (ops.from_int)(j))
    j = j + 1
  }
  let mut power_n = ops.one
  let mut m : Int32 = 0
  while m < n {
    power_n = (ops.mul)(power_n, z)
    m = m + 1
  }
  let mut sum = (ops.div)(leading, power_n)
  if n % 2 == 0 {
    sum = (ops.neg)(sum)
  }
  // `- (1/2) (-1)^n n! / z^(n+1)`
  let power_next = (ops.mul)(power_n, z)
  let half_term = (ops.div)(factorial, (ops.mul)((ops.from_int)(2), power_next))
  if n % 2 == 0 {
    sum = (ops.sub)(sum, half_term)
  } else {
    sum = (ops.add)(sum, half_term)
  }
  // `- (-1)^n Σ B_2k / (2k) · (2k)(2k+1)…(2k+n-1) / z^(2k+n)`
  let inverse = (ops.div)(ops.one, z)
  let mut power = (ops.div)(ops.one, power_n)
  let mut k : Int32 = 1
  while k <= terms {
    let two_k = 2 * k
    power = (ops.mul)(power, (ops.mul)(inverse, inverse))
    // `(2k)(2k+1)…(2k+n-1)` for the current `k`.
    let mut rising = ops.one
    let mut t : Int32 = 0
    while t < n {
      rising = (ops.mul)(rising, (ops.from_int)(two_k + t))
      t = t + 1
    }
    let coefficient = (ops.div)(
      (ops.mul)((ops.bernoulli)(k), rising),
      (ops.from_int)(two_k),
    )
    let term = (ops.mul)(coefficient, power)
    if n % 2 == 0 {
      sum = (ops.sub)(sum, term)
    } else {
      sum = (ops.add)(sum, term)
    }
    k = k + 1
  }
  (ops.sub)(sum, reciprocal)
}
