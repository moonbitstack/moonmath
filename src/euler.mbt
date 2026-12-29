// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The order the three Euler angles are applied in.
///
/// The name says which axis each angle turns about, read left to right: `Xyz`
/// turns about `x`, then about the new `y`, then about the new `z`. That is the
/// intrinsic reading, the one an aircraft's roll, pitch and yaw use, and it is
/// the same as applying the three turns about the fixed axes in the opposite
/// order.
///
/// Six orders turn about three different axes and six about two — the last group
/// repeats the first axis and is what a turntable and a gyroscope do. Between
/// them they cover every way to name a rotation by three angles; the choice is
/// a convention of the file format or the editor that produced the angles, not
/// of the arithmetic.
#derive(Eq, Debug)
pub(all) enum EulerOrder {
  /// Turns about x, then y, then z: the family that locks at a quarter turn of y.
  Xyz
  /// Turns about x, then z, then y.
  Xzy
  /// Turns about y, then x, then z.
  Yxz
  /// Turns about y, then z, then x.
  Yzx
  /// Turns about z, then x, then y.
  Zxy
  /// Turns about z, then y, then x: yaw, pitch and roll, in that order.
  Zyx
  /// Turns about x, then y, then x again: the first and third share an axis.
  Xyx
  /// Turns about x, then z, then x again.
  Xzx
  /// Turns about y, then x, then y again.
  Yxy
  /// Turns about y, then z, then y again.
  Yzy
  /// Turns about z, then x, then z again.
  Zxz
  /// Turns about z, then y, then z again.
  Zyz
}

///|
pub extend EulerOrder with Eq::{equal, not_equal}

///|
pub extend EulerOrder with Debug::{to_repr}

///|
/// The three axis indices of the order: the first two are distinct, and the
/// third repeats the first for the orders that turn about two axes only.
fn EulerOrder::axes(self : EulerOrder) -> (Int32, Int32, Int32) {
  match self {
    Xyz => (0, 1, 2)
    Xzy => (0, 2, 1)
    Yxz => (1, 0, 2)
    Yzx => (1, 2, 0)
    Zxy => (2, 0, 1)
    Zyx => (2, 1, 0)
    Xyx => (0, 1, 0)
    Xzx => (0, 2, 0)
    Yxy => (1, 0, 1)
    Yzy => (1, 2, 1)
    Zxz => (2, 0, 2)
    Zyz => (2, 1, 2)
  }
}

///|
/// Whether the first and third turn share an axis.
fn EulerOrder::is_proper(self : EulerOrder) -> Bool {
  let (i, _, k) = self.axes()
  i == k
}

///|
/// `+1` when the three axes run cyclically (`x` to `y` to `z`), `-1` when they
/// run the other way.
///
/// A turn about the middle axis looks like the opposite turn when the axes are
/// relabelled through a mirror, so the sign is part of reading angles back out
/// of a matrix.
fn cycle_parity(first : Int32, second : Int32, third : Int32) -> Float {
  if (first + 1) % 3 == second && (second + 1) % 3 == third {
    1.0
  } else {
    -1.0
  }
}

///|
/// The three turns of a rotation, in the order the order names them.
///
/// `first` is the turn about the first axis of the order, `second` about the
/// second and `third` about the third — which for six of the twelve orders is
/// the first axis again. A record rather than a vector because a vector's
/// components are named after axes, and for those six orders the third turn is
/// not about the third axis; naming the slots after their place in the order
/// says exactly what they are.
#derive(Eq)
pub(all) struct Turns {
  /// The turn about the first axis the order names.
  first : Float
  /// The turn about the second axis the order names.
  second : Float
  /// The turn about the third axis the order names.
  third : Float
}

///|
pub extend Turns with Eq::{equal, not_equal}

///|
/// The three turns, in the order the order names them.
pub fn Turns::new(first : Float, second : Float, third : Float) -> Turns {
  { first, second, third, }
}

///|
/// Whether the two triples agree to within `eps`.
pub fn Turns::approx(self : Turns, other : Turns, eps? : Float) -> Bool {
  approx(self.first, other.first, eps?) &&
  approx(self.second, other.second, eps?) &&
  approx(self.third, other.third, eps?)
}

///|
pub impl Show for Turns with fn output(self, logger) {
  logger.write_string("Turns(\{self.first}, \{self.second}, \{self.third})")
}

///|
pub extend Turns with Show::{output, to_string}

///|
pub impl Debug for Turns with fn to_repr(self) {
  @debug.Repr::ctor("Turns", [
    (Some("first"), @debug.Repr::float(self.first)),
    (Some("second"), @debug.Repr::float(self.second)),
    (Some("third"), @debug.Repr::float(self.third)),
  ])
}

///|
pub extend Turns with Debug::{to_repr}

///|
/// The turn each axis carries, for an order that names three different axes.
///
/// For such an order there is one turn per axis, so a vector read by axis says
/// everything; for an order that names an axis twice there are two turns about
/// it and no way to say both with one component per axis, which is what `None`
/// means here.
fn turns_by_axis(order : EulerOrder, angles : Vec3) -> Turns? {
  let (i, j, k) = order.axes()
  if i == k {
    None
  } else {
    let components = angles.to_array()
    Some(Turns::new(components[i], components[j], components[k]))
  }
}

