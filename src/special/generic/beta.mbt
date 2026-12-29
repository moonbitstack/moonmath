///|
/// The regularised lower incomplete gamma `P(a, x) = γ(a, x) / Γ(a)`.
///
/// The power series `x^a e^-x Σ x^n / (a(a+1)…(a+n))` converges quickly while
/// `x` is below `a + 1`; past that the continued fraction for the upper tail is
/// the better one, and `P = 1 - Q` completes the range.
pub fn[T] gammainc(a : T, x : T, ops : Ops[T]) -> T {
  if (ops.le)(x, ops.zero) {
    return ops.zero
  }
  let one = ops.one
  let threshold = (ops.add)(a, one)
  if (ops.lt)(x, threshold) {
    let mut term = (ops.div)(one, a)
    let mut sum = term
    let mut n : Int32 = 0
    while n < 1000 {
      n = n + 1
      term = (ops.div)((ops.mul)(term, x), (ops.add)(a, (ops.from_int)(n)))
      sum = (ops.add)(sum, term)
      if (ops.lt)((ops.abs)(term), (ops.mul)((ops.abs)(sum), tiny(ops))) {
        break
      }
    }
    let leading = (ops.exp)(
      (ops.add)(
        (ops.sub)((ops.mul)(a, (ops.ln)(x)), x),
        (ops.neg)(lgamma(a, ops)),
      ),
    )
    (ops.mul)(sum, leading)
  } else {
    (ops.sub)(one, gammainc_upper(a, x, ops))
  }
}

///|
/// The regularised upper incomplete gamma `Q(a, x)`, by the continued fraction
/// of Legendre, evaluated with the modified Lentz algorithm.
pub fn[T] gammaincc(a : T, x : T, ops : Ops[T]) -> T {
  if (ops.le)(x, ops.zero) {
    return ops.one
  }
  let one = ops.one
  let threshold = (ops.add)(a, one)
  if (ops.lt)(x, threshold) {
    (ops.sub)(one, gammainc(a, x, ops))
  } else {
    gammainc_upper(a, x, ops)
  }
}

///|
/// `Q(a, x) = e^-x x^a / Γ(a) · 1 / (x + 1 - a - 1·(1-a) / (x + 3 - a - ...))`.
fn[T] gammainc_upper(a : T, x : T, ops : Ops[T]) -> T {
  let one = ops.one
  let tiny_value = lentz_floor(ops)
  let mut b = (ops.add)((ops.sub)(x, a), one)
  let mut c = (ops.div)(one, tiny_value)
  let mut d = (ops.div)(one, b)
  let mut h = d
  let mut i : Int32 = 1
  while i < 1000 {
    let i_value = (ops.from_int)(i)
    let an = (ops.neg)((ops.mul)(i_value, (ops.sub)(i_value, a)))
    b = (ops.add)(b, (ops.from_int)(2))
    d = (ops.add)((ops.mul)(an, d), b)
    if (ops.lt)((ops.abs)(d), tiny_value) {
      d = tiny_value
    }
    c = (ops.add)(b, (ops.div)(an, c))
    if (ops.lt)((ops.abs)(c), tiny_value) {
      c = tiny_value
    }
    d = (ops.div)(one, d)
    let delta = (ops.mul)(d, c)
    h = (ops.mul)(h, delta)
    if (ops.lt)((ops.abs)((ops.sub)(delta, one)), tiny(ops)) {
      break
    }
    i = i + 1
  }
  let leading = (ops.exp)(
    (ops.add)(
      (ops.sub)((ops.mul)(a, (ops.ln)(x)), x),
      (ops.neg)(lgamma(a, ops)),
    ),
  )
  (ops.mul)(h, leading)
}

