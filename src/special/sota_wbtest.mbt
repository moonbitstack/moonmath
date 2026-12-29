// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "airy wronskian identity across real axis" {
  let inv_pi = 1.0 / @math.PI
  let xs : FixedArray[Double] = [-8.0, -3.0, -1.0, 0.0, 1.0, 3.0, 8.0]
  for x in xs {
    let (ai, aip, bi, bip) = airy(x)
    let w = ai * bip - aip * bi
    assert_true((w - inv_pi).abs() < 1.0e-9)
  }
}

///|
test "fresnel sinint cosint and scaled bessel" {
  let (s0, c0) = fresnel(0.0)
  assert_eq(s0, 0.0)
  assert_eq(c0, 0.0)
  let (s1, c1) = fresnel(1.0)
  assert_true((s1 - 0.43825914739035476).abs() < 1.0e-11)
  assert_true((c1 - 0.7798934003768228).abs() < 1.0e-11)
  let (s5, c5) = fresnel(5.0)
  assert_true((s5 - 0.4991913819171181).abs() < 1.0e-9)
  assert_true((c5 - 0.5636311887040122).abs() < 1.0e-9)
  assert_true((sinint(1.0) - 0.946083070367183).abs() < 1.0e-12)
  assert_true((cosint(1.0) - 0.33740392290096813).abs() < 1.0e-12)
  let i0e_1000 = bessel_i0e(1000.0)
  assert_true(i0e_1000 > 0.0 && i0e_1000 < 0.02)
  assert_true((sph_bessel_j(0, 1.0) - @math.sin(1.0)).abs() < 1.0e-12)
}
