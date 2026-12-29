// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The vector turned about +x by `radians`, by the right-hand rule.
///
/// The turn looks from +x towards the origin: `unit_y` goes to `unit_z` for a
/// quarter turn, as a rotation about `x` does everywhere else in the library.
///
/// ```mbt check
/// test {
///   let quarter : @{{PKG}}.Vec3 = @{{PKG}}.Vec3::unit_y().rotate_x(
///     @{{PKG}}.half_pi,
///   )
///   assert_true(quarter.approx(@{{PKG}}.Vec3::unit_z()))
/// }
/// ```
pub fn Vec3::rotate_x(self : Vec3, radians : {{S}}) -> Vec3 {
  let cosine = @math.{{COS}}(radians)
  let sine = @math.{{SIN}}(radians)
  {
    x: self.x,
    y: self.y * cosine - self.z * sine,
    z: self.y * sine + self.z * cosine,
  }
}

///|
/// The vector turned about +y by `radians`, by the right-hand rule.
pub fn Vec3::rotate_y(self : Vec3, radians : {{S}}) -> Vec3 {
  let cosine = @math.{{COS}}(radians)
  let sine = @math.{{SIN}}(radians)
  {
    x: self.x * cosine + self.z * sine,
    y: self.y,
    z: -self.x * sine + self.z * cosine,
  }
}

///|
/// The vector turned about +z by `radians`, by the right-hand rule.
pub fn Vec3::rotate_z(self : Vec3, radians : {{S}}) -> Vec3 {
  let cosine = @math.{{COS}}(radians)
  let sine = @math.{{SIN}}(radians)
  {
    x: self.x * cosine - self.y * sine,
    y: self.x * sine + self.y * cosine,
    z: self.z,
  }
}

///|
/// The vector turned about `axis` by `radians`, by the right-hand rule.
///
/// `axis` is normalized first, and a zero axis turns nothing.
pub fn Vec3::rotate_axis(
  self : Vec3,
  axis : Vec3,
  radians : {{S}},
) -> Vec3 {
  Quat::from_axis_angle(axis, radians).rotate(self)
}

///|
/// A unit vector perpendicular to this one.
///
/// The choice is fixed rather than arbitrary: the axis this vector leans on
/// least is crossed with it, which is never near a zero-length product, and the
/// same input always gives the same answer. A vector with no direction answers
/// `unit_x`, there being no perpendicular to prefer.
pub fn Vec3::any_orthonormal_vector(self : Vec3) -> Vec3 {
  let unit = self.normalize()
  let absolute = unit.abs()
  let axis = if absolute.x <= absolute.y && absolute.x <= absolute.z {
    Vec3::unit_x()
  } else if absolute.y <= absolute.z {
    Vec3::unit_y()
  } else {
    Vec3::unit_z()
  }
  match unit.cross(axis).try_normalize() {
    Some(perpendicular) => perpendicular
    None => Vec3::unit_x()
  }
}

///|
/// Two unit vectors that, with this one, form a right-handed frame.
///
/// The first is `any_orthonormal_vector`; the second is this vector crossed with
/// it, so `u.cross(v) == self.normalize()`. What a tangent frame for a normal
/// map or a tube around a curve is built from. A vector with no direction
/// answers the `x` and `y` axes.
pub fn Vec3::any_orthonormal_pair(self : Vec3) -> (Vec3, Vec3) {
  let unit = self.normalize()
  if unit == Vec3::zero() {
    (Vec3::unit_x(), Vec3::unit_y())
  } else {
    let u = self.any_orthonormal_vector()
    (u, unit.cross(u))
  }
}

///|
/// The direction a fraction `t` of the way from this one to `other`, along the
/// great circle.
///
/// Both are read as directions and normalized first, so the result is a unit
/// vector and the length of the inputs does not matter. Directions that are the
/// same give the same answer for every `t`; opposite ones have no single arc
/// between them, and the start is returned. A vector with no direction falls
/// back to the straight line, there being no arc to take.
///
/// ```mbt check
/// test {
///   let x : @{{PKG}}.Vec3 = @{{PKG}}.Vec3::unit_x()
///   let y = @{{PKG}}.Vec3::unit_y()
///   let half_way = x.slerp(y, 0.5)
///   let diagonal = @{{PKG}}.Vec3::new(1.0, 1.0, 0.0).normalize()
///   assert_true(half_way.approx(diagonal))
/// }
/// ```
pub fn Vec3::slerp(self : Vec3, other : Vec3, t : {{S}}) -> Vec3 {
  match (self.try_normalize(), other.try_normalize()) {
    (Some(a), Some(b)) => {
      let cosine = a.dot(b).clamp(min=-1.0, max=1.0)
      if cosine > 1.0 - default_epsilon {
        b
      } else if cosine < -1.0 + default_epsilon {
        a
      } else {
        let angle = @math.{{ACOS}}(cosine)
        let sine = @math.{{SIN}}(angle)
        let one : {{S}} = 1.0
        let from = @math.{{SIN}}((one - t) * angle) / sine
        let to = @math.{{SIN}}(t * angle) / sine
        (a.scale(from) + b.scale(to)).normalize()
      }
    }
    _ => self.lerp(other, t)
  }
}

///|
/// The first two components: the vector projected onto the `xy` plane.
pub fn Vec3::xy(self : Vec3) -> Vec2 {
  { x: self.x, y: self.y }
}

