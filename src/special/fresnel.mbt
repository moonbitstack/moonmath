// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Fresnel integrals `(S(x), C(x))` using the standard normalized convention:
/// `S(x) = ∫_0^x sin(π t² / 2) dt`, `C(x) = ∫_0^x cos(π t² / 2) dt`.
pub fn fresnel(x : Double) -> (Double, Double) {
  if x == 0.0 {
    return (0.0, 0.0)
  }
  let sign = if x < 0.0 { -1.0 } else { 1.0 }
  let a = x.abs()
  let half_pi = 0.5 * @math.PI
  let (s, c) = if a <= 2.4 {
    // Convergent power series around 0.
    let arg = half_pi * a * a
    let arg2 = arg * arg
    let mut sum_c = a
    let mut term_c = a
    let mut sum_s = a * arg / 3.0
    let mut term_s = a * arg
    for n in 1..<50 {
      let fn_ = n.to_double()
      term_c = -term_c * arg2 / ((2.0 * fn_ - 1.0) * (2.0 * fn_))
      sum_c = sum_c + term_c / (4.0 * fn_ + 1.0)
      term_s = -term_s * arg2 / (2.0 * fn_ * (2.0 * fn_ + 1.0))
      sum_s = sum_s + term_s / (4.0 * fn_ + 3.0)
      if term_c.abs() <= 1.0e-16 && term_s.abs() <= 1.0e-16 {
        break
      }
    }
    (sum_s, sum_c)
  } else {
    // Asymptotic expansion in terms of auxiliary functions f and g (DLMF 7.12).
    let pi_x = @math.PI * a
    let u = 1.0 / (pi_x * a)
    let u2 = u * u
    let mut f = 1.0
    let mut g = 1.0
    let mut tf = 1.0
    let mut tg = 1.0
    let mut prev_f = 1.0
    let mut prev_g = 1.0
    for n in 1..<25 {
      let fn_ = n.to_double()
      tf = -tf * (4.0 * fn_ - 3.0) * (4.0 * fn_ - 1.0) * u2
      if tf.abs() > prev_f.abs() {
        break
      }
      prev_f = tf
      f = f + tf
      tg = -tg * (4.0 * fn_ - 1.0) * (4.0 * fn_ + 1.0) * u2
      if tg.abs() > prev_g.abs() {
        break
      }
      prev_g = tg
      g = g + tg
      if tf.abs() < 1.0e-16 && tg.abs() < 1.0e-16 {
        break
      }
    }
    let f_val = f / pi_x
    let g_val = g / (pi_x * pi_x * a)
    let theta = half_pi * a * a
    let ct = @math.cos(theta)
    let st = @math.sin(theta)
    let cc = 0.5 + f_val * st - g_val * ct
    let ss = 0.5 - f_val * ct - g_val * st
    (ss, cc)
  }
  (sign * s, sign * c)
}

///|
/// Sine integral `Si(x) = ∫_0^x sin(t)/t dt` for real `x`.
pub fn sinint(x : Double) -> Double {
  if x == 0.0 {
    return 0.0
  }
  let sign = if x < 0.0 { -1.0 } else { 1.0 }
  let a = x.abs()
  if a <= 10.0 {
    let a2 = a * a
    let mut sum = a
    let mut term = a
    for k in 1..<80 {
      let fk = k.to_double()
      term = -term * a2 / (2.0 * fk * (2.0 * fk + 1.0))
      let add = term / (2.0 * fk + 1.0)
      sum = sum + add
      if add.abs() <= 1.0e-16 * sum.abs() {
        break
      }
    }
    sign * sum
  } else {
    // 16-panel midpoint-corrected Simpson isn't accurate enough; use asymptotic series.
    let inv = 1.0 / a
    let inv2 = inv * inv
    let mut f = 1.0
    let mut g = 1.0
    let mut tf = 1.0
    let mut tg = 1.0
    let mut prev = 1.0
    for k in 1..<25 {
      let fk = k.to_double()
      tf = -tf * (2.0 * fk - 1.0) * (2.0 * fk) * inv2
      if tf.abs() > prev.abs() {
        break
      }
      prev = tf
      f = f + tf
      tg = -tg * (2.0 * fk) * (2.0 * fk + 1.0) * inv2
      if tg.abs() < tf.abs() * 100.0 {
        g = g + tg
      }
    }
    sign * (0.5 * @math.PI - (f * @math.cos(a) + g * inv * @math.sin(a)) * inv)
  }
}

///|
/// Cosine integral `Ci(x) = γ + ln(x) + ∫_0^x (cos(t) - 1)/t dt` for `x > 0`.
pub fn cosint(x : Double) -> Double {
  let euler_gamma = 0.5772156649015328606
  if x <= 0.0 {
    return -1.0 / 0.0
  }
  if x <= 10.0 {
    let x2 = x * x
    let mut sum = 0.0
    let mut term = 1.0
    for k in 1..<80 {
      let fk = k.to_double()
      term = -term * x2 / ((2.0 * fk - 1.0) * (2.0 * fk))
      let add = term / (2.0 * fk)
      sum = sum + add
      if add.abs() <= 1.0e-16 * (sum.abs() + 1.0) {
        break
      }
    }
    euler_gamma + @math.ln(x) + sum
  } else {
    let inv = 1.0 / x
    let inv2 = inv * inv
    let mut f = 1.0
    let mut g = 1.0
    let mut tf = 1.0
    let mut tg = 1.0
    let mut prev = 1.0
    for k in 1..<25 {
      let fk = k.to_double()
      tf = -tf * (2.0 * fk - 1.0) * (2.0 * fk) * inv2
      if tf.abs() > prev.abs() {
        break
      }
      prev = tf
      f = f + tf
      tg = -tg * (2.0 * fk) * (2.0 * fk + 1.0) * inv2
      if tg.abs() < tf.abs() * 100.0 {
        g = g + tg
      }
    }
    (f * @math.sin(x) - g * inv * @math.cos(x)) * inv
  }
}
