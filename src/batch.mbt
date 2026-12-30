// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Transform one 3D point by a column-major `Mat4`, matching
/// `Mat4::transform_point` operation order.
fn batch_xf_point(m : Mat4, p : Vec3) -> Vec3 {
  let w = m.c0.w * p.x + m.c1.w * p.y + m.c2.w * p.z + m.c3.w
  let x = m.c0.x * p.x + m.c1.x * p.y + m.c2.x * p.z + m.c3.x
  let y = m.c0.y * p.x + m.c1.y * p.y + m.c2.y * p.z + m.c3.y
  let z = m.c0.z * p.x + m.c1.z * p.y + m.c2.z * p.z + m.c3.z
  if w == 0.0 || w == 1.0 {
    { x, y, z, }
  } else {
    { x: x / w, y: y / w, z: z / w, }
  }
}

///|
/// Transform one 3D direction vector by a column-major `Mat4`, matching
/// `Mat4::transform_vector` operation order.
fn batch_xf_vec(m : Mat4, v : Vec3) -> Vec3 {
  {
    x: m.c0.x * v.x + m.c1.x * v.y + m.c2.x * v.z,
    y: m.c0.y * v.x + m.c1.y * v.y + m.c2.y * v.z,
    z: m.c0.z * v.x + m.c1.z * v.y + m.c2.z * v.z,
  }
}

///|
/// Transform one `Aabb3` by `m` with zero heap allocation, matching
/// `Aabb3::transform` exactly.
fn batch_xf_aabb(m : Mat4, box : Aabb3) -> Aabb3 {
  let lx = box.min.x
  let ly = box.min.y
  let lz = box.min.z
  let hx = box.max.x
  let hy = box.max.y
  let hz = box.max.z
  let c0 = batch_xf_point(m, { x: lx, y: ly, z: lz, })
  let c1 = batch_xf_point(m, { x: hx, y: ly, z: lz, })
  let c2 = batch_xf_point(m, { x: hx, y: hy, z: lz, })
  let c3 = batch_xf_point(m, { x: lx, y: hy, z: lz, })
  let c4 = batch_xf_point(m, { x: lx, y: ly, z: hz, })
  let c5 = batch_xf_point(m, { x: hx, y: ly, z: hz, })
  let c6 = batch_xf_point(m, { x: hx, y: hy, z: hz, })
  let c7 = batch_xf_point(m, { x: lx, y: hy, z: hz, })
  let lo = c0.min(c1).min(c2).min(c3).min(c4).min(c5).min(c6).min(c7)
  let hi = c0.max(c1).max(c2).max(c3).max(c4).max(c5).max(c6).max(c7)
  { min: lo, max: hi, }
}

///|
/// Transform a batch of 3D points by `m`, writing into `dst`.
///
/// Processes `min(src.length(), dst.length())` elements in 4-wide unrolled
/// lanes with a branchless tail pass. Each output matches
/// `m.transform_point(src[i])` exactly.
pub fn transform_points3_batch(
  m : Mat4,
  src : FixedArray[Vec3],
  dst : FixedArray[Vec3],
) -> Unit {
  let n = src.length().min(dst.length())
  if n == 0 {
    return
  }
  let mut i = 0
  while i + 4 <= n {
    dst[i] = batch_xf_point(m, src[i])
    dst[i + 1] = batch_xf_point(m, src[i + 1])
    dst[i + 2] = batch_xf_point(m, src[i + 2])
    dst[i + 3] = batch_xf_point(m, src[i + 3])
    i = i + 4
  }
  let rem = n - i
  if rem > 0 {
    let i1 = i + (if rem > 1 { 1 } else { 0 })
    let i2 = i + (if rem > 2 { 2 } else { 0 })
    let p0 = batch_xf_point(m, src[i])
    let p1 = batch_xf_point(m, src[i1])
    let p2 = batch_xf_point(m, src[i2])
    dst[i2] = p2
    dst[i1] = p1
    dst[i] = p0
  }
}

///|
/// Transform a batch of 3D direction vectors by `m`, ignoring translation.
///
/// Processes `min(src.length(), dst.length())` elements in 4-wide unrolled
/// lanes with a branchless tail pass. Each output matches
/// `m.transform_vector(src[i])` exactly.
pub fn transform_vectors3_batch(
  m : Mat4,
  src : FixedArray[Vec3],
  dst : FixedArray[Vec3],
) -> Unit {
  let n = src.length().min(dst.length())
  if n == 0 {
    return
  }
  let mut i = 0
  while i + 4 <= n {
    dst[i] = batch_xf_vec(m, src[i])
    dst[i + 1] = batch_xf_vec(m, src[i + 1])
    dst[i + 2] = batch_xf_vec(m, src[i + 2])
    dst[i + 3] = batch_xf_vec(m, src[i + 3])
    i = i + 4
  }
  let rem = n - i
  if rem > 0 {
    let i1 = i + (if rem > 1 { 1 } else { 0 })
    let i2 = i + (if rem > 2 { 2 } else { 0 })
    let v0 = batch_xf_vec(m, src[i])
    let v1 = batch_xf_vec(m, src[i1])
    let v2 = batch_xf_vec(m, src[i2])
    dst[i2] = v2
    dst[i1] = v1
    dst[i] = v0
  }
}

