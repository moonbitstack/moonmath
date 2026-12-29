///|
/// `J_v` and `Y_v` for `2 < x < 8v² + 40`, by Steed's method.
///
/// The series cannot serve here — it cancels a value orders of magnitude below
/// the terms that form it — and the asymptotic expansion has not started to
/// converge. Steed's method is the standard answer: a continued fraction for
/// `J_(v+1)/J_v`, a second (complex) one for the ratio `Y_v/J_v`, and the
/// Wronskian to fix the scale. The order is split into an integer and a
/// remainder; the fraction answers for the remainder and the integer part is
/// reached by recurrence, backwards for `J` (the stable direction) and forwards
/// for `Y`.
///
/// The recurrence starts from an arbitrary tiny value because only ratios of its
/// terms are read at the end; the value is a guard against overflow, not a
/// datum. The method is used at the narrow widths where the series cannot yet
/// afford the cancellation this stretch costs, and left to the series at a width
/// that can.
fn[T] bessel_jy_steed(v : T, x : T, ops : Ops[T]) -> (T, T) {
  let two = (ops.from_int)(2)
  let pi = ops.pi
  let rounded = (ops.to_double)(v).round()
  let whole = rounded.to_int()
  let u = (ops.sub)(v, (ops.from_int)(whole))
  let init = (ops.from_decimal)("1e-150")
  let wronskian = (ops.div)(two, (ops.mul)(x, pi))
  // CF1: `f = -J_(v+1)/J_v`, and the sign of the denominator it converged on.
  let tolerance = (ops.from_decimal)("1e-\{ops.digits + 2}")
  let mut c = init
  let mut d = ops.zero
  let mut f = init
  let mut negative = false
  // The fraction converges in `O(x)` turns once `x` is past the order, so the
  // count follows the argument rather than a fixed ceiling.
  let ceiling = ((ops.to_double)(x) * 2.0 + 400.0).to_int()
  let mut k : Int32 = 1
  while k < ceiling {
    let a = (ops.neg)(ops.one)
    let b = (ops.div)((ops.mul)(two, (ops.add)(v, (ops.from_int)(k))), x)
    c = (ops.add)(b, (ops.div)(a, c))
    d = (ops.add)(b, (ops.mul)(a, d))
    if (ops.is_zero)(c) {
      c = init
    }
    if (ops.is_zero)(d) {
      d = init
    }
    d = (ops.div)(ops.one, d)
    let delta = (ops.mul)(c, d)
    f = (ops.mul)(f, delta)
    if (ops.lt)(d, ops.zero) {
      negative = !negative
    }
    let gap = (ops.sub)(delta, ops.one)
    if (ops.lt)((ops.abs)(gap), tolerance) {
      break
    }
    k = k + 1
  }
  let sign = if negative { (ops.neg)(ops.one) } else { ops.one }
  let ratio_fraction = (ops.neg)(f)
  // The backward recurrence for `J`: only ratios of consecutive terms are read,
  // so the starting value only has to keep the terms inside the width.
  let start = (ops.mul)(sign, init)
  let mut previous = (ops.mul)((ops.mul)(ratio_fraction, sign), init)
  let mut current = start
  let mut step = whole
  while step > 0 {
    let factor = (ops.div)(
      (ops.mul)(two, (ops.add)(u, (ops.from_int)(step))),
      x,
    )
    let next = (ops.sub)((ops.mul)(factor, current), previous)
    previous = current
    current = next
    step = step - 1
  }
  let ratio = (ops.div)(start, current)
  let derivative = (ops.div)(previous, current)
  // CF2: the complex fraction whose real and imaginary parts fix `Y_u/J_u`.
  let mut cr = (ops.div)((ops.div)((ops.neg)(ops.one), two), x)
  let mut ci = ops.one
  let mut fr = cr
  let mut fi = ci
  let square = (ops.mul)(u, u)
  let mut a = (ops.div)((ops.sub)((ops.from_decimal)("0.25"), square), x)
  let br = (ops.mul)(two, x)
  let mut bi = two
  let mut temp = (ops.add)((ops.mul)(cr, cr), ops.one)
  ci = (ops.add)(bi, (ops.div)((ops.mul)(a, cr), temp))
  cr = (ops.add)(br, (ops.div)(a, temp))
  let mut dr = br
  let mut di = bi
  temp = (ops.add)((ops.mul)(dr, dr), (ops.mul)(di, di))
  dr = (ops.div)(dr, temp)
  di = (ops.div)((ops.neg)(di), temp)
  let mut delta_r = (ops.sub)((ops.mul)(cr, dr), (ops.mul)(ci, di))
  let mut delta_i = (ops.add)((ops.mul)(ci, dr), (ops.mul)(cr, di))
  let hold = fr
  fr = (ops.sub)((ops.mul)(hold, delta_r), (ops.mul)(fi, delta_i))
  fi = (ops.add)((ops.mul)(hold, delta_i), (ops.mul)(fi, delta_r))
  k = 2
  while k < 4000 {
    let base = (ops.add)((ops.from_int)(k), (ops.from_decimal)("-0.5"))
    a = (ops.sub)((ops.mul)(base, base), square)
    bi = (ops.add)(bi, two)
    temp = (ops.add)((ops.mul)(cr, cr), (ops.mul)(ci, ci))
    cr = (ops.add)(br, (ops.div)((ops.mul)(a, cr), temp))
    ci = (ops.sub)(bi, (ops.div)((ops.mul)(a, ci), temp))
    dr = (ops.add)(br, (ops.mul)(a, dr))
    di = (ops.add)(bi, (ops.mul)(a, di))
    temp = (ops.add)((ops.mul)(dr, dr), (ops.mul)(di, di))
    dr = (ops.div)(dr, temp)
    di = (ops.div)((ops.neg)(di), temp)
    delta_r = (ops.sub)((ops.mul)(cr, dr), (ops.mul)(ci, di))
    delta_i = (ops.add)((ops.mul)(ci, dr), (ops.mul)(cr, di))
    let previous_fr = fr
    fr = (ops.sub)((ops.mul)(previous_fr, delta_r), (ops.mul)(fi, delta_i))
    fi = (ops.add)((ops.mul)(previous_fr, delta_i), (ops.mul)(fi, delta_r))
    let gap = (ops.add)(
      (ops.abs)((ops.sub)(delta_r, ops.one)),
      (ops.abs)(delta_i),
    )
    if (ops.lt)(gap, tolerance) {
      break
    }
    k = k + 1
  }
  let slope = (ops.sub)((ops.div)(u, x), derivative)
  let gamma = (ops.div)((ops.sub)(fr, slope), fi)
  let j_u = (ops.sqrt)(
    (ops.div)(wronskian, (ops.add)(fi, (ops.mul)(gamma, (ops.sub)(fr, slope)))),
  )
  let signed_j = if (ops.lt)(current, ops.zero) { (ops.neg)(j_u) } else { j_u }
  let j = (ops.mul)(signed_j, ratio)
  let y_u = (ops.mul)(gamma, signed_j)
  let y_next = (ops.mul)(
    y_u,
    (ops.sub)((ops.sub)((ops.div)(u, x), fr), (ops.div)(fi, gamma)),
  )
  let mut previous_y = y_u
  let mut current_y = y_next
  let mut index : Int32 = 1
  while index <= whole {
    let factor = (ops.div)(
      (ops.mul)(two, (ops.add)(u, (ops.from_int)(index))),
      x,
    )
    let next = (ops.sub)((ops.mul)(factor, current_y), previous_y)
    previous_y = current_y
    current_y = next
    index = index + 1
  }
  (j, previous_y)
}

