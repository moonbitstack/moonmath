// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn batch_next_u32(state : Ref[UInt32]) -> UInt32 {
  let mut x = state.val
  x = x ^ (x << 13)
  x = x ^ (x >> 17)
  x = x ^ (x << 5)
  state.val = x
  x
}

///|
fn batch_next_float(state : Ref[UInt32]) -> Float {
  Float::from_uint(batch_next_u32(state) & 0x00FF_FFFFU) / 16777216.0
}

///|
fn batch_ulp_diff(a : Float, b : Float) -> Int32 {
  if a == b {
    return 0
  }
  let ia = a.reinterpret_as_int()
  let ib = b.reinterpret_as_int()
  let diff = ia - ib
  if diff < 0 {
    -diff
  } else {
    diff
  }
}

///|
fn assert_vec3_ulp(a : Vec3, b : Vec3, max_ulp : Int32) -> Unit raise {
  assert_true(batch_ulp_diff(a.x, b.x) <= max_ulp)
  assert_true(batch_ulp_diff(a.y, b.y) <= max_ulp)
  assert_true(batch_ulp_diff(a.z, b.z) <= max_ulp)
}

///|
test "batch: transform_points3_batch and transform_vectors3_batch all remainders" {
  let m = Mat4::from_translation({ x: 3.0, y: -4.0, z: 5.5, }) *
    Mat4::from_axis_angle(Vec3::new(1.0, 2.0, 3.0).normalize(), 0.7) *
    Mat4::from_scale({ x: 2.0, y: 0.5, z: -1.5, })
  let sizes = [0, 1, 2, 3, 4, 5, 6, 7, 13]
  for n in sizes {
    let rng = Ref(0x1234_5678U + n.reinterpret_as_uint())
    let src : FixedArray[Vec3] = FixedArray::makei(n, _ => {
      x: batch_next_float(rng) * 20.0 - 10.0,
      y: batch_next_float(rng) * 20.0 - 10.0,
      z: batch_next_float(rng) * 20.0 - 10.0,
    })
    let dst_p = FixedArray::make(n, Vec3::zero())
    let dst_v = FixedArray::make(n, Vec3::zero())
    transform_points3_batch(m, src, dst_p)
    transform_vectors3_batch(m, src, dst_v)
    for i in 0..<n {
      assert_vec3_ulp(dst_p[i], m.transform_point(src[i]), 0)
      assert_vec3_ulp(dst_v[i], m.transform_vector(src[i]), 0)
    }
  }
}

///|
test "batch: perspective transform_points3_batch matches scalar" {
  let m = Mat4::perspective(half_pi * 0.8, 16.0 / 9.0, 0.1, 200.0)
  let src : FixedArray[Vec3] = [
    { x: 0.0, y: 0.0, z: -1.0, },
    { x: 1.5, y: -2.0, z: -10.0, },
    { x: -3.0, y: 4.0, z: -50.0, },
    { x: 0.25, y: 0.5, z: -0.2, },
    { x: 2.0, y: -1.0, z: -100.0, },
  ]
  let dst = FixedArray::make(5, Vec3::zero())
  transform_points3_batch(m, src, dst)
  for i in 0..<5 {
    assert_vec3_ulp(dst[i], m.transform_point(src[i]), 0)
  }
}

///|
test "batch: matmul4_batch all remainders" {
  let sizes = [0, 1, 2, 3, 4, 7]
  for n in sizes {
    let lhs : FixedArray[Mat4] = FixedArray::makei(n, i => {
      Mat4::from_translation({
        x: Float::from_int(i),
        y: Float::from_int(i) * 0.5,
        z: -1.0,
      })
    })
    let rhs : FixedArray[Mat4] = FixedArray::makei(n, i => {
      Mat4::from_scale({ x: 1.0 + Float::from_int(i) * 0.1, y: 2.0, z: 0.5, })
    })
    let dst = FixedArray::make(n, Mat4::zero())
    matmul4_batch(lhs, rhs, dst)
    for i in 0..<n {
      assert_eq(dst[i], lhs[i] * rhs[i])
    }
  }
}

///|
test "batch: aabb3_transform_batch matches Aabb3::transform" {
  let m = Mat4::from_translation({ x: -2.0, y: 5.0, z: 1.0, }) *
    Mat4::from_axis_angle(Vec3::new(0.0, 1.0, 1.0).normalize(), 0.9)
  let sizes = [0, 1, 2, 3, 4, 6]
  for n in sizes {
    let src : FixedArray[Aabb3] = FixedArray::makei(n, i => {
      let base = Float::from_int(i)
      Aabb3::new({ x: -1.0 - base, y: -0.5, z: 0.0, }, {
        x: 1.0,
        y: 2.0 + base,
        z: 3.0,
      })
    })
    let dst = FixedArray::make(n, Aabb3::empty())
    aabb3_transform_batch(m, src, dst)
    for i in 0..<n {
      let expected = src[i].transform(m)
      assert_vec3_ulp(dst[i].min, expected.min, 0)
      assert_vec3_ulp(dst[i].max, expected.max, 0)
    }
  }
}