///|
/// Multiply two batches of `Mat4` element-wise (`dst[i] = lhs[i] * rhs[i]`).
///
/// Processes `min(lhs.length(), rhs.length(), dst.length())` elements in
/// 4-wide unrolled lanes with a branchless tail pass.
pub fn matmul4_batch(
  lhs : FixedArray[Mat4],
  rhs : FixedArray[Mat4],
  dst : FixedArray[Mat4],
) -> Unit {
  let n = lhs.length().min(rhs.length()).min(dst.length())
  if n == 0 {
    return
  }
  let mut i = 0
  while i + 4 <= n {
    dst[i] = lhs[i] * rhs[i]
    dst[i + 1] = lhs[i + 1] * rhs[i + 1]
    dst[i + 2] = lhs[i + 2] * rhs[i + 2]
    dst[i + 3] = lhs[i + 3] * rhs[i + 3]
    i = i + 4
  }
  let rem = n - i
  if rem > 0 {
    let i1 = i + (if rem > 1 { 1 } else { 0 })
    let i2 = i + (if rem > 2 { 2 } else { 0 })
    let m0 = lhs[i] * rhs[i]
    let m1 = lhs[i1] * rhs[i1]
    let m2 = lhs[i2] * rhs[i2]
    dst[i2] = m2
    dst[i1] = m1
    dst[i] = m0
  }
}

///|
/// Transform a batch of `Aabb3` boxes by `m`, computing the tight enclosing
/// axis-aligned box for each. Matches `src[i].transform(m)` with zero
/// per-box allocation.
pub fn aabb3_transform_batch(
  m : Mat4,
  src : FixedArray[Aabb3],
  dst : FixedArray[Aabb3],
) -> Unit {
  let n = src.length().min(dst.length())
  if n == 0 {
    return
  }
  let mut i = 0
  while i + 4 <= n {
    dst[i] = batch_xf_aabb(m, src[i])
    dst[i + 1] = batch_xf_aabb(m, src[i + 1])
    dst[i + 2] = batch_xf_aabb(m, src[i + 2])
    dst[i + 3] = batch_xf_aabb(m, src[i + 3])
    i = i + 4
  }
  let rem = n - i
  if rem > 0 {
    let i1 = i + (if rem > 1 { 1 } else { 0 })
    let i2 = i + (if rem > 2 { 2 } else { 0 })
    let b0 = batch_xf_aabb(m, src[i])
    let b1 = batch_xf_aabb(m, src[i1])
    let b2 = batch_xf_aabb(m, src[i2])
    dst[i2] = b2
    dst[i1] = b1
    dst[i] = b0
  }
}

///|
fn skin_lbs_vertex(
  p : Vec3,
  j : UVec4,
  w : Vec4,
  palette : FixedArray[Mat4],
) -> Vec3 {
  let mut rx : Float = 0.0
  let mut ry : Float = 0.0
  let mut rz : Float = 0.0
  if w.x != 0.0 {
    let t = batch_xf_point(palette[j.x.reinterpret_as_int()], p)
    rx = rx + t.x * w.x
    ry = ry + t.y * w.x
    rz = rz + t.z * w.x
  }
  if w.y != 0.0 {
    let t = batch_xf_point(palette[j.y.reinterpret_as_int()], p)
    rx = rx + t.x * w.y
    ry = ry + t.y * w.y
    rz = rz + t.z * w.y
  }
  if w.z != 0.0 {
    let t = batch_xf_point(palette[j.z.reinterpret_as_int()], p)
    rx = rx + t.x * w.z
    ry = ry + t.y * w.z
    rz = rz + t.z * w.z
  }
  if w.w != 0.0 {
    let t = batch_xf_point(palette[j.w.reinterpret_as_int()], p)
    rx = rx + t.x * w.w
    ry = ry + t.y * w.w
    rz = rz + t.z * w.w
  }
  { x: rx, y: ry, z: rz, }
}

