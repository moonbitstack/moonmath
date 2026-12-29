// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0


///|
/// The components the other way round: `(y, x)`.
pub fn Vec2::yx(self : Vec2) -> Vec2 {
  { x: self.y, y: self.x }
}

///|
/// The same vector with `z` appended, for a point being lifted into 3D.
pub fn Vec2::to_vec3(self : Vec2, z : {{S}}) -> Vec3 {
  { x: self.x, y: self.y, z }
}

///|
/// The same vector with `z` and `w` appended.
pub fn Vec2::to_vec4(self : Vec2, z : {{S}}, w : {{S}}) -> Vec4 {
  { x: self.x, y: self.y, z, w }
}

///|
/// The components in order, `[x, y]`, for handing to a buffer.
pub fn Vec2::to_array(self : Vec2) -> FixedArray[{{S}}] {
  [self.x, self.y]
}

///|
/// Whether both components are finite — neither an infinity nor a NaN.
pub fn Vec2::is_finite(self : Vec2) -> Bool {
  !(self.x.is_nan() || self.x.is_inf() || self.y.is_nan() || self.y.is_inf())
}

///|
/// Whether the two vectors agree to within `eps` component by component.
///
/// Without an epsilon this uses `default_epsilon`.
pub fn Vec2::approx(self : Vec2, other : Vec2, eps? : {{S}}) -> Bool {
  approx(self.x, other.x, eps?) && approx(self.y, other.y, eps?)
}


///|
/// The first two components.
pub fn Vec4::xy(self : Vec4) -> Vec2 {
  { x: self.x, y: self.y }
}

///|
/// The first three components: the position a homogeneous point names, before
/// the division by `w`.
pub fn Vec4::xyz(self : Vec4) -> Vec3 {
  { x: self.x, y: self.y, z: self.z }
}

///|
/// All four components backwards: `(w, z, y, x)`.
pub fn Vec4::wzyx(self : Vec4) -> Vec4 {
  { x: self.w, y: self.z, z: self.y, w: self.x }
}

///|
/// The components in order, `[x, y, z, w]`, for handing to a buffer.
pub fn Vec4::to_array(self : Vec4) -> FixedArray[{{S}}] {
  [self.x, self.y, self.z, self.w]
}

///|
/// Whether every component is finite.
pub fn Vec4::is_finite(self : Vec4) -> Bool {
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
/// Whether the two vectors agree to within `eps` component by component.
pub fn Vec4::approx(self : Vec4, other : Vec4, eps? : {{S}}) -> Bool {
  approx(self.x, other.x, eps?) &&
  approx(self.y, other.y, eps?) &&
  approx(self.z, other.z, eps?) &&
  approx(self.w, other.w, eps?)
}


///|
/// The angle from `self` to `other`, in radians, positive counter-clockwise.
///
/// Signed, because in the plane there are only two ways to turn and the sign
/// says which. The result is in `-pi..pi`, and is zero when either vector has no
/// direction.
///
/// ```mbt check
/// test {
///   let x : @{{PKG}}.Vec2 = @{{PKG}}.Vec2::unit_x()
///   let y = @{{PKG}}.Vec2::unit_y()
///   assert_true(@{{PKG}}.approx(x.angle_between(y), @{{PKG}}.half_pi))
/// }
/// ```
pub fn Vec2::angle_between(self : Vec2, other : Vec2) -> {{S}} {
  @math.{{ATAN2}}(self.cross(other), self.dot(other))
}

///|
/// The component of `self` along `onto`: the shadow it casts on that direction.
///
/// `onto` need not be a unit vector; the result lies along it either way. A
/// zero `onto` has no direction to project onto and gives zero.
pub fn Vec2::project(self : Vec2, onto : Vec2) -> Vec2 {
  let length_squared = onto.length_squared()
  if length_squared == 0.0 {
    Vec2::zero()
  } else {
    onto.scale(self.dot(onto) / length_squared)
  }
}

///|
/// The component of `self` perpendicular to `onto`: what is left after the
/// projection is taken away.
pub fn Vec2::reject(self : Vec2, onto : Vec2) -> Vec2 {
  self - self.project(onto)
}

///|
/// The direction `self` takes after bouncing off a surface with normal `normal`.
///
/// `self` is the incoming direction, and `normal` points out of the surface
/// against it — the result leaves at the mirror angle with the same length. A
/// zero normal returns `self` unchanged.
pub fn Vec2::reflect(self : Vec2, normal : Vec2) -> Vec2 {
  let twice : {{S}} = 2.0 * self.dot(normal)
  self - normal.scale(twice)
}

///|
/// The direction `self` takes after entering a medium with normal `normal` and
/// index ratio `eta`, or `None` when it does not enter at all.
///
/// `self` and `normal` are taken to be unit length, `normal` pointing against
/// the incoming direction, and `eta` the ratio of the indices of refraction on
/// the two sides. Past the critical angle the ray is reflected instead of
/// refracted, and there is no refracted direction to return — that is the
/// `None`, and it is the caller's job to reflect.
pub fn Vec2::refract(self : Vec2, normal : Vec2, eta : {{S}}) -> Vec2? {
  let cos_in = -self.dot(normal)
  let sin_out_squared = eta * eta * (1.0 - cos_in * cos_in)
  if sin_out_squared > 1.0 {
    None
  } else {
    let rest : {{S}} = 1.0 - sin_out_squared
    let cos_out = rest.sqrt()
    Some(self.scale(eta) + normal.scale(eta * cos_in - cos_out))
  }
}

///|
/// The vector turned a quarter turn counter-clockwise: `(-y, x)`.
pub fn Vec2::perp(self : Vec2) -> Vec2 {
  { x: -self.y, y: self.x }
}

///|
/// The 2D cross product: the signed area of the parallelogram the two span.
///
/// Positive when `other` lies counter-clockwise of `self`, which is the sign a
/// winding test reads.
pub fn Vec2::cross(self : Vec2, other : Vec2) -> {{S}} {
  self.x * other.y - self.y * other.x
}


///|
/// The vector shortened to at most `high` and lengthened to at least `low`.
///
/// The direction is kept, and a vector with no direction is left as it is: there
/// is no length to bring into range. The two bounds may be given in either
/// order.
pub fn Vec4::clamp_length(self : Vec4, low : {{S}}, high : {{S}}) -> Vec4 {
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
/// A step of a solver on four unknowns: the distance covered is `max_delta`
/// however far away the target is, and the target itself once it is nearer than
/// that.
pub fn Vec4::move_towards(self : Vec4, target : Vec4, max_delta : {{S}}) -> Vec4 {
  let delta = target - self
  let length = delta.length()
  if length <= max_delta || length == 0.0 {
    target
  } else {
    self + delta.scale(max_delta / length)
  }
}
