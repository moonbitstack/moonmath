// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The view matrix of a camera at `eye` looking at `target`, with `up` telling
/// it which way is up.
///
/// Right-handed: the camera looks down its own -z, so the third column of the
/// result is `eye - target`, normalized. `up` need not be perpendicular to the
/// view direction, only not parallel to it; when it is parallel there is no
/// answer and the identity comes back rather than a matrix full of NaNs.
pub fn Mat4::look_at(eye : Vec3, target : Vec3, up : Vec3) -> Mat4 {
  let forward = match (target - eye).try_normalize() {
    Some(forward) => forward
    None => return Mat4::identity()
  }
  let side = match forward.cross(up).try_normalize() {
    Some(side) => side
    None => return Mat4::identity()
  }
  let upward = side.cross(forward)
  {
    c0: { x: side.x, y: upward.x, z: -forward.x, w: 0.0, },
    c1: { x: side.y, y: upward.y, z: -forward.y, w: 0.0, },
    c2: { x: side.z, y: upward.z, z: -forward.z, w: 0.0, },
    c3: { x: -side.dot(eye), y: -upward.dot(eye), z: forward.dot(eye), w: 1.0, },
  }
}

///|
/// A perspective projection with the depth range `0..1`: the near plane maps to
/// zero and the far plane to one, which is what WebGPU clips against.
///
/// `fov_y` is the vertical field of view in radians and `aspect` the width
/// divided by the height. Right-handed: the camera looks down -z, so `near` and
/// `far` are distances in front of it, both positive.
///
/// ```mbt check
/// test {
///   let m = @f64.Mat4::perspective(@f64.half_pi, 1.0, 0.1, 100.0)
///   // The near plane lands on depth 0 and the far plane on depth 1.
///   let near = m.mul_vec4(@f64.Vec4::new(0.0, 0.0, -0.1, 1.0))
///   assert_true(@f64.approx(near.z / near.w, 0.0))
///   let far = m.mul_vec4(@f64.Vec4::new(0.0, 0.0, -100.0, 1.0))
///   assert_true(@f64.approx(far.z / far.w, 1.0))
/// }
/// ```
pub fn Mat4::perspective(
  fov_y : Double,
  aspect : Double,
  near : Double,
  far : Double,
) -> Mat4 {
  let f = focal_length(fov_y)
  {
    c0: { x: f / aspect, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: f, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: far / (near - far), w: -1.0, },
    c3: { x: 0.0, y: 0.0, z: far * near / (near - far), w: 0.0, },
  }
}

///|
/// A perspective projection with the depth range `0..1` and no far plane.
///
/// Precision is better spent near the eye: with no far plane to reach, the depth
/// values crowd into the region where a depth buffer can still tell them apart,
/// instead of being spread over a range whose far end nothing occupies.
pub fn Mat4::perspective_infinite(
  fov_y : Double,
  aspect : Double,
  near : Double,
) -> Mat4 {
  let f = focal_length(fov_y)
  {
    c0: { x: f / aspect, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: f, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: -1.0, w: -1.0, },
    c3: { x: 0.0, y: 0.0, z: -near, w: 0.0, },
  }
}

///|
/// A perspective projection with the depth range `-1..1`, for a pipeline that
/// clips like OpenGL.
///
/// The same as `perspective` in every other respect; only the third row differs.
pub fn Mat4::perspective_gl(
  fov_y : Double,
  aspect : Double,
  near : Double,
  far : Double,
) -> Mat4 {
  let f = focal_length(fov_y)
  {
    c0: { x: f / aspect, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: f, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: (far + near) / (near - far), w: -1.0, },
    c3: { x: 0.0, y: 0.0, z: 2.0 * far * near / (near - far), w: 0.0, },
  }
}

///|
/// A perspective projection with the depth range `-1..1` and no far plane.
pub fn Mat4::perspective_infinite_gl(
  fov_y : Double,
  aspect : Double,
  near : Double,
) -> Mat4 {
  let f = focal_length(fov_y)
  let twice : Double = 2.0
  {
    c0: { x: f / aspect, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: f, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: -1.0, w: -1.0, },
    c3: { x: 0.0, y: 0.0, z: -twice * near, w: 0.0, },
  }
}

