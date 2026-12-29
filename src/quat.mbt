// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A rotation, as a unit quaternion.
///
/// `(x, y, z)` is the axis of the rotation scaled by the sine of half its angle,
/// and `w` the cosine of half the angle. Half angles, because a rotation acts on
/// a vector from both sides: `q v q⁻¹`.
///
/// A quaternion is four numbers where a matrix is nine, composes in fewer
/// operations, and interpolates smoothly — which is why animation and physics
/// carry rotations this way and convert to a matrix only when handing one to a
/// shader.
///
/// The rotations are the unit quaternions; the ones here do not enforce that on
/// construction, because building one by summing or lerping intermediate values
/// is legitimate and only the end result has to be normal. Anything that
/// composes an arbitrary number of them — `rotate`, `to_mat3`, `slerp` — says
/// when it assumes unit length.
#derive(Eq)
pub(all) struct Quat {
  /// The x part of the axis, scaled by the sine of half the angle.
  x : Float
  /// The y part of the axis, scaled by the sine of half the angle.
  y : Float
  /// The z part of the axis, scaled by the sine of half the angle.
  z : Float
  /// The cosine of half the angle.
  w : Float
}

///|
pub extend Quat with Eq::{equal, not_equal}

///|
/// The quaternion from its four components, in the order `(x, y, z, w)`.
pub fn Quat::new(x : Float, y : Float, z : Float, w : Float) -> Quat {
  { x, y, z, w, }
}

///|
/// The rotation that changes nothing.
pub fn Quat::identity() -> Quat {
  { x: 0.0, y: 0.0, z: 0.0, w: 1.0, }
}

///|
/// The rotation of `radians` about `axis`, by the right-hand rule.
///
/// `axis` is normalized first; a zero axis has no direction to turn about and
/// gives the identity.
///
/// ```mbt check
/// test {
///   let quarter = @moonmath.Quat::from_axis_angle(
///     @moonmath.Vec3::unit_z(),
///     @moonmath.half_pi,
///   )
///   assert_true(
///     quarter.rotate(@moonmath.Vec3::unit_x()).approx(@moonmath.Vec3::unit_y()),
///   )
/// }
/// ```
pub fn Quat::from_axis_angle(axis : Vec3, radians : Float) -> Quat {
  match axis.try_normalize() {
    None => Quat::identity()
    Some(axis) => {
      let half : Float = 0.5
      let half_angle = radians * half
      let s = @math.sinf(half_angle)
      {
        x: axis.x * s,
        y: axis.y * s,
        z: axis.z * s,
        w: @math.cosf(half_angle),
      }
    }
  }
}

///|
/// The rotation run backwards: the quaternion that undoes this one.
///
/// For a unit quaternion this is the conjugate; for any other it is the
/// conjugate divided by the squared length, so that `q * q.inverse()` is the
/// identity. `None` for the zero quaternion, which represents no rotation and
/// has no inverse.
pub fn Quat::inverse(self : Quat) -> Quat? {
  let length_squared = self.length_squared()
  if length_squared == 0.0 {
    None
  } else {
    let scale : Float = 1.0 / length_squared
    Some({
      x: -self.x * scale,
      y: -self.y * scale,
      z: -self.z * scale,
      w: self.w * scale,
    })
  }
}

///|
/// The conjugate: the quaternion with its axis part negated.
///
/// The inverse rotation for a unit quaternion, and cheaper than `inverse`
/// because it divides by nothing.
pub fn Quat::conjugate(self : Quat) -> Quat {
  { x: -self.x, y: -self.y, z: -self.z, w: self.w, }
}

///|
/// The dot product of the two, as four-component vectors.
///
/// Its sign says whether the two rotations take the short way round: negative
/// means the interpolations in this module would travel the long way, and
/// interpolating with the negated quaternion instead gives the short one.
pub fn Quat::dot(self : Quat, other : Quat) -> Float {
  self.x * other.x + self.y * other.y + self.z * other.z + self.w * other.w
}

