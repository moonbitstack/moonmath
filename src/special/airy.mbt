// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Airy functions `(Ai(x), Ai'(x), Bi(x), Bi'(x))` for real `x`.
///
/// Uses convergent power series for `|x| <= 4.5` and Poincaré asymptotic
/// expansions for large positive and negative `x`.
pub fn airy(x : Double) -> (Double, Double, Double, Double) {
  let c1 = 0.35502805388781723926 // 1 / (3^(2/3) * Gamma(2/3))
  let c2 = 0.25881940379280679840 // 1 / (3^(1/3) * Gamma(1/3))
  let sqrt3 = 1.7320508075688772935
  let inv_sqrt_pi = 0.56418958354775628695
  if x.abs() <= 4.5 {
    // Power series for f(x) and g(x)
    let x3 = x * x * x
    let mut f = 1.0
    let mut fp = 0.0
    let mut tf = 1.0
    let mut g = x
    let mut gp = 1.0
    let mut tg = x
    for k in 1..<80 {
      let fk = k.to_double()
      tf = tf * x3 / ((3.0 * fk - 1.0) * (3.0 * fk))
      let dfp = tf * (3.0 * fk) / (if x == 0.0 { 1.0 } else { x })
      f = f + tf
      if x != 0.0 {
        fp = fp + dfp
      }
      tg = tg * x3 / (3.0 * fk * (3.0 * fk + 1.0))
      let dgp = tg * (3.0 * fk + 1.0) / (if x == 0.0 { 1.0 } else { x })
      g = g + tg
      if x != 0.0 {
        gp = gp + dgp
      }
      if tf.abs() <= 1.0e-17 * f.abs() && tg.abs() <= 1.0e-17 * (g.abs() + 1.0) {
        break
      }
    }
    let ai = c1 * f - c2 * g
    let aip = c1 * fp - c2 * gp
    let bi = sqrt3 * (c1 * f + c2 * g)
    let bip = sqrt3 * (c1 * fp + c2 * gp)
    return (ai, aip, bi, bip)
  }
  if x > 0.0 {
    let sx = x.sqrt()
    let z = 2.0 / 3.0 * x * sx
    let ez = @math.exp(-z)
    let ezp = @math.exp(z)
    let inv_z = 1.0 / z
    let mut sum_ai = 1.0
    let mut sum_aip = 1.0
    let mut sum_bi = 1.0
    let mut sum_bip = 1.0
    let mut u = 1.0
    let mut prev_u = 1.0
    let mut sign = -1.0
    for k in 1..<25 {
      let fk = k.to_double()
      u = u *
        ((6.0 * fk - 5.0) * (6.0 * fk - 3.0) * (6.0 * fk - 1.0)) /
        (216.0 * fk * (2.0 * fk - 1.0)) *
        inv_z
      if u.abs() > prev_u.abs() {
        break
      }
      prev_u = u
      let v = u * (-(6.0 * fk + 1.0) / (6.0 * fk - 1.0))
      sum_ai = sum_ai + sign * u
      sum_aip = sum_aip + sign * v
      sum_bi = sum_bi + u
      sum_bip = sum_bip + v
      sign = -sign
      if u.abs() < 1.0e-16 {
        break
      }
    }
    let p4 = x.sqrt().sqrt()
    let ai = 0.5 * inv_sqrt_pi * ez / p4 * sum_ai
    let aip = -0.5 * inv_sqrt_pi * ez * p4 * sum_aip
    let bi = inv_sqrt_pi * ezp / p4 * sum_bi
    let bip = inv_sqrt_pi * ezp * p4 * sum_bip
    (ai, aip, bi, bip)
  } else {
    let ax = -x
    let sx = ax.sqrt()
    let z = 2.0 / 3.0 * ax * sx
    let phi = z - 0.25 * @math.PI
    let sp = @math.sin(phi)
    let cp = @math.cos(phi)
    let inv_z = 1.0 / z
    let mut pe = 1.0
    let mut po = 0.0
    let mut qe = 1.0
    let mut qo = 0.0
    let mut u = 1.0
    let mut prev_u = 1.0
    let mut sign = -1.0
    for k in 1..<25 {
      let fk = k.to_double()
      u = u *
        ((6.0 * fk - 5.0) * (6.0 * fk - 3.0) * (6.0 * fk - 1.0)) /
        (216.0 * fk * (2.0 * fk - 1.0)) *
        inv_z
      if u.abs() > prev_u.abs() {
        break
      }
      prev_u = u
      let v = u * (-(6.0 * fk + 1.0) / (6.0 * fk - 1.0))
      if k % 2 == 0 {
        pe = pe + sign * u
        qe = qe + sign * v
        sign = -sign
      } else {
        po = po + sign * u
        qo = qo + sign * v
      }
      if u.abs() < 1.0e-16 {
        break
      }
    }
    let p4 = ax.sqrt().sqrt()
    let ai = inv_sqrt_pi / p4 * (-sp * pe + cp * po)
    let aip = -inv_sqrt_pi * p4 * (cp * qe + sp * qo)
    let bi = inv_sqrt_pi / p4 * (cp * pe + sp * po)
    let bip = inv_sqrt_pi * p4 * (-sp * qe + cp * qo)
    (ai, aip, bi, bip)
  }
}
