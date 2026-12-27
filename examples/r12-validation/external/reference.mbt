///|
fn reference_paths(
  file : String,
  handle : String,
  closed : Bool,
) -> Array[@dxfkit.Vec3] raise {
  let source = @fs.read_file_to_bytes("testdata/ezdxf/" + file + ".dxf")
  let world = @dxfkit.read_document(source).drawing.expand_world(0.01)
  let selected = world.placed.filter(p => p.entity.handle() == handle)
  assert_eq(selected.length(), 1)
  guard selected[0].flat is @dxfkit.Outline3(points~, closed=actual) else {
    fail("missing outline")
  }
  assert_eq(actual, closed)
  for p in points {
    assert_true(p.z.abs() < 1.0e-9)
  }
  points
}

///|
fn reference_geometry() -> Unit raise {
  let line = reference_paths("valid_lineweights", "2F", false)
  assert_eq(line.length(), 2)
  assert_eq((line[0].x, line[0].y, line[1].x, line[1].y), (0.0, 1.0, 10.0, 1.0))
  let circle = reference_paths("text_alignments", "49", true)
  assert_true(circle.length() >= 3)
  for p in circle {
    let y = p.y + 1.5
    assert_true((p.x * p.x + y * y - 0.01).abs() < 1.0e-9)
  }
  let rect = reference_paths("hatches_1", "224", true)
  assert_eq(rect.length(), 4)
  for i, p in rect {
    let x = if i == 0 || i == 3 { 23.65190322103732 } else { 35.51149783004644 }
    let y = if i < 2 { 33.80403372126781 } else { 24.73033946908114 }
    assert_true((p.x - x).abs() < 1.0e-9 && (p.y - y).abs() < 1.0e-9)
  }
  let arc = reference_paths("hatches_1", "2A2", false)
  assert_true(
    arc[0]
    .sub(@dxfkit.Vec3::new(95.50272119367489, 25.254469070354485, 0.0))
    .length() <
    1.0e-9,
  )
  assert_true(
    arc[arc.length() - 1]
    .sub(@dxfkit.Vec3::new(94.76722237490564, 27.392197673982455, 0.0))
    .length() <
    1.0e-9,
  )
  for i, p in arc {
    assert_true(
      (p
      .sub(@dxfkit.Vec3::new(87.67241705716486, 23.75579501510735, 0.0))
      .length() -
      7.97243292816671).abs() <
      1.0e-9,
    )
    if i > 0 {
      assert_true(p.y > arc[i - 1].y)
    }
  }
  // Independent cubic de Boor values at knots 3,5,7,9,11 (zero based).
  let spline = reference_paths("hatches_2", "21A", false)
  let mut cursor = 0
  for
    (x, y) in [
      (22.07965616927404, 17.88970141145027),
      (38.760474466410955, 14.274938596857506),
      (48.06123036865294, 19.88240153801263),
      (61.28213957751284, 16.733004559058575),
      (68.72358721334537, 17.88970141145026),
    ] {
    let target = @dxfkit.Vec3::new(x, y, 0.0)
    while cursor < spline.length() &&
          spline[cursor].sub(target).length() > 1.0e-9 {
      cursor += 1
    }
    assert_true(cursor < spline.length())
    cursor += 1
  }
}
