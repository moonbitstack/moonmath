// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A point or a direction in space.
///
/// Right-handed: `x` and `y` as in the plane, `z` towards the viewer in the
/// usual camera setup, so that `cross(x, y) == z`.
///
/// Values are immutable; every operation returns a new one.
///
/// The operators take two vectors of the same type. Scalar scaling is `scale`
/// and `divide`, not `*` and `/`, which belong to the component-wise product.
#derive(Eq)
pub(all) struct Vec3 {
  /// The x component: east.
  x : Double
  /// The y component: north.
  y : Double
  /// The z component: towards the viewer.
  z : Double
}

///|
pub extend Vec3 with Eq::{equal, not_equal}

///|
/// The vector from its three components.
pub fn Vec3::new(x : Double, y : Double, z : Double) -> Vec3 {
  { x, y, z, }
}

///|
/// The same value in all three components.
pub fn Vec3::splat(value : Double) -> Vec3 {
  { x: value, y: value, z: value, }
}

///|
/// The zero vector: the origin, and the one vector with no direction.
pub fn Vec3::zero() -> Vec3 {
  { x: 0.0, y: 0.0, z: 0.0, }
}

///|
/// The vector with one in every component.
pub fn Vec3::one() -> Vec3 {
  { x: 1.0, y: 1.0, z: 1.0, }
}

///|
/// The unit vector along +x.
pub fn Vec3::unit_x() -> Vec3 {
  { x: 1.0, y: 0.0, z: 0.0, }
}

///|
/// The unit vector along +y.
pub fn Vec3::unit_y() -> Vec3 {
  { x: 0.0, y: 1.0, z: 0.0, }
}

///|
/// The unit vector along +z.
pub fn Vec3::unit_z() -> Vec3 {
  { x: 0.0, y: 0.0, z: 1.0, }
}

///|
/// The dot product: `length * other.length * cos(angle)` between them.
pub fn Vec3::dot(self : Vec3, other : Vec3) -> Double {
  self.x * other.x + self.y * other.y + self.z * other.z
}

///|
/// The cross product: the vector perpendicular to both, right-handed.
///
/// Its length is the area of the parallelogram they span, so the two are
/// parallel exactly when it is zero. `cross(x, y)` is `z`.
pub fn Vec3::cross(self : Vec3, other : Vec3) -> Vec3 {
  {
    x: self.y * other.z - self.z * other.y,
    y: self.z * other.x - self.x * other.z,
    z: self.x * other.y - self.y * other.x,
  }
}

///|
/// The length of the vector: its distance from the origin.
pub fn Vec3::length(self : Vec3) -> Double {
  self.length_squared().sqrt()
}

///|
/// The square of the length, without the square root.
pub fn Vec3::length_squared(self : Vec3) -> Double {
  self.dot(self)
}

///|
/// The distance between the two points.
pub fn Vec3::distance(self : Vec3, other : Vec3) -> Double {
  (self - other).length()
}

///|
/// The square of the distance between the two points.
pub fn Vec3::distance_squared(self : Vec3, other : Vec3) -> Double {
  (self - other).length_squared()
}

///|
/// The vector scaled to length one, pointing the way it did.
///
/// The zero vector has no direction, and this returns `Vec3::zero()` rather
/// than a NaN: the named answer is "no direction", not "undefined". Use
/// `try_normalize` where the case needs telling apart.
pub fn Vec3::normalize(self : Vec3) -> Vec3 {
  let length = self.length()
  if length == 0.0 {
    Vec3::zero()
  } else {
    let scale : Double = 1.0 / length
    self.scale(scale)
  }
}

///|
/// The vector scaled to length one, or `None` if it has no direction.
pub fn Vec3::try_normalize(self : Vec3) -> Vec3? {
  let length = self.length()
  if length == 0.0 {
    None
  } else {
    Some(self.scale(1.0 / length))
  }
}

///|
/// The vector scaled to length one, or `fallback` if it has no direction.
pub fn Vec3::normalize_or(self : Vec3, fallback : Vec3) -> Vec3 {
  match self.try_normalize() {
    Some(unit) => unit
    None => fallback
  }
}

///|
/// The vector multiplied by `factor`.
pub fn Vec3::scale(self : Vec3, factor : Double) -> Vec3 {
  { x: self.x * factor, y: self.y * factor, z: self.z * factor, }
}

///|
/// The vector divided by `divisor`, component by component.
///
/// Dividing by zero gives an infinity or a NaN, as the scalar division does.
pub fn Vec3::divide(self : Vec3, divisor : Double) -> Vec3 {
  { x: self.x / divisor, y: self.y / divisor, z: self.z / divisor, }
}

///|
/// The point a fraction of the way from `self` to `other`.
pub fn Vec3::lerp(self : Vec3, other : Vec3, t : Double) -> Vec3 {
  {
    x: self.x + (other.x - self.x) * t,
    y: self.y + (other.y - self.y) * t,
    z: self.z + (other.z - self.z) * t,
  }
}

///|
/// The component-wise smaller of the two.
pub fn Vec3::min(self : Vec3, other : Vec3) -> Vec3 {
  { x: self.x.min(other.x), y: self.y.min(other.y), z: self.z.min(other.z), }
}

///|
/// The component-wise larger of the two.
pub fn Vec3::max(self : Vec3, other : Vec3) -> Vec3 {
  { x: self.x.max(other.x), y: self.y.max(other.y), z: self.z.max(other.z), }
}