///|
/// `J_v` and `Y_v` from the asymptotic expansion
/// `sqrt(2/(πx)) (cos χ P - sin χ Q)` and `sqrt(2/(πx)) (sin χ P + cos χ Q)`,
/// with `χ = x - (v/2 + 1/4)π` and the auxiliary sums `P` and `Q`.
fn[T] bessel_jy_asymptotic(v : T, x : T, ops : Ops[T]) -> (T, T) {
  let four = (ops.from_int)(4)
  let two = (ops.from_int)(2)
  let mu = (ops.mul)(four, (ops.mul)(v, v))
  let eight_x = (ops.mul)((ops.from_int)(8), x)
  let square = (ops.mul)(eight_x, eight_x)
  // The terms are carried as a ratio to the one before, not rebuilt from
  // factorials: a hundred terms of `(2m)!` run past what a double holds long
  // before the series is done, and `inf / inf` is a NaN rather than a term.
  let mut p = ops.one
  let mut q = (ops.div)((ops.sub)(mu, ops.one), eight_x)
  let mut term_p = (ops.neg)(
    (ops.div)(
      (ops.mul)((ops.sub)(mu, ops.one), (ops.sub)(mu, (ops.from_int)(9))),
      (ops.mul)(two, square),
    ),
  )
  let mut previous_size = (ops.abs)(term_p)
  let mut term_q = (ops.div)(
    (ops.neg)(
      (ops.mul)(
        (ops.mul)(
          (ops.sub)(mu, (ops.from_int)(1)),
          (ops.sub)(mu, (ops.from_int)(9)),
        ),
        (ops.sub)(mu, (ops.from_int)(25)),
      ),
    ),
    (ops.mul)((ops.from_int)(6), (ops.mul)(eight_x, square)),
  )
  let mut m : Int32 = 1
  while m <= 200 {
    if m > 1 {
      // `P` gains the factors `(μ - (4m-3)²)(μ - (4m-1)²)` over `(2m-1)(2m)(8x)²`.
      let low = (ops.from_int)(4 * m - 3)
      let high = (ops.from_int)(4 * m - 1)
      let ratio = (ops.div)(
        (ops.mul)(
          (ops.sub)(mu, (ops.mul)(low, low)),
          (ops.sub)(mu, (ops.mul)(high, high)),
        ),
        (ops.mul)(
          (ops.mul)((ops.from_int)(2 * m - 1), (ops.from_int)(2 * m)),
          square,
        ),
      )
      term_p = (ops.neg)((ops.mul)(term_p, ratio))
      // `Q` gains `(μ - (4m-1)²)(μ - (4m+1)²)` over `(2m)(2m+1)(8x)²`.
      let next = (ops.from_int)(4 * m + 1)
      let ratio_q = (ops.div)(
        (ops.mul)(
          (ops.sub)(mu, (ops.mul)(high, high)),
          (ops.sub)(mu, (ops.mul)(next, next)),
        ),
        (ops.mul)(
          (ops.mul)((ops.from_int)(2 * m), (ops.from_int)(2 * m + 1)),
          square,
        ),
      )
      term_q = (ops.neg)((ops.mul)(term_q, ratio_q))
    }
    // The series is asymptotic: once a term stops shrinking it is time to stop.
    if m > 1 && (ops.lt)(previous_size, (ops.abs)(term_p)) {
      break
    }
    p = (ops.add)(p, term_p)
    q = (ops.add)(q, term_q)
    previous_size = (ops.abs)(term_p)
    m = m + 1
  }
  let pi = ops.pi
  let scale = (ops.sqrt)((ops.div)(two, (ops.mul)(pi, x)))
  // The phase is `x - (v/2 + 1/4) π`, and forming it outright loses every digit
  // that `x` carries past the turn: at `x = 40000` the subtraction leaves a
  // dozen digits of a number the width had fifteen of. The angle is therefore
  // reduced to `(v/2 + 1/4) mod 2` turns and the sine and cosine are combined by
  // the addition formula, where the reduction has been done once, accurately,
  // and only the small angle is left to multiply.
  let quarter = (ops.div)(ops.one, four)
  let turns = (ops.add)((ops.div)(v, two), quarter)
  // `mod 2`, because the sine and cosine repeat every two turns of `π`.
  let halves = (ops.to_double)((ops.div)(turns, two)).floor()
  let reduced = (ops.sub)(
    turns,
    (ops.mul)(two, (ops.from_int)(halves.to_int())),
  )
  let angle = (ops.mul)(pi, reduced)
  let sine_v = (ops.sin)(angle)
  let cosine_v = (ops.cos)(angle)
  let sine_x = (ops.sin)(x)
  let cosine_x = (ops.cos)(x)
  let sine = (ops.sub)((ops.mul)(sine_x, cosine_v), (ops.mul)(sine_v, cosine_x))
  let cosine = (ops.add)(
    (ops.mul)(cosine_x, cosine_v),
    (ops.mul)(sine_x, sine_v),
  )
  let j = (ops.mul)(scale, (ops.sub)((ops.mul)(cosine, p), (ops.mul)(sine, q)))
  let y = (ops.mul)(scale, (ops.add)((ops.mul)(sine, p), (ops.mul)(cosine, q)))
  (j, y)
}