///|
/// Linear Blend Skinning (LBS) over a batch of vertices with up to four bone
/// influences per vertex.
///
/// Each vertex is transformed by the weighted sum of its influencing bone
/// matrices from `palette`, processed in 4-wide unrolled lanes with a
/// branchless tail pass. Zero-weighted influences are skipped.
pub fn skin_lbs_batch(
  positions : FixedArray[Vec3],
  joints : FixedArray[UVec4],
  weights : FixedArray[Vec4],
  palette : FixedArray[Mat4],
  dst : FixedArray[Vec3],
) -> Unit {
  let n = positions
    .length()
    .min(joints.length())
    .min(weights.length())
    .min(dst.length())
  if n == 0 {
    return
  }
  let mut i = 0
  while i + 4 <= n {
    dst[i] = skin_lbs_vertex(positions[i], joints[i], weights[i], palette)
    dst[i + 1] = skin_lbs_vertex(
      positions[i + 1],
      joints[i + 1],
      weights[i + 1],
      palette,
    )
    dst[i + 2] = skin_lbs_vertex(
      positions[i + 2],
      joints[i + 2],
      weights[i + 2],
      palette,
    )
    dst[i + 3] = skin_lbs_vertex(
      positions[i + 3],
      joints[i + 3],
      weights[i + 3],
      palette,
    )
    i = i + 4
  }
  let rem = n - i
  if rem > 0 {
    let i1 = i + (if rem > 1 { 1 } else { 0 })
    let i2 = i + (if rem > 2 { 2 } else { 0 })
    let p0 = skin_lbs_vertex(positions[i], joints[i], weights[i], palette)
    let p1 = skin_lbs_vertex(positions[i1], joints[i1], weights[i1], palette)
    let p2 = skin_lbs_vertex(positions[i2], joints[i2], weights[i2], palette)
    dst[i2] = p2
    dst[i1] = p1
    dst[i] = p0
  }
}

///|
fn skin_dqs_vertex(
  p : Vec3,
  j : UVec4,
  w : Vec4,
  palette : FixedArray[DualQuat],
) -> Vec3 {
  let d0 = palette[j.x.reinterpret_as_int()]
  let d1 = palette[j.y.reinterpret_as_int()]
  let d2 = palette[j.z.reinterpret_as_int()]
  let d3 = palette[j.w.reinterpret_as_int()]
  let ref_r = if w.x != 0.0 {
    d0.real
  } else if w.y != 0.0 {
    d1.real
  } else if w.z != 0.0 {
    d2.real
  } else {
    d3.real
  }
  let s0 = if ref_r.dot(d0.real) < 0.0 { -w.x } else { w.x }
  let s1 = if ref_r.dot(d1.real) < 0.0 { -w.y } else { w.y }
  let s2 = if ref_r.dot(d2.real) < 0.0 { -w.z } else { w.z }
  let s3 = if ref_r.dot(d3.real) < 0.0 { -w.w } else { w.w }
  let rx = d0.real.x * s0 + d1.real.x * s1 + d2.real.x * s2 + d3.real.x * s3
  let ry = d0.real.y * s0 + d1.real.y * s1 + d2.real.y * s2 + d3.real.y * s3
  let rz = d0.real.z * s0 + d1.real.z * s1 + d2.real.z * s2 + d3.real.z * s3
  let rw = d0.real.w * s0 + d1.real.w * s1 + d2.real.w * s2 + d3.real.w * s3
  let dx = d0.dual.x * s0 + d1.dual.x * s1 + d2.dual.x * s2 + d3.dual.x * s3
  let dy = d0.dual.y * s0 + d1.dual.y * s1 + d2.dual.y * s2 + d3.dual.y * s3
  let dz = d0.dual.z * s0 + d1.dual.z * s1 + d2.dual.z * s2 + d3.dual.z * s3
  let dw = d0.dual.w * s0 + d1.dual.w * s1 + d2.dual.w * s2 + d3.dual.w * s3
  DualQuat::new({ x: rx, y: ry, z: rz, w: rw, }, { x: dx, y: dy, z: dz, w: dw, })
  .normalize()
  .transform_point(p)
}

///|
/// Dual Quaternion Skinning (DQS) over a batch of vertices with up to four bone
/// influences per vertex.
///
/// Aligns each influencing dual quaternion into the same hemisphere as the
/// first non-zero-weight influence before blending and normalizing, avoiding
/// volume collapse at large joint twists.
pub fn skin_dqs_batch(
  positions : FixedArray[Vec3],
  joints : FixedArray[UVec4],
  weights : FixedArray[Vec4],
  palette : FixedArray[DualQuat],
  dst : FixedArray[Vec3],
) -> Unit {
  let n = positions
    .length()
    .min(joints.length())
    .min(weights.length())
    .min(dst.length())
  if n == 0 {
    return
  }
  let mut i = 0
  while i + 4 <= n {
    dst[i] = skin_dqs_vertex(positions[i], joints[i], weights[i], palette)
    dst[i + 1] = skin_dqs_vertex(
      positions[i + 1],
      joints[i + 1],
      weights[i + 1],
      palette,
    )
    dst[i + 2] = skin_dqs_vertex(
      positions[i + 2],
      joints[i + 2],
      weights[i + 2],
      palette,
    )
    dst[i + 3] = skin_dqs_vertex(
      positions[i + 3],
      joints[i + 3],
      weights[i + 3],
      palette,
    )
    i = i + 4
  }
  let rem = n - i
  if rem > 0 {
    let i1 = i + (if rem > 1 { 1 } else { 0 })
    let i2 = i + (if rem > 2 { 2 } else { 0 })
    let p0 = skin_dqs_vertex(positions[i], joints[i], weights[i], palette)
    let p1 = skin_dqs_vertex(positions[i1], joints[i1], weights[i1], palette)
    let p2 = skin_dqs_vertex(positions[i2], joints[i2], weights[i2], palette)
    dst[i2] = p2
    dst[i1] = p1
    dst[i] = p0
  }
}