///|
/// The first and third components: the projection onto the `xz` plane.
pub fn Vec3::xz(self : Vec3) -> Vec2 {
  { x: self.x, y: self.z }
}

///|
/// The last two components: the projection onto the `yz` plane.
pub fn Vec3::yz(self : Vec3) -> Vec2 {
  { x: self.y, y: self.z }
}

///|
/// The components backwards: `(z, y, x)`, which turns a lookup into its mirror.
pub fn Vec3::zyx(self : Vec3) -> Vec3 {
  { x: self.z, y: self.y, z: self.x }
}

///|
/// The components in the order `(x, z, y)`, swapping the last two.
pub fn Vec3::xzy(self : Vec3) -> Vec3 {
  { x: self.x, y: self.z, z: self.y }
}

///|
/// The components in the order `(y, x, z)`, swapping the first two.
pub fn Vec3::yxz(self : Vec3) -> Vec3 {
  { x: self.y, y: self.x, z: self.z }
}

///|
/// The components in the order `(y, z, x)`, a third of a turn of the axes.
pub fn Vec3::yzx(self : Vec3) -> Vec3 {
  { x: self.y, y: self.z, z: self.x }
}

///|
/// The components in the order `(z, x, y)`, the other third of a turn.
pub fn Vec3::zxy(self : Vec3) -> Vec3 {
  { x: self.z, y: self.x, z: self.y }
}

///|
/// The same vector with `w` appended, for a point being lifted into 4D.
pub fn Vec3::to_vec4(self : Vec3, w : {{S}}) -> Vec4 {
  { x: self.x, y: self.y, z: self.z, w }
}

///|
/// The components in order, `[x, y, z]`, for handing to a buffer.
pub fn Vec3::to_array(self : Vec3) -> FixedArray[{{S}}] {
  [self.x, self.y, self.z]
}

///|
/// Whether every component is finite.
pub fn Vec3::is_finite(self : Vec3) -> Bool {
  !(self.x.is_nan() ||
    self.x.is_inf() ||
    self.y.is_nan() ||
    self.y.is_inf() ||
    self.z.is_nan() ||
    self.z.is_inf())
}

///|
/// Whether the two vectors agree to within `eps` component by component.
pub fn Vec3::approx(self : Vec3, other : Vec3, eps? : {{S}}) -> Bool {
  approx(self.x, other.x, eps?) &&
  approx(self.y, other.y, eps?) &&
  approx(self.z, other.z, eps?)
}


///|
/// The angle between the two directions, in radians, in `0..pi`.
///
/// Unsigned: in space there is no counter-clockwise, so the answer is just how
/// far apart they point. Computed from the normalized dot product, clamped so
/// that rounding cannot push it out of the arc cosine's domain. Zero when
/// either vector has no direction.
///
/// ```mbt check
/// test {
///   let x : @{{PKG}}.Vec3 = @{{PKG}}.Vec3::unit_x()
///   let y = @{{PKG}}.Vec3::unit_y()
///   assert_true(@{{PKG}}.approx(x.angle_between(y), @{{PKG}}.half_pi))
///   assert_true(@{{PKG}}.approx(x.angle_between(-x), @{{PKG}}.pi))
/// }
/// ```
pub fn Vec3::angle_between(self : Vec3, other : Vec3) -> {{S}} {
  let cosine = self.normalize().dot(other.normalize())
  let unit : {{S}} = 1.0
  @math.{{ACOS}}(cosine.clamp(min=-unit, max=unit))
}

///|
/// The component of `self` along `onto`.
///
/// `onto` need not be a unit vector. A zero `onto` gives zero.
pub fn Vec3::project(self : Vec3, onto : Vec3) -> Vec3 {
  let length_squared = onto.length_squared()
  if length_squared == 0.0 {
    Vec3::zero()
  } else {
    onto.scale(self.dot(onto) / length_squared)
  }
}

///|
/// The component of `self` perpendicular to `onto`.
pub fn Vec3::reject(self : Vec3, onto : Vec3) -> Vec3 {
  self - self.project(onto)
}

///|
/// The direction `self` takes after bouncing off a surface with normal `normal`.
///
/// `self` is the incoming direction and `normal` points out of the surface
/// against it. Both are taken to be unit length, as they are in a shader; the
/// result has the same length as `self`.
pub fn Vec3::reflect(self : Vec3, normal : Vec3) -> Vec3 {
  let twice : {{S}} = 2.0 * self.dot(normal)
  self - normal.scale(twice)
}

///|
/// The direction `self` takes after entering a medium with normal `normal` and
/// index ratio `eta`, or `None` past the critical angle.
///
/// `self` and `normal` are taken to be unit length, `normal` pointing against
/// the incoming direction, and `eta` the ratio of the indices of refraction on
/// the two sides. Past the critical angle the ray is reflected whole and there
/// is no refracted direction: `None` says so, and reflecting is the caller's
/// business.
///
/// ```mbt check
/// test {
///   let down : @{{PKG}}.Vec3 = @{{PKG}}.Vec3::new(0.0, -1.0, 0.0)
///   let up = @{{PKG}}.Vec3::new(0.0, 1.0, 0.0)
///   // Straight down onto a surface and straight on through.
///   let through = down.refract(up, 0.5).unwrap()
///   assert_true(through.approx(down))
/// }
/// ```
pub fn Vec3::refract(self : Vec3, normal : Vec3, eta : {{S}}) -> Vec3? {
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

