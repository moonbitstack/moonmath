// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The shortest rotation that turns `from` towards `to`, for two directions.
///
/// The pair need not be normalized and need not be perpendicular to anything:
/// the rotation takes the direction of `from` to the direction of `to` and leaves
/// the plane they span alone. Opposed directions have no single shortest
/// rotation — every half turn about a perpendicular axis works — and one is
/// picked. A zero vector has no direction to turn and gives the identity.
///
/// ```mbt check
/// test {
///   let turn = @moonmath.Quat::from_rotation_arc(
///     @moonmath.Vec3::unit_x(),
///     @moonmath.Vec3::unit_y(),
///   )
///   assert_true(
///     turn.rotate(@moonmath.Vec3::unit_x()).approx(@moonmath.Vec3::unit_y()),
///   )
/// }
/// ```
pub fn Quat::from_rotation_arc(from : Vec3, to : Vec3) -> Quat {
  let from = from.normalize()
  let to = to.normalize()
  let dot = from.dot(to)
  let one : Float = 1.0
  if dot >= one - default_epsilon {
    Quat::identity()
  } else if dot <= -(one - default_epsilon) {
    // Opposed: any axis perpendicular to `from` turns one into the other.
    let axis = from.cross(Vec3::unit_x())
    let axis = if axis.length_squared() < default_epsilon {
      from.cross(Vec3::unit_y())
    } else {
      axis
    }
    Quat::from_axis_angle(axis, pi)
  } else {
    let axis = from.cross(to)
    Quat::new(axis.x, axis.y, axis.z, one + dot).normalize()
  }
}

///|
/// The rotation the matrix holds, for a matrix that is a rotation.
///
/// A matrix with a scale in it gives the rotation underneath only when the scale
/// is uniform; one that is not a rotation at all gives the nearest unit
/// quaternion to its columns, which is still a usable answer for a matrix that
/// drifted.
pub fn Quat::from_mat3(m : Mat3) -> Quat {
  let one : Float = 1.0
  let two : Float = 2.0
  let quarter : Float = 0.25
  let trace = m.c0.x + m.c1.y + m.c2.z
  let q : Quat = if trace > 0.0 {
    let four = (trace + one).sqrt() * two
    {
      x: (m.c1.z - m.c2.y) / four,
      y: (m.c2.x - m.c0.z) / four,
      z: (m.c0.y - m.c1.x) / four,
      w: quarter * four,
    }
  } else if m.c0.x > m.c1.y && m.c0.x > m.c2.z {
    let four = (one + m.c0.x - m.c1.y - m.c2.z).sqrt() * two
    {
      x: quarter * four,
      y: (m.c1.x + m.c0.y) / four,
      z: (m.c2.x + m.c0.z) / four,
      w: (m.c1.z - m.c2.y) / four,
    }
  } else if m.c1.y > m.c2.z {
    let four = (one + m.c1.y - m.c0.x - m.c2.z).sqrt() * two
    {
      x: (m.c1.x + m.c0.y) / four,
      y: quarter * four,
      z: (m.c2.y + m.c1.z) / four,
      w: (m.c2.x - m.c0.z) / four,
    }
  } else {
    let four = (one + m.c2.z - m.c0.x - m.c1.y).sqrt() * two
    {
      x: (m.c2.x + m.c0.z) / four,
      y: (m.c2.y + m.c1.z) / four,
      z: quarter * four,
      w: (m.c0.y - m.c1.x) / four,
    }
  }
  q.normalize()
}

///|
/// The rotation the 4×4 matrix holds, read from its upper-left block.
pub fn Quat::from_mat4(m : Mat4) -> Quat {
  Quat::from_mat3(Mat3::from_mat4(m))
}

///|
/// The rotation as a 3×3 matrix.
///
/// Assumes unit length; a quaternion that drifted scales the matrix by the
/// square of its norm.
pub fn Quat::to_mat3(self : Quat) -> Mat3 {
  let x2 = self.x + self.x
  let y2 = self.y + self.y
  let z2 = self.z + self.z
  let xx = self.x * x2
  let xy = self.x * y2
  let xz = self.x * z2
  let yy = self.y * y2
  let yz = self.y * z2
  let zz = self.z * z2
  let wx = self.w * x2
  let wy = self.w * y2
  let wz = self.w * z2
  {
    c0: { x: 1.0 - (yy + zz), y: xy + wz, z: xz - wy, },
    c1: { x: xy - wz, y: 1.0 - (xx + zz), z: yz + wx, },
    c2: { x: xz + wy, y: yz - wx, z: 1.0 - (xx + yy), },
  }
}

///|
/// The rotation as a 4×4 matrix whose translation is zero.
pub fn Quat::to_mat4(self : Quat) -> Mat4 {
  Mat4::from_mat3(self.to_mat3())
}