///|
/// The length of the quaternion as a four-component vector: one for a rotation.
pub fn Quat::length(self : Quat) -> Float {
  self.length_squared().sqrt()
}

///|
/// The square of the length.
pub fn Quat::length_squared(self : Quat) -> Float {
  self.dot(self)
}

///|
/// The quaternion scaled to length one, or the identity if it is zero.
///
/// A rotation is always a unit quaternion; one built by summing or lerping
/// others has to be brought back before it can rotate anything, and the zero
/// quaternion — which summing can produce — falls back to the identity rather
/// than to a division by zero.
pub fn Quat::normalize(self : Quat) -> Quat {
  let length = self.length()
  if length == 0.0 {
    Quat::identity()
  } else {
    let scale : Float = 1.0 / length
    {
      x: self.x * scale,
      y: self.y * scale,
      z: self.z * scale,
      w: self.w * scale,
    }
  }
}

///|
/// The vector turned by the rotation.
///
/// Assumes unit length. Two cross products rather than `q v q⁻¹`, which is the
/// same result with fewer multiplications.
pub fn Quat::rotate(self : Quat, v : Vec3) -> Vec3 {
  // `v + 2w(q×v) + 2q×(q×v)`, written out: a `Vec3` is a heap value in the
  // native backend, and the four intermediate vectors a chained version would
  // build cost more than the twelve multiplications.
  let twice : Float = 2.0
  let tx = twice * (self.y * v.z - self.z * v.y)
  let ty = twice * (self.z * v.x - self.x * v.z)
  let tz = twice * (self.x * v.y - self.y * v.x)
  {
    x: v.x + self.w * tx + (self.y * tz - self.z * ty),
    y: v.y + self.w * ty + (self.z * tx - self.x * tz),
    z: v.z + self.w * tz + (self.x * ty - self.y * tx),
  }
}

///|
/// The angle and axis of the rotation, as `(axis, radians)` with the axis a unit
/// vector and the angle in `0..pi`.
///
/// A rotation of zero has no axis to name; it comes back as `(x, 0)` — the first
/// axis, with a zero angle, which rotates nothing either way.
pub fn Quat::to_axis_angle(self : Quat) -> (Vec3, Float) {
  let unit = self.normalize()
  let two : Float = 2.0
  let angle = @math.acosf(unit.w.clamp(min=-1.0, max=1.0)) * two
  let axis : Vec3 = { x: unit.x, y: unit.y, z: unit.z, }
  let axis = match axis.try_normalize() {
    Some(axis) => axis
    None => Vec3::unit_x()
  }
  (axis, angle)
}

///|
/// The rotation a fraction of the way from `self` to `other`, at constant
/// angular speed.
///
/// Spherical interpolation: the intermediate rotations turn at a steady rate,
/// which is what an animation between two orientations wants. The two are
/// compared first, and the negated one is used when they point away from each
/// other — `q` and `-q` are the same rotation, and the negation is the one that
/// takes the short way.
pub fn Quat::slerp(self : Quat, other : Quat, t : Float) -> Quat {
  let mut to = other
  let mut cosine = self.dot(other)
  if cosine < 0.0 {
    to = { x: -other.x, y: -other.y, z: -other.z, w: -other.w, }
    cosine = -cosine
  }
  if cosine > 1.0 - default_epsilon {
    // The two are the same rotation: the arc between them has no length, and
    // the straight line between them is the arc.
    self.nlerp(to, t)
  } else {
    let angle = @math.acosf(cosine)
    let sine = @math.sinf(angle)
    let one : Float = 1.0
    let a = @math.sinf((one - t) * angle) / sine
    let b = @math.sinf(t * angle) / sine
    {
      x: self.x * a + to.x * b,
      y: self.y * a + to.y * b,
      z: self.z * a + to.z * b,
      w: self.w * a + to.w * b,
    }
  }
}

