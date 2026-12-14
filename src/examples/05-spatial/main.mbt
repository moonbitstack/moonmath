///|
fn main {
  let bvh = @spatial.Bvh3::build([
    (
      @moonmath.Aabb3::new(
        @moonmath.Vec3::new(0.0, 0.0, 0.0),
        @moonmath.Vec3::new(2.0, 2.0, 2.0),
      ),
      "cube",
    ),
    (
      @moonmath.Aabb3::new(
        @moonmath.Vec3::new(4.0, 0.0, 0.0),
        @moonmath.Vec3::new(6.0, 2.0, 2.0),
      ),
      "far",
    ),
  ])
  let ray = @moonmath.Ray3::new(
    @moonmath.Vec3::new(-5.0, 1.0, 1.0),
    @moonmath.Vec3::new(1.0, 0.0, 0.0),
  )
  let hits = bvh.query_ray(ray)
  let hash : @spatial.SpatialHash2[String] = @spatial.SpatialHash2::new(
    cell_size=2.0,
  )
  hash.insert(
    @moonmath.Aabb2::new(
      @moonmath.Vec2::new(0.0, 0.0),
      @moonmath.Vec2::new(2.0, 2.0),
    ),
    "a",
  )
  hash.insert(
    @moonmath.Aabb2::new(
      @moonmath.Vec2::new(1.0, 1.0),
      @moonmath.Vec2::new(3.0, 3.0),
    ),
    "b",
  )
  println(
    "moonmath 05-spatial: hits=\{hits.length()} pairs=\{hash.pairs().length()}",
  )
}
