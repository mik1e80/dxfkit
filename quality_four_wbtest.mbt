///|
test "long HEADER and leading comments survive split input; fallback is visible" {
  let prefix = b"999\n" + Bytes::make(2048, b'x') + b"\n0\nSECTION\n2\nHEADER\n"
  let tail = bytes_of(
    "9\n$ACADVER\n1\nAC1027\n0\nENDSEC\n0\nSECTION\n2\nENTITIES\n0\nTEXT\n1\n中文文本\n0\nENDSEC\n0\nEOF\n",
  )
  let s = TagStream::new()
  assert_true(s.feed(prefix).is_empty())
  let tags = s.feed(tail)
  tags.append(s.finish())
  assert_same_tags(tags, scan_tags(prefix + tail).tags)
  assert_true(tags.any(t => t.value.as_string() == "中文文本"))
  assert_true(s.warnings().is_empty())
  let late = scan_tags(
    b"999\n" + Bytes::make(65536, b'x') + b"\n" + prefix + tail,
  )
  assert_true(late.warnings.any(w => w.contains("64 KiB")))
  assert_true(
    scan_tags(bytes_of("1\n中文\n0\nEOF\n")).warnings.any(w => {
      w.contains("CP1252")
    }),
  )
  assert_true(parse_codepage_name("ansi_936") is Other(936))
  assert_true(parse_codepage_name("ANSI_9.36e2") is Other(0))
}

///|
test "stray SEQEND remains in source only" {
  for flag in [b"", b"66\n0\n"] {
    let doc = read_document(
      b"0\nSECTION\n2\nENTITIES\n0\nLINE\n10\n0\n20\n0\n11\n1\n21\n1\n0\nINSERT\n2\nNOPE\n10\n0\n20\n0\n" +
      flag +
      b"0\nSEQEND\n0\nENDSEC\n0\nEOF\n",
    )
    assert_eq(doc.drawing.section("ENTITIES").unwrap().records.length(), 3)
    let selected = doc.drawing.classify_space()
    assert_eq(selected.counts.model, 2)
    assert_eq(selected.records.length(), 2)
    assert_true(doc.read_warnings.any(w => w.contains("SEQEND")))
  }
}

///|
test "dimension replacement includes trailing literal in length budget" {
  let sb = StringBuilder()
  for _ in 0..<65533 {
    sb.write_string("x")
  }
  let tail = sb.to_string()
  let exact = r12_replace_dimension_parts("<>" + tail, [LabelText("123")], "<>")
  assert_eq(r12_parts_length(exact), 65536)
  let rejected = try {
    ignore(r12_replace_dimension_parts("<>" + tail, [LabelText("1234")], "<>"))
    false
  } catch {
    _ => true
  }
  assert_true(rejected)
}

///|
test "shapes tolerates bounded index variants without swallowing truncation" {
  let header = b"AutoCAD-86 shapes 1.0\r\n\x1a\x00\x00\xff\x00"
  let body = b"\x00\x00\x05\x00\x01\x01\x03\x00\x00\x0a\x02\x00\x00\x00\x10\x00"
  let input = header + b"\x01\x00" + body
  guard load_r12_shx(input) is Ok(font) else { fail("recoverable shapes") }
  assert_eq(font.warnings().length(), 3)
  assert_true(font.glyph_run("ā") is Ok(_))
  assert_true(load_r12_shx(input + b"EO") is Err(_))
  for n in 0..<input.length() {
    assert_true(
      load_r12_shx(Bytes::from_array([ for i in 0..<n => input[i] ])) is Err(_),
    )
  }
}

///|
test "BIGFONT starts pen down on both axes and uses cell for leftward strokes" {
  let font = shx_load(
    font_input(
      b"AutoCAD-86 bigfont 1.0\r\n\x1a\x08\x00\x02\x00\x00\x00\x00\x00\x05\x00\x2f\x00\x00\x00\x41\x00\x02\x00\x34\x00\x00\x00\x00\x0a\x00\x01\x00\x58\x00",
    ),
  )
  let primary = { ..font, big_width: None, }
  guard font.glyph_run("A") is Ok(run) &&
    font.bigfont_vertical_run(primary, "A", _ => Some(65)) is Ok(column) else {
    fail("expected stroke")
  }
  assert_eq(run.paths[0][1].x, -0.5)
  assert_eq(run.advance, 1.0)
  assert_eq(column.paths[0][1].x, -0.5)
}

///|
test "mixed run resolves missing subshape only, respecting recursion budget" {
  let primary = shx_load(
    font_input(
      b"AutoCAD-86 shapes 1.0\r\n\x1a\x00\x00\x42\x00\x02\x00\x00\x00\x05\x00\x42\x00\x04\x00\x00\x0a\x02\x00\x00\x00\x07\x41\x00EOF",
    ),
  )
  let big = shx_load(
    font_input(
      b"AutoCAD-86 bigfont 1.0\r\n\x1a\x08\x00\x02\x00\x00\x00\x00\x00\x05\x00\x2f\x00\x00\x00\x41\x00\x02\x00\x34\x00\x00\x00\x00\x0a\x00\x01\x00\x50\x00",
    ),
  )
  assert_true(primary.glyph_run("B") is Err(_))
  assert_true(big.bigfont_run(primary, "A", _ => None) is Err(_))
  guard big.bigfont_run(primary, "B", _ => None) is Ok(run) else {
    fail("paired subshape")
  }
  assert_eq(run.paths[0][1].x, 0.5)
  assert_true(big.bigfont_run(primary, "B", _ => None, max_work=1) is Err(_))
}

///|
test "BIGFONT empty glyph name is not an end-of-strokes opcode" {
  let font = shx_load(
    font_input(
      b"AutoCAD-86 bigfont 1.0\r\n\x1a\x08\x00\x02\x00\x00\x00\x00\x00\x05\x00\x2f\x00\x00\x00\x40\x81\x03\x00\x34\x00\x00\x00\x00\x0a\x00\x01\x00\x00\x50\x00",
    ),
  )
  guard font.glyph_run("X", map=_ => 0x8140) is Ok(run) else {
    fail("expected stroke")
  }
  assert_eq(run.paths[0][1].x, 0.5)
}

///|
test "deterministic SHX single-byte mutations stay bounded" {
  let source = b"AutoCAD-86 unifont 1.0\r\n\x1a\x01\x00\x00\x00\x08\x00D\x00\x0a\x02\x00\x00\x00\x00\x41\x00\x03\x00\x00\x10\x00"
  guard load_r12_shx(source) is Ok(f) else { fail("one extra record") }
  assert_eq(f.warnings().length(), 1)
  assert_true(f.glyph_run("A") is Ok(_))
  for i in 0..<source.length() {
    for b in [b'\x00', b'\x07', b'\xff'] {
      let bytes = Bytes::from_array(
        [
          for j in 0..<source.length() => if i == j { b } else { source[j] }
        ],
      )
      if load_r12_shx(bytes) is Ok(font) {
        ignore(font.glyph_run("A", max_work=32))
      }
    }
  }
}