///|
/// The rotation the three angles describe, taken in `order`, in radians.
///
/// The components of `angles` are the turns about `x`, `y` and `z`, wherever in
/// the order those axes turn up: for `Zyx`, which turns about `z` first, the
/// third component is the first turn. That is the reading a caller expects from
/// a vector named after axes, and it is exact for the six orders that name three
/// different axes.
///
/// The other six turn about one axis twice — `Xyx` is the family — and two turns
/// about one axis cannot both be given by its single component. Passing one of
/// those orders to this function aborts; `from_euler_turns` takes the three
/// turns in order and covers all twelve.
///
/// ```mbt check
/// test {
///   // Zyx turns about z first, so the third component is the first turn.
///   let turn = @moonmath.Quat::from_euler(
///     @moonmath.EulerOrder::Zyx,
///     @moonmath.Vec3::new(0.0, 0.0, @moonmath.half_pi),
///   )
///   assert_true(
///     turn.rotate(@moonmath.Vec3::unit_y()).approx(-@moonmath.Vec3::unit_x()),
///   )
/// }
/// ```
pub fn Quat::from_euler(order : EulerOrder, angles : Vec3) -> Quat {
  match turns_by_axis(order, angles) {
    Some(turns) => Quat::from_euler_turns(order, turns)
    None =>
      abort(
        "Quat::from_euler reads the angles by axis, and this order turns about one axis twice: use Quat::from_euler_turns",
      )
  }
}

///|
/// The rotation the three turns describe, in the order the order names them.
///
/// The general form: it takes the first turn, the second and the third however
/// many axes they use, so it covers all twelve orders. For the six that name
/// three different axes it is the same rotation `from_euler` builds from a
/// vector, with the turns already in order.
pub fn Quat::from_euler_turns(order : EulerOrder, turns : Turns) -> Quat {
  let (i, j, k) = order.axes()
  let first = Quat::from_axis_angle(axis_of(i), turns.first)
  let second = Quat::from_axis_angle(axis_of(j), turns.second)
  let third = Quat::from_axis_angle(axis_of(k), turns.third)
  first * second * third
}

///|
/// The turn about each axis that produces this rotation in `order`, in radians.
///
/// The inverse of `from_euler`, and read the same way: the component of an axis
/// is the turn about it, wherever in the order it comes. Aborts for the six
/// orders that turn about one axis twice, whose two turns cannot both be written
/// into one component; `to_euler_turns` returns them in order instead.
///
/// ```mbt check
/// test {
///   let turn = @moonmath.Quat::from_axis_angle(
///     @moonmath.Vec3::unit_x(),
///     @moonmath.quarter_pi,
///   )
///   let angles = turn.to_euler(@moonmath.EulerOrder::Yxz)
///   assert_true(@moonmath.approx(angles.x, @moonmath.quarter_pi))
/// }
/// ```
pub fn Quat::to_euler(self : Quat, order : EulerOrder) -> Vec3 {
  let (i, j, k) = order.axes()
  if i == k {
    abort(
      "Quat::to_euler writes the angles by axis, and this order turns about one axis twice: use Quat::to_euler_turns",
    )
  }
  let turns = self.to_euler_turns(order)
  let zero : Float = 0.0
  let angles = FixedArray::make(3, zero)
  angles[i] = turns.first
  angles[j] = turns.second
  angles[k] = turns.third
  { x: angles[0], y: angles[1], z: angles[2], }
}

///|
/// The three turns that produce this rotation in `order`, in radians, in the
/// order the order names them.
///
/// The inverse of `from_euler_turns`, for every one of the twelve orders.
/// Feeding the result back gives the rotation again, except at the two angles
/// where the first and third turns collapse into one — the gimbal lock every
/// three-angle convention has. There the first turn comes back as zero and the
/// whole of it is carried by the third.
pub fn Quat::to_euler_turns(self : Quat, order : EulerOrder) -> Turns {
  let m = self.to_mat3()
  let (i, j, k) = order.axes()
  let one : Float = 1.0
  let zero : Float = 0.0
  let angles = FixedArray::make(3, zero)
  if order.is_proper() {
    // `other` is the axis the order does not name, and the one the middle turn
    // does not use.
    let other = 3 - i - j
    let parity = cycle_parity(i, j, other)
    let cosine = m.get(i, i).clamp(min=-one, max=one)
    let beta = @math.acosf(cosine)
    if cosine.abs() > one - default_epsilon {
      // The middle turn is at zero or at half a turn: the first and the third
      // turn about the same axis, and only their sum — or their difference —
      // is readable. Their sum when the middle turn is nothing, their
      // difference when it is a half turn.
      let direction : Float = if cosine > zero { -parity } else { parity }
      angles[0] = @math.atan2f(direction * m.get(j, other), m.get(j, j))
      angles[1] = beta
      angles[2] = zero
    } else {
      angles[0] = @math.atan2f(m.get(j, i), -parity * m.get(other, i))
      angles[1] = beta
      angles[2] = @math.atan2f(m.get(i, j), parity * m.get(i, other))
    }
  } else {
    let parity = cycle_parity(i, j, k)
    let sine = (parity * m.get(i, k)).clamp(min=-one, max=one)
    let beta = @math.asinf(sine)
    if m.get(i, k).abs() > one - default_epsilon {
      // The second turn is at a quarter turn: the first and the third rotate in
      // the same plane, and the sign of the sine says which way round.
      let direction : Float = if sine < zero { -one } else { one }
      angles[0] = @math.atan2f(direction * m.get(j, i), m.get(j, j))
      angles[1] = beta
      angles[2] = zero
    } else {
      angles[0] = @math.atan2f(-parity * m.get(j, k), m.get(k, k))
      angles[1] = beta
      angles[2] = @math.atan2f(-parity * m.get(i, j), m.get(i, i))
    }
  }
  Turns::new(angles[0], angles[1], angles[2])
}

///|
/// The axis unit vector of an axis index.
fn axis_of(index : Int32) -> Vec3 {
  if index == 0 {
    Vec3::unit_x()
  } else if index == 1 {
    Vec3::unit_y()
  } else {
    Vec3::unit_z()
  }
}
