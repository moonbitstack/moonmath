---
name: moonmath
description: Vectors, matrices, quaternions, rays, and spatial acceleration for MoonBit, column-major and right-handed, in single and double precision — plus a special-function package (gamma, error, Bessel, elliptic, hypergeometric, zeta) in double and at arbitrary precision. Reach for it when you need 3D transforms, BVH/spatial hashing for a renderer or simulation, or a special-function value you would otherwise hand-roll.
---

# moonmath

## Add it

```moonbit
import {
  "moonbitstack/moonmath",
  "moonbitstack/moonmath/f64",
  "moonbitstack/moonmath/geom",
  "moonbitstack/moonmath/spatial",
  "moonbitstack/moonmath/special",
}
```

`moon add moonbitstack/moonmath` first. The root package is the single-precision shapes, `moonbitstack/moonmath/f64` the same shapes at `Double`, `special` the special functions at `Double`, and `special/generic` the same bodies written once against an `Ops` algebra so they run at any width.

## A transform

```moonbit
let placed = @moonmath.Mat4::from_trs(
  @moonmath.Trs::new(
    @moonmath.Vec3::new(1.0, 0.0, 0.0),
    @moonmath.Quat::identity(),
    @moonmath.Vec3::splat(2.0),
  ),
)
let landed = placed.transform_point(@moonmath.Vec3::one())
```

`Trs` is translation, rotation, scale, in that order; `Mat4::to_trs` reads one back and returns `None` for a matrix with shear or a singular linear part.

## A special function

```moonbit
let root_pi = @special.gamma(0.5)
let drum = @special.bessel_j(0.0, 2.4)
let confluent = @special.hyper1f1(1.0, 2.0, 0.5)
```

## The same value at fifty digits

```moonbit
let ops = @generic.bigfloat_ops(50)
let half = (ops.from_decimal)("0.5")
let wide = @generic.gamma(half, ops)
```

## 2D computational geometry

```moonbit
let pts = [
  @f64.Vec2::new(0.0, 0.0),
  @f64.Vec2::new(2.0, 0.0),
  @f64.Vec2::new(1.0, 1.5),
  @f64.Vec2::new(1.0, 0.4),
]
let hull = @geom.convex_hull(pts)
let tri = @geom.delaunay(pts)
let vor = @geom.voronoi(pts)
```

## The rules that catch people out

- **Matrices are column-major.** `Mat4::from_cols(c0, c1, c2, c3)` takes columns, and a translation lives in `c3`. Copy a `Mat4` straight into a GPU buffer; do not transpose it first.
- **The handedness is right, and so is the clip depth.** `Mat4::perspective` maps to a `0..1` depth range, which is what WebGPU and D3D want, not the `-1..1` of OpenGL.
- **`Float` is the default, `Double` is a separate package.** `@moonmath.Vec3` is `Float`; `@f64.Vec3` is the same API at `Double`. A position past a few kilometres loses its low bits in `Float`.
- **An inverse is an option.** `Mat4::inverse` returns `Mat4?` and answers `None` on a singular matrix rather than filling the result with infinities.
- **`special` is not free of poles.** `@special.gamma` at a non-positive integer, and `hyper1f1` at a non-positive integer `b`, are poles; the functions report them the way `Float` does rather than raising.
- **`hyper2f1` wants the argument inside `(-1, 1)`.** `|x| >= 1` panics. When `c - a - b` is a non-negative whole number the series at the argument converges like `x^k` and is hopeless near one, so the value is taken in its logarithmic form instead and stays bounded however close the argument gets.
- **A `hyper1f1` in the large-parameter region picks its own method.** Past a few hundred the sum cancels beyond any width worth paying for, and the value comes from a rational continued fraction, the uniform Bessel expansion, the large-argument asymptotic or the sum at the argument, chosen per point; the double face widens to a thousand digits for the rows that need it. A handful of points at the far end — two rows of Boost's own unsolved table among them — have no answer here and come back as `0.0`, so read a zero from that region as "not answered" rather than as a value.
- **A skinned joint is a `DualQuat`.** `DualQuat::from_rotation_translation` keeps a turn and the move that follows it as two quaternions; a weighted sum of them, normalized, is a motion again, which a weighted sum of matrices is not. Negate a motion first when its `dot` with the other is negative, as with quaternions.
- **A tangent frame comes from the direction, not from a guess.** `Vec3::any_orthonormal_pair` returns two unit vectors whose cross product is the direction itself, and it is the same pair for the same input; `Vec3::rotate_x`, `rotate_y`, `rotate_z` and `rotate_axis` turn a vector without building a matrix.