///|
/// `I_v` and `K_v` from `e^x/sqrt(2πx)` and `sqrt(π/(2x)) e^-x` times the
/// expansion in `a_m(μ)/(m! (8x)^m)`, which differs from the `P`/`Q` pair only
/// in how the rising product is stepped.
fn[T] bessel_ik_asymptotic(v : T, x : T, ops : Ops[T]) -> (T, T) {
  let four = (ops.from_int)(4)
  let two = (ops.from_int)(2)
  let mu = (ops.mul)(four, (ops.mul)(v, v))
  let eight_x = (ops.mul)((ops.from_int)(8), x)
  // The same ratio form as `J` and `Y`: `a_m / (m! (8x)^m)` is one multiplication
  // from the term before it, which keeps the intermediates the size of the terms
  // instead of the size of the factorial.
  let mut sum = ops.one
  let mut term = (ops.neg)((ops.div)((ops.sub)(mu, ops.one), eight_x))
  let mut previous = (ops.abs)(term)
  let mut k_sum = ops.one
  let mut k_term = (ops.div)((ops.sub)(mu, ops.one), eight_x)
  let mut m : Int32 = 1
  while m <= 200 {
    if m > 1 {
      let factor = (ops.from_int)(2 * m - 1)
      let ratio = (ops.neg)(
        (ops.div)(
          (ops.sub)(mu, (ops.mul)(factor, factor)),
          (ops.mul)((ops.from_int)(m), eight_x),
        ),
      )
      term = (ops.mul)(term, ratio)
      k_term = (ops.mul)(k_term, (ops.neg)(ratio))
    }
    // The series is asymptotic: once a term stops shrinking it is time to stop.
    if m > 1 && (ops.lt)(previous, (ops.abs)(term)) {
      break
    }
    sum = (ops.add)(sum, term)
    k_sum = (ops.add)(k_sum, k_term)
    previous = (ops.abs)(term)
    m = m + 1
  }
  let pi = ops.pi
  let growth = (ops.div)(
    (ops.exp)(x),
    (ops.sqrt)((ops.mul)((ops.mul)(two, pi), x)),
  )
  let decay = (ops.mul)(
    (ops.sqrt)((ops.div)(pi, (ops.mul)(two, x))),
    (ops.exp)((ops.neg)(x)),
  )
  ((ops.mul)(growth, sum), (ops.mul)(decay, k_sum))
}

///|
/// A base raised to a whole exponent, by repeated squaring.
///
/// The polynomial pieces of `Y_n` and `K_n` raise a negative base to a whole
/// power, which `Ops::pow` does not promise to do — it is `exp(y ln x)` and
/// wants a positive base. An integer exponent needs neither.
fn[T] power_of(base : T, exponent : Int32, ops : Ops[T]) -> T {
  if exponent == 0 {
    return ops.one
  }
  let magnitude = if exponent < 0 { 0 - exponent } else { exponent }
  let mut result = ops.one
  let mut square = base
  let mut remaining = magnitude
  while remaining > 0 {
    if remaining % 2 == 1 {
      result = (ops.mul)(result, square)
    }
    square = (ops.mul)(square, square)
    remaining = remaining / 2
  }
  if exponent < 0 {
    (ops.div)(ops.one, result)
  } else {
    result
  }
}

///|
/// `n!`, by the only way that works for a value the width cannot hold as a
/// double: one multiplication at a time.
fn[T] factorial(n : Int32, ops : Ops[T]) -> T {
  let mut value = ops.one
  let mut i : Int32 = 2
  while i <= n {
    value = (ops.mul)(value, (ops.from_int)(i))
    i = i + 1
  }
  value
}
