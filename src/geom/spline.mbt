// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Uniform Catmull-Rom 2D spline segment interpolating `p1` to `p2`.
#derive(Eq, @debug.Debug)
pub struct CatmullRom2 {
  /// Preceding guide point.
  p0 : @f64.Vec2
  /// Segment start point.
  p1 : @f64.Vec2
  /// Segment end point.
  p2 : @f64.Vec2
  /// Following guide point.
  p3 : @f64.Vec2
}

///|
/// Constructs a Catmull-Rom segment spanning `p1..p2` with neighbors `p0` and `p3`.
pub fn CatmullRom2::new(
  p0 : @f64.Vec2,
  p1 : @f64.Vec2,
  p2 : @f64.Vec2,
  p3 : @f64.Vec2,
) -> CatmullRom2 {
  { p0, p1, p2, p3, }
}

///|
/// Converts this Catmull-Rom segment to its exact equivalent `CubicBez2`.
pub fn CatmullRom2::to_cubic(self : CatmullRom2) -> CubicBez2 {
  let c1 = @f64.Vec2::new(
    self.p1.x + (self.p2.x - self.p0.x) / 6.0,
    self.p1.y + (self.p2.y - self.p0.y) / 6.0,
  )
  let c2 = @f64.Vec2::new(
    self.p2.x - (self.p3.x - self.p1.x) / 6.0,
    self.p2.y - (self.p3.y - self.p1.y) / 6.0,
  )
  CubicBez2::new(self.p1, c1, c2, self.p2)
}

///|
/// Evaluates the Catmull-Rom segment at `t` in `[0, 1]`.
pub fn CatmullRom2::eval(self : CatmullRom2, t : Double) -> @f64.Vec2 {
  self.to_cubic().eval(t)
}