///|
/// An orthographic projection with the depth range `0..1`: the box the six
/// planes bound becomes the unit cube in clip space.
///
/// Right-handed, so the camera looks down -z and `near` and `far` are distances
/// in front of it, both positive. A box with `left == right`, `bottom == top` or
/// `near == far` has no volume to map and gives the identity.
pub fn Mat4::orthographic(
  left : Double,
  right : Double,
  bottom : Double,
  top : Double,
  near : Double,
  far : Double,
) -> Mat4 {
  if left == right || bottom == top || near == far {
    return Mat4::identity()
  }
  let twice : Double = 2.0
  let width = right - left
  let height = top - bottom
  let depth = near - far
  {
    c0: { x: twice / width, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: twice / height, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: 1.0 / depth, w: 0.0, },
    c3: {
      x: -(right + left) / width,
      y: -(top + bottom) / height,
      z: near / depth,
      w: 1.0,
    },
  }
}

///|
/// An orthographic projection with the depth range `-1..1`.
pub fn Mat4::orthographic_gl(
  left : Double,
  right : Double,
  bottom : Double,
  top : Double,
  near : Double,
  far : Double,
) -> Mat4 {
  if left == right || bottom == top || near == far {
    return Mat4::identity()
  }
  let twice : Double = 2.0
  let width = right - left
  let height = top - bottom
  let depth = far - near
  {
    c0: { x: twice / width, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: twice / height, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: -twice / depth, w: 0.0, },
    c3: {
      x: -(right + left) / width,
      y: -(top + bottom) / height,
      z: -(far + near) / depth,
      w: 1.0,
    },
  }
}

///|
/// A perspective projection from an explicit frustum with the depth range `0..1`.
///
/// The rectangle on the near plane becomes the full clip volume, so the six
/// numbers are all a camera needs: `left` and `bottom` are negative, `right` and
/// `top` positive for a centred view, and offsetting them is what a lens shift
/// does.
pub fn Mat4::frustum(
  left : Double,
  right : Double,
  bottom : Double,
  top : Double,
  near : Double,
  far : Double,
) -> Mat4 {
  if left == right || bottom == top || near == far || near == 0.0 {
    return Mat4::identity()
  }
  let twice : Double = 2.0
  let width = right - left
  let height = top - bottom
  let depth = near - far
  {
    c0: { x: twice * near / width, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: twice * near / height, z: 0.0, w: 0.0, },
    c2: {
      x: (right + left) / width,
      y: (top + bottom) / height,
      z: far / depth,
      w: -1.0,
    },
    c3: { x: 0.0, y: 0.0, z: far * near / depth, w: 0.0, },
  }
}

///|
/// A perspective projection from an explicit frustum with the depth range
/// `-1..1`.
pub fn Mat4::frustum_gl(
  left : Double,
  right : Double,
  bottom : Double,
  top : Double,
  near : Double,
  far : Double,
) -> Mat4 {
  if left == right || bottom == top || near == far || near == 0.0 {
    return Mat4::identity()
  }
  let twice : Double = 2.0
  let width = right - left
  let height = top - bottom
  let depth = near - far
  {
    c0: { x: twice * near / width, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: twice * near / height, z: 0.0, w: 0.0, },
    c2: {
      x: (right + left) / width,
      y: (top + bottom) / height,
      z: (far + near) / depth,
      w: -1.0,
    },
    c3: { x: 0.0, y: 0.0, z: twice * far * near / depth, w: 0.0, },
  }
}

///|
/// A perspective projection with reverse depth `1..0`: near plane maps to `1`
/// and far plane maps to `0`, maximizing floating-point depth precision at distance.
pub fn Mat4::perspective_reverse_z(
  fov_y : Double,
  aspect : Double,
  near : Double,
  far : Double,
) -> Mat4 {
  let f = focal_length(fov_y)
  {
    c0: { x: f / aspect, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: f, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: near / (far - near), w: -1.0, },
    c3: { x: 0.0, y: 0.0, z: far * near / (far - near), w: 0.0, },
  }
}

///|
/// A perspective projection with reverse depth `1..0` and an infinite far plane.
pub fn Mat4::perspective_infinite_reverse_z(
  fov_y : Double,
  aspect : Double,
  near : Double,
) -> Mat4 {
  let f = focal_length(fov_y)
  {
    c0: { x: f / aspect, y: 0.0, z: 0.0, w: 0.0, },
    c1: { x: 0.0, y: f, z: 0.0, w: 0.0, },
    c2: { x: 0.0, y: 0.0, z: 0.0, w: -1.0, },
    c3: { x: 0.0, y: 0.0, z: near, w: 0.0, },
  }
}

///|
/// The focal length `1 / tan(fov_y / 2)`, the scale a projection puts on `x` and
/// `y` before the aspect ratio touches it.
fn focal_length(fov_y : Double) -> Double {
  let half : Double = 0.5
  let one : Double = 1.0
  one / @math.tan(fov_y * half)
}