///|
test "batch: skin_lbs_batch and skin_dqs_batch match scalar reference" {
  let bone_mats : FixedArray[Mat4] = [
    Mat4::identity(),
    Mat4::from_translation({ x: 2.0, y: 0.0, z: 0.0, }) *
    Mat4::from_axis_angle(Vec3::new(0.0, 0.0, 1.0), half_pi),
    Mat4::from_translation({ x: -1.0, y: 3.0, z: 1.0, }) *
    Mat4::from_axis_angle(Vec3::new(1.0, 0.0, 0.0), pi),
    Mat4::from_translation({ x: 0.5, y: -2.0, z: 4.0, }) *
    Mat4::from_axis_angle(Vec3::new(0.0, 1.0, 0.0), 0.4),
  ]
  let bone_dqs : FixedArray[DualQuat] = [
    DualQuat::identity(),
    DualQuat::from_rotation_translation(
      Quat::from_axis_angle(Vec3::new(0.0, 0.0, 1.0), half_pi),
      { x: 2.0, y: 0.0, z: 0.0, },
    ),
    // Negated quaternion tests antipodal hemisphere alignment.
    -DualQuat::from_rotation_translation(
      Quat::from_axis_angle(Vec3::new(1.0, 0.0, 0.0), pi),
      { x: -1.0, y: 3.0, z: 1.0, },
    ),
    DualQuat::from_rotation_translation(
      Quat::from_axis_angle(Vec3::new(0.0, 1.0, 0.0), 0.4),
      { x: 0.5, y: -2.0, z: 4.0, },
    ),
  ]
  let sizes = [0, 1, 2, 3, 4, 5, 6, 7, 11]
  for n in sizes {
    let rng = Ref(0xDEAD_BEEFU + n.reinterpret_as_uint())
    let pos : FixedArray[Vec3] = FixedArray::makei(n, _ => {
      x: batch_next_float(rng) * 4.0 - 2.0,
      y: batch_next_float(rng) * 4.0 - 2.0,
      z: batch_next_float(rng) * 4.0 - 2.0,
    })
    let jts : FixedArray[UVec4] = FixedArray::makei(n, i => {
      let b = (i % 4).reinterpret_as_uint()
      UVec4::new(b, (b + 1U) % 4U, (b + 2U) % 4U, (b + 3U) % 4U)
    })
    let wts : FixedArray[Vec4] = FixedArray::makei(n, _ => {
      let w0 = batch_next_float(rng)
      let w1 = batch_next_float(rng)
      let w2 = batch_next_float(rng)
      let w3 = batch_next_float(rng)
      let s = w0 + w1 + w2 + w3
      Vec4::new(w0 / s, w1 / s, w2 / s, w3 / s)
    })
    let out_lbs = FixedArray::make(n, Vec3::zero())
    let out_dqs = FixedArray::make(n, Vec3::zero())
    skin_lbs_batch(pos, jts, wts, bone_mats, out_lbs)
    skin_dqs_batch(pos, jts, wts, bone_dqs, out_dqs)
    for i in 0..<n {
      let p = pos[i]
      let j = jts[i]
      let w = wts[i]
      let expected_lbs = bone_mats[j.x.reinterpret_as_int()]
        .transform_point(p)
        .scale(w.x) +
        bone_mats[j.y.reinterpret_as_int()].transform_point(p).scale(w.y) +
        bone_mats[j.z.reinterpret_as_int()].transform_point(p).scale(w.z) +
        bone_mats[j.w.reinterpret_as_int()].transform_point(p).scale(w.w)
      assert_vec3_ulp(out_lbs[i], expected_lbs, 1)
      let d0 = bone_dqs[j.x.reinterpret_as_int()]
      let d1 = bone_dqs[j.y.reinterpret_as_int()]
      let d2 = bone_dqs[j.z.reinterpret_as_int()]
      let d3 = bone_dqs[j.w.reinterpret_as_int()]
      let s1 = if d0.dot(d1) < 0.0 { -w.y } else { w.y }
      let s2 = if d0.dot(d2) < 0.0 { -w.z } else { w.z }
      let s3 = if d0.dot(d3) < 0.0 { -w.w } else { w.w }
      let expected_dqs = (d0.scale(w.x) +
        d1.scale(s1) +
        d2.scale(s2) +
        d3.scale(s3))
        .normalize()
        .transform_point(p)
      assert_vec3_ulp(out_dqs[i], expected_dqs, 1)
    }
  }
}

///|
test "batch: skin_dqs_batch preserves rigid distance under 180-degree twist" {
  let d0 = DualQuat::identity()
  let d1 = DualQuat::from_rotation_translation(
    Quat::from_axis_angle(Vec3::new(0.0, 1.0, 0.0), pi),
    Vec3::zero(),
  )
  let p = Vec3::new(1.0, 0.0, 0.0)
  let pos : FixedArray[Vec3] = [p]
  let jts : FixedArray[UVec4] = [UVec4::new(0U, 1U, 0U, 0U)]
  let wts : FixedArray[Vec4] = [Vec4::new(0.5, 0.5, 0.0, 0.0)]
  let dst = FixedArray::make(1, Vec3::zero())
  skin_dqs_batch(pos, jts, wts, [d0, d1], dst)
  assert_true(approx(dst[0].length(), 1.0, eps=1.0e-5))
}

///|
test "batch: skin_dqs_batch handles zero first weight" {
  let d0 = DualQuat::identity()
  let d1 = DualQuat::from_rotation_translation(
    Quat::from_axis_angle(Vec3::new(0.0, 0.0, 1.0), half_pi),
    Vec3::new(2.0, 0.0, 0.0),
  )
  let pos : FixedArray[Vec3] = [Vec3::new(1.0, 0.0, 0.0)]
  let jts : FixedArray[UVec4] = [UVec4::new(0U, 1U, 0U, 0U)]
  let wts : FixedArray[Vec4] = [Vec4::new(0.0, 1.0, 0.0, 0.0)]
  let dst = FixedArray::make(1, Vec3::zero())
  skin_dqs_batch(pos, jts, wts, [d0, d1], dst)
  assert_vec3_ulp(dst[0], d1.transform_point(pos[0]), 1)
}
