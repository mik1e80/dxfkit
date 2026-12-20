///|
// Only for the committed placeable WMF with positive 16-bit coordinates.
fn b8_word(data : Bytes, i : Int32) -> Int32 {
  data[i].to_int() + (data[i + 1].to_int() << 8)
}

///|
fn bigfont_cad_reference() -> Unit raise {
  let dir = "examples/r12-semantics/b8/"
  let data = @fs.read_file_to_bytes(dir + "chart.wmf")
  assert_eq(data.length(), 1552)
  let points : Array[(Int32, Int32)] = []
  let mut i = 40 // Placeable header and METAHEADER.
  while i < data.length() {
    guard i + 6 <= data.length() && b8_word(data, i + 2) == 0 else {
      fail("invalid record")
    }
    let size = 2 * b8_word(data, i)
    guard size >= 6 && i + size <= data.length() else { fail("invalid size") }
    let op = b8_word(data, i + 4)
    if op == 0x0214 || op == 0x0213 {
      assert_eq(size, 10)
      assert_eq(op, if points.length() % 2 == 0 { 0x0214 } else { 0x0213 })
      points.push((b8_word(data, i + 8), b8_word(data, i + 6)))
    }
    i += size
  }
  assert_eq(points.length(), 8)
  for k, width in [14, 20] {
    let bytes = @fs.read_file_to_bytes(dir + "b\{width}.shx")
    assert_eq(bytes[69].to_int(), width)
    guard @dxfkit.load_r12_shx(bytes) is Ok(font) &&
      font.glyph_run("中", map=_ => 0xD6D0) is Ok(run) else {
      fail("BIGFONT decode")
    }
    assert_eq(run.paths.length(), 2)
    let (x0, y0) = points[4 * k]
    let scale = (points[4 * k + 1].0 - x0).to_double()
    assert_eq(scale, 767.0)
    for j in 0..<4 {
      let (x, y) = points[4 * k + j]
      let p = run.paths[j / 2][j % 2]
      assert_eq(run.paths[j / 2].length(), 2)
      assert_true(((x - x0).to_double() - p.x * scale).abs() <= 2.0)
      assert_true(((y0 - y).to_double() - p.y * scale).abs() <= 2.0)
    }
    let observed = points[4 * k + 3].0 - points[4 * k + 2].0
    assert_true(
      (observed.to_double() - scale * (1.0 + 1.0 / width.to_double())).abs() >
      2.0,
    )
  }
  println("BricsCAD V20 BIGFONT: 8 endpoints within 2 WMF units, W=14 and 20")
}
