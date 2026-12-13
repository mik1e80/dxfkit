///|
test "R12 public read API retains HEADER TABLES BLOCKS ENTITIES and unknown fields" {
  let source = @utf8.encode(
    "999\ncomment\n0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n9\n$LTSCALE\n40\n2\n0\nENDSEC\n0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n70\n0\n0\nENDTAB\n0\nENDSEC\n0\nSECTION\n2\nBLOCKS\n0\nENDSEC\n0\nSECTION\n2\nENTITIES\n0\nSHAPE\n5\nS1\n2\ncustom\n300\nfirst\n300\nsecond\n1001\nAPP\n1040\n12.5\n0\nENDSEC\n0\nEOF\nTRAILING BYTES",
  )
  let doc = @dxfkit.read_document(source)
  assert_true(doc.profile is @dxfkit.R12)
  assert_eq(doc.source, source)
  assert_true(
    doc.records.any(r => r.kind == "SHAPE" && r.tags.any(t => t.code == 1040)),
  )
  assert_eq(
    doc.records.filter(r => r.kind == "SHAPE")[0].tags
    .filter(t => t.code == 300)
    .map(t => t.value.as_string()),
    ["first", "second"],
  )
  assert_true(doc.records.any(r => r.kind == "EOF"))
  // DXF comments before SECTION are legal and remain in the ordered raw stream.
  assert_eq(doc.read_warnings.length(), 0)
  assert_true(
    doc.drawing.check({ tol: 0.01, min_gap: 0.0, }).has_incomplete_checks(),
  )
}

///|
test "R12 read status and geometry coverage are independent" {
  let doc = @dxfkit.read_document(
    @utf8.encode(
      "0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n0\nENDSEC\n0\nSECTION\n2\nENTITIES\n0\nSHAPE\n2\nfoo\n0\nENDSEC\n0\nEOF\n",
    ),
  )
  assert_true(doc.profile is @dxfkit.R12)
  assert_eq(doc.read_warnings.length(), 0)
  assert_true(
    doc.drawing.check({ tol: 0.01, min_gap: 0.0, }).has_incomplete_checks(),
  )
}

///|
test "R12 reports missing closing records when a section ends or the file is truncated" {
  let cases = [
    ("TABLES", "0\nTABLE\n2\nLAYER\n", "TABLE 缺少 ENDTAB"),
    ("BLOCKS", "0\nBLOCK\n2\nB\n", "BLOCK 缺少 ENDBLK"),
    ("ENTITIES", "0\nPOLYLINE\n66\n1\n", "POLYLINE 缺少 SEQEND"),
    ("ENTITIES", "0\nINSERT\n2\nB\n66\n1\n", "INSERT/ATTRIB 缺少 SEQEND"),
  ]
  let header = "0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n0\nENDSEC\n"
  for (section, body, expected) in cases {
    for suffix in ["0\nENDSEC\n", "0\nEOF\n", ""] {
      let doc = @dxfkit.read_document(
        @utf8.encode(
          header + "0\nSECTION\n2\n" + section + "\n" + body + suffix,
        ),
      )
      assert_true(doc.read_warnings.contains(expected))
      assert_eq(
        doc.read_warnings.any(w => w.contains("缺少 EOF")),
        suffix != "0\nEOF\n",
      )
      assert_eq(
        doc.read_warnings.any(w => {
          w.contains("缺少 ENDSEC") || w.contains("没有 ENDSEC")
        }),
        suffix != "0\nENDSEC\n",
      )
    }
  }
}

///|
test "nested truncation reports each open scope once and resets at a new section" {
  let prefix = "0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n0\nENDSEC\n0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n2\nB\n0\nPOLYLINE\n66\n1\n0\nVERTEX\n10\n0\n20\n0\n"
  for suffix in ["", "0\nSECTION\n2\nENTITIES\n0\nENDSEC\n0\nEOF\n"] {
    let source = @utf8.encode(prefix + suffix)
    let doc = @dxfkit.read_document(source)
    assert_eq(doc.source, source)
    for expected in ["POLYLINE 缺少 SEQEND", "BLOCK 缺少 ENDBLK"] {
      assert_eq(doc.drawing.warnings.filter(w => w == expected).length(), 1)
    }
    let report = doc.drawing.check({ tol: 0.01, min_gap: 0.0, })
    assert_true(report.has_incomplete_checks())
    assert_false(report.passes_strict())
  }
  let closed = @dxfkit.read_document(
    @utf8.encode(prefix + "0\nSEQEND\n0\nENDBLK\n0\nENDSEC\n0\nEOF\n"),
  )
  assert_eq(closed.read_warnings, [])
}

///|
test "a diagnostic limit does not infer missing terminators from an unvisited suffix" {
  let text = StringBuilder()
  text.write_string("0\nSECTION\n2\nENTITIES\n")
  for i = 0; i < 1100; i = i + 1 {
    text.write_string("0\nVERTEX\n10\n1\n20\n2\n")
  }
  text.write_string("0\nENDSEC\n0\nEOF\n")
  let doc = @dxfkit.read_document(@utf8.encode(text.to_string()))
  assert_true(doc.read_warnings.any(w => w.contains("资源上限")))
  assert_false(doc.read_warnings.any(w => w.contains("缺少 EOF")))
}

///|
test "non R12 versions select best effort without claiming conformance" {
  let doc = @dxfkit.read_document(
    @utf8.encode(
      "0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1032\n0\nENDSEC\n0\nEOF\n",
    ),
  )
  assert_true(doc.profile is @dxfkit.BestEffort)
  assert_true(doc.read_warnings.any(w => w.contains("尽力读取")))
}

///|
test "R12 public OCS and world expansion are callable by consumers" {
  match @dxfkit.Ocs::from_extrusion(@dxfkit.Vec3::new(0.0, 0.0, -1.0)) {
    Ok(o) => assert_eq(o.to_wcs(@dxfkit.Vec3::new(2.0, 3.0, 4.0)).x, -2.0)
    Err(msg) => fail(msg)
  }
  let doc = @dxfkit.read_document(
    @utf8.encode(
      "0\nSECTION\n2\nENTITIES\n0\nPOINT\n10\n2\n20\n3\n30\n4\n0\nENDSEC\n0\nEOF\n",
    ),
  )
  let world = doc.drawing.expand_world(0.01)
  match world.placed[0].flat {
    @dxfkit.Dot3(at~) => assert_eq(at.z, 4.0)
    _ => fail("XYZ was not retained")
  }
}