///|
/// The vector with every component pinned between `low` and `high`.
pub fn Vec3::clamp(self : Vec3, low : Vec3, high : Vec3) -> Vec3 {
  {
    x: self.x.clamp(min=low.x, max=high.x),
    y: self.y.clamp(min=low.y, max=high.y),
    z: self.z.clamp(min=low.z, max=high.z),
  }
}

///|
/// The same vector with a new x component.
pub fn Vec3::with_x(self : Vec3, x : Double) -> Vec3 {
  { x, y: self.y, z: self.z, }
}

///|
/// The same vector with a new y component.
pub fn Vec3::with_y(self : Vec3, y : Double) -> Vec3 {
  { x: self.x, y, z: self.z, }
}

///|
/// The same vector with a new z component.
pub fn Vec3::with_z(self : Vec3, z : Double) -> Vec3 {
  { x: self.x, y: self.y, z, }
}

///|
/// The smallest of the three components.
pub fn Vec3::min_element(self : Vec3) -> Double {
  self.x.min(self.y).min(self.z)
}

///|
/// The largest of the three components.
pub fn Vec3::max_element(self : Vec3) -> Double {
  self.x.max(self.y).max(self.z)
}

///|
/// The point half way between the two.
pub fn Vec3::midpoint(self : Vec3, other : Vec3) -> Vec3 {
  {
    x: (self.x + other.x) * 0.5,
    y: (self.y + other.y) * 0.5,
    z: (self.z + other.z) * 0.5,
  }
}

///|
/// The vector shortened to at most `high` and lengthened to at least `low`.
///
/// The direction is kept, and a vector with no direction is left as it is: there
/// is no length to bring into range. The two bounds may be given in either
/// order.
pub fn Vec3::clamp_length(self : Vec3, low : Double, high : Double) -> Vec3 {
  let lower = low.min(high)
  let upper = low.max(high)
  let length = self.length()
  if length == 0.0 {
    self
  } else {
    self.scale(length.clamp(min=lower, max=upper) / length)
  }
}

///|
/// The vector moved towards `target` by at most `max_delta`, without passing it.
///
/// A step of a steering or an inverse-kinematics pass: the distance covered is
/// `max_delta` however far away the target is, and the target itself once it is
/// nearer than that.
pub fn Vec3::move_towards(
  self : Vec3,
  target : Vec3,
  max_delta : Double,
) -> Vec3 {
  let delta = target - self
  let length = delta.length()
  if length <= max_delta || length == 0.0 {
    target
  } else {
    self + delta.scale(max_delta / length)
  }
}

///|
/// The vector with every component replaced by its absolute value.
pub fn Vec3::abs(self : Vec3) -> Vec3 {
  { x: self.x.abs(), y: self.y.abs(), z: self.z.abs(), }
}

///|
/// The vector with every component rounded down to a whole number.
pub fn Vec3::floor(self : Vec3) -> Vec3 {
  { x: self.x.floor(), y: self.y.floor(), z: self.z.floor(), }
}

///|
/// The vector with every component rounded up to a whole number.
pub fn Vec3::ceil(self : Vec3) -> Vec3 {
  { x: self.x.ceil(), y: self.y.ceil(), z: self.z.ceil(), }
}

///|
/// The vector with every component rounded to the nearest whole number, a half
/// going up.
pub fn Vec3::round(self : Vec3) -> Vec3 {
  { x: self.x.round(), y: self.y.round(), z: self.z.round(), }
}

///|
/// The vector with every component replaced by its fractional part.
pub fn Vec3::fract(self : Vec3) -> Vec3 {
  {
    x: self.x - self.x.floor(),
    y: self.y - self.y.floor(),
    z: self.z - self.z.floor(),
  }
}

///|
pub impl Add for Vec3 with fn add(self, other) {
  { x: self.x + other.x, y: self.y + other.y, z: self.z + other.z, }
}

///|
pub extend Vec3 with Add::{add}

///|
pub impl Sub for Vec3 with fn sub(self, other) {
  { x: self.x - other.x, y: self.y - other.y, z: self.z - other.z, }
}

///|
pub extend Vec3 with Sub::{sub}

///|
pub impl Mul for Vec3 with fn mul(self, other) {
  { x: self.x * other.x, y: self.y * other.y, z: self.z * other.z, }
}

///|
pub extend Vec3 with Mul::{mul}

///|
pub impl Div for Vec3 with fn div(self, other) {
  { x: self.x / other.x, y: self.y / other.y, z: self.z / other.z, }
}

///|
pub extend Vec3 with Div::{div}

///|
pub impl Neg for Vec3 with fn neg(self) {
  { x: -self.x, y: -self.y, z: -self.z, }
}

///|
pub extend Vec3 with Neg::{neg}

///|
pub impl Show for Vec3 with fn output(self, logger) {
  logger.write_string("Vec3(\{self.x}, \{self.y}, \{self.z})")
}

///|
pub extend Vec3 with Show::{output, to_string}

///|
pub impl Debug for Vec3 with fn to_repr(self) {
  @debug.Repr::ctor("Vec3", [
    (Some("x"), @debug.Repr::double(self.x)),
    (Some("y"), @debug.Repr::double(self.y)),
    (Some("z"), @debug.Repr::double(self.z)),
  ])
}

///|
pub extend Vec3 with Debug::{to_repr}