///|
/// The rotation a fraction of the way from `self` to `other` along the straight
/// line, normalized back onto the sphere.
///
/// Cheaper than `slerp` and close to it for small angles; the rate is not quite
/// constant, which a long animation would show.
pub fn Quat::nlerp(self : Quat, other : Quat, t : Float) -> Quat {
  let one : Float = 1.0
  let a = one - t
  let mixed : Quat = {
    x: self.x * a + other.x * t,
    y: self.y * a + other.y * t,
    z: self.z * a + other.z * t,
    w: self.w * a + other.w * t,
  }
  mixed.normalize()
}

///|
/// Spherical cubic quadrangle interpolation between `self` and `other` using
/// inner control quaternions `a` and `b` at parameter `t` in `[0, 1]`.
pub fn Quat::squad(
  self : Quat,
  a : Quat,
  b : Quat,
  other : Quat,
  t : Float,
) -> Quat {
  let two : Float = 2.0
  let one : Float = 1.0
  let p = self.slerp(other, t)
  let q = a.slerp(b, t)
  p.slerp(q, two * t * (one - t))
}

///|
/// The four components in order, `[x, y, z, w]`, for handing to a buffer.
pub fn Quat::to_array(self : Quat) -> FixedArray[Float] {
  [self.x, self.y, self.z, self.w]
}

///|
/// Whether the two rotations are the same to within `eps`.
///
/// `q` and `-q` are the same rotation, so the sign between them is not a
/// difference; the comparison uses the absolute dot product.
pub fn Quat::approx(self : Quat, other : Quat, eps? : Float) -> Bool {
  let dot = self.normalize().dot(other.normalize()).abs()
  let one : Float = 1.0
  let limit : Float = match eps {
    Some(eps) => eps
    None => default_epsilon
  }
  one - dot <= limit
}

///|
/// Whether every component is finite.
pub fn Quat::is_finite(self : Quat) -> Bool {
  !(self.x.is_nan() ||
  self.x.is_inf() ||
  self.y.is_nan() ||
  self.y.is_inf() ||
  self.z.is_nan() ||
  self.z.is_inf() ||
  self.w.is_nan() ||
  self.w.is_inf())
}

///|
/// The product: the rotation `other` followed by the rotation `self`.
///
/// The order reads backwards from matrices and forwards from function
/// composition, and the two conventions differ between libraries; here
/// `q1 * q2` applies `q2` first, as `m1 * m2` applies `m2` first.
pub impl Mul for Quat with fn mul(self, other) {
  let ax = self.y * other.z - self.z * other.y
  let ay = self.z * other.x - self.x * other.z
  let az = self.x * other.y - self.y * other.x
  let dot = self.x * other.x + self.y * other.y + self.z * other.z
  {
    x: self.w * other.x + other.w * self.x + ax,
    y: self.w * other.y + other.w * self.y + ay,
    z: self.w * other.z + other.w * self.z + az,
    w: self.w * other.w - dot,
  }
}

///|
pub extend Quat with Mul::{mul}

///|
/// The product with the inverse of the right-hand side; aborts when that side is
/// the zero quaternion.
pub impl Div for Quat with fn div(self, other) {
  match other.inverse() {
    Some(inverse) => self * inverse
    None => abort("Quat division by the zero quaternion")
  }
}

///|
pub extend Quat with Div::{div}

///|
/// The conjugate, which is the inverse for a unit quaternion.
pub impl Neg for Quat with fn neg(self) {
  { x: -self.x, y: -self.y, z: -self.z, w: -self.w, }
}

///|
pub extend Quat with Neg::{neg}

///|
pub impl Show for Quat with fn output(self, logger) {
  logger.write_string("Quat(\{self.x}, \{self.y}, \{self.z}, \{self.w})")
}

///|
pub extend Quat with Show::{output, to_string}

///|
pub impl Debug for Quat with fn to_repr(self) {
  @debug.Repr::ctor("Quat", [
    (Some("x"), @debug.Repr::float(self.x)),
    (Some("y"), @debug.Repr::float(self.y)),
    (Some("z"), @debug.Repr::float(self.z)),
    (Some("w"), @debug.Repr::float(self.w)),
  ])
}

///|
pub extend Quat with Debug::{to_repr}