///|
/// The regularised incomplete beta `I_x(a, b)`.
///
/// The continued fraction is evaluated for whichever of `x` and `1 - x` is the
/// smaller, and the symmetry `I_x(a, b) = 1 - I_(1-x)(b, a)` supplies the rest,
/// so the fraction always runs where it converges.
pub fn[T] incbeta(a : T, b : T, x : T, ops : Ops[T]) -> T {
  if (ops.le)(x, ops.zero) {
    return ops.zero
  }
  if (ops.le)(ops.one, x) {
    return ops.one
  }
  let one = ops.one
  let front = (ops.exp)(
    (ops.add)(
      (ops.add)(
        (ops.sub)(
          (ops.sub)(lgamma((ops.add)(a, b), ops), lgamma(a, ops)),
          lgamma(b, ops),
        ),
        (ops.mul)(a, (ops.ln)(x)),
      ),
      (ops.mul)(b, (ops.ln)((ops.sub)(one, x))),
    ),
  )
  let two = (ops.from_int)(2)
  let pivot = (ops.div)((ops.add)(a, one), (ops.add)((ops.add)(a, b), two))
  if (ops.lt)(x, pivot) {
    (ops.div)((ops.mul)(front, beta_fraction(a, b, x, ops)), a)
  } else {
    (ops.sub)(
      one,
      (ops.div)(
        (ops.mul)(front, beta_fraction(b, a, (ops.sub)(one, x), ops)),
        b,
      ),
    )
  }
}

///|
/// The continued fraction the incomplete beta is evaluated through, by the
/// modified Lentz algorithm.
fn[T] beta_fraction(a : T, b : T, x : T, ops : Ops[T]) -> T {
  let one = ops.one
  let tiny_value = lentz_floor(ops)
  let sum = (ops.add)(a, b)
  let plus = (ops.add)(a, one)
  let minus = (ops.sub)(a, one)
  let mut c = one
  let mut d = (ops.sub)(one, (ops.div)((ops.mul)(sum, x), plus))
  if (ops.lt)((ops.abs)(d), tiny_value) {
    d = tiny_value
  }
  d = (ops.div)(one, d)
  let mut h = d
  let mut m : Int32 = 1
  while m < 1000 {
    let m2 = 2 * m
    let m_value = (ops.from_int)(m)
    // The even step.
    let numerator = (ops.mul)((ops.mul)(m_value, (ops.sub)(b, m_value)), x)
    let denominator = (ops.mul)(
      (ops.add)(minus, (ops.from_int)(m2)),
      (ops.add)(a, (ops.from_int)(m2)),
    )
    let aa = (ops.div)(numerator, denominator)
    d = (ops.add)(one, (ops.mul)(aa, d))
    if (ops.lt)((ops.abs)(d), tiny_value) {
      d = tiny_value
    }
    c = (ops.add)(one, (ops.div)(aa, c))
    if (ops.lt)((ops.abs)(c), tiny_value) {
      c = tiny_value
    }
    d = (ops.div)(one, d)
    h = (ops.mul)(h, (ops.mul)(d, c))
    // The odd step.
    let numerator2 = (ops.mul)(
      (ops.neg)((ops.add)(a, m_value)),
      (ops.add)(sum, m_value),
    )
    let denominator2 = (ops.mul)(
      (ops.add)(a, (ops.from_int)(m2)),
      (ops.add)(plus, (ops.from_int)(m2)),
    )
    let aa2 = (ops.div)((ops.mul)(numerator2, x), denominator2)
    d = (ops.add)(one, (ops.mul)(aa2, d))
    if (ops.lt)((ops.abs)(d), tiny_value) {
      d = tiny_value
    }
    c = (ops.add)(one, (ops.div)(aa2, c))
    if (ops.lt)((ops.abs)(c), tiny_value) {
      c = tiny_value
    }
    d = (ops.div)(one, d)
    let delta = (ops.mul)(d, c)
    h = (ops.mul)(h, delta)
    if (ops.lt)((ops.abs)((ops.sub)(delta, one)), tiny(ops)) {
      break
    }
    m = m + 1
  }
  h
}

///|
/// The convergence threshold for this width, as a fraction of the running sum.
///
/// It is set just past the last digit the width holds rather than a couple of
/// digits inside it: a series whose terms are much larger than its result — the
/// logarithmic series of an integer-order Bessel function is the example — hands
/// those digits back to the cancellation, and stopping early would throw away
/// more than the cancellation already did.
fn[T] tiny(ops : Ops[T]) -> T {
  (ops.from_decimal)("1e-\{ops.digits + 2}")
}

///|
/// The floor a modified Lentz step divides by. It only has to be a value the
/// width can hold and that no legitimate denominator reaches. Stating it a couple
/// of digits inside the width — rather than at the very bottom the type would
/// take — keeps the guard from running into the rounding of the last places the
/// run is still working on.
fn[T] lentz_floor(ops : Ops[T]) -> T {
  if ops.digits <= 20 {
    (ops.from_decimal)("1e-300")
  } else {
    (ops.from_decimal)("1e-\{ops.digits - 2}")
  }
}
