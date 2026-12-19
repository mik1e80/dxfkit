///|
/// Explicitly identified source placement. An empty paper name is an unnamed layout.
#derive(Eq)
pub(all) enum EntitySpace {
  ModelSpace
  PaperSpace(String)
  UnknownSpace
}

///|
pub(all) struct SpaceCounts {
  model : Int32
  paper : Int32
  unknown : Int32
}

///|
priv struct SpaceSelection {
  records : Array[Record]
  scope : EntitySpace
  counts : SpaceCounts
  warnings : Array[String]
}

///|
fn layout_block_space(name : String) -> EntitySpace? {
  let key = name.to_upper()
  if key == "$MODEL_SPACE" || key == "*MODEL_SPACE" {
    Some(ModelSpace)
  } else if key == "$PAPER_SPACE" || key.has_prefix("*PAPER_SPACE") {
    Some(PaperSpace(""))
  } else {
    None
  }
}

///|
/// Group-102 application data can contain other 330 handles; those aren't owners.
fn layout_owner(
  record : Record,
  owners : Map[String, EntitySpace],
) -> EntitySpace? {
  let mut depth = 0
  let mut result = None
  for tag in record.common {
    if tag.code == 102 && tag.value is Str(value) {
      if value.has_prefix("{") {
        depth += 1
      } else if value == "}" && depth > 0 {
        depth -= 1
      }
    } else if depth == 0 && tag.code == 330 && tag.value is Str(handle) {
      if result is Some(_) {
        return Some(UnknownSpace)
      }
      result = Some(handle.to_upper())
    }
  }
  match result {
    Some(handle) if !owners.is_empty() =>
      Some(owners.get(handle).unwrap_or(UnknownSpace))
    _ => None
  }
}

///|
fn resolve_space(record : Record, context : EntitySpace?) -> EntitySpace {
  let mut flag = None
  for tag in record.all_of(67) {
    let n = match tag.value {
      I16(n) | I32(n) => n
      _ => return UnknownSpace
    }
    if (n != 0 && n != 1) || (flag is Some(prior) && prior != n) {
      return UnknownSpace
    }
    flag = Some(n)
  }
  let mut layout : String? = None
  for tag in record.all_of(410) {
    guard tag.value is Str(value) else { return UnknownSpace }
    let name = value.trim().to_owned()
    if name == "" ||
      (layout is Some(prior) && prior.to_upper() != name.to_upper()) {
      return UnknownSpace
    }
    layout = Some(name)
  }
  let declared = match layout {
    Some(name) =>
      if name.to_upper() == "MODEL" {
        Some(ModelSpace)
      } else {
        Some(PaperSpace(name))
      }
    None => None
  }
  let resolved = match (context, declared) {
    (Some(UnknownSpace), _) => return UnknownSpace
    (Some(ModelSpace), Some(PaperSpace(_)))
    | (Some(PaperSpace(_)), Some(ModelSpace)) => return UnknownSpace
    (Some(PaperSpace(a)), Some(PaperSpace(b))) =>
      if a != "" && a.to_upper() != b.to_upper() {
        return UnknownSpace
      } else {
        PaperSpace(b)
      }
    (_, Some(space)) | (Some(space), None) => space
    (None, None) => if flag == Some(1) { PaperSpace("") } else { ModelSpace }
  }
  match (resolved, flag) {
    (ModelSpace, Some(1)) | (PaperSpace(_), Some(0)) => UnknownSpace
    _ => resolved
  }
}

///|
fn Drawing::classify_space(
  self : Drawing,
  scope~ : EntitySpace = ModelSpace,
) -> SpaceSelection {
  let owners : Map[String, EntitySpace] = Map([])
  if self.section("TABLES") is Some(tables) {
    for record in tables.records {
      if record.kind == "BLOCK_RECORD" {
        let handle = record.get_string(5).to_upper()
        if handle != "" {
          let space = layout_block_space(record.get_string(2)).unwrap_or(
            UnknownSpace,
          )
          owners[handle] = if owners.contains(handle) {
            UnknownSpace
          } else {
            space
          }
        }
      }
    }
  }
  self.register_named_layouts(owners)
  let records : Array[Record] = []
  let warnings : Array[String] = []
  let mut model_count = 0
  let mut paper_count = 0
  let mut unknown_count = 0
  if self.section("ENTITIES") is Some(entities) {
    let input = entities.records
    let mut i = 0
    while i < input.length() {
      let record = input[i]
      // The raw document retains stray terminators for structural diagnostics.
      if record.kind == "SEQEND" {
        i += 1
        continue
      }
      let mut end = i + 1
      let child = match record.kind {
        "POLYLINE" => "VERTEX"
        "INSERT" => "ATTRIB"
        _ => ""
      }
      if child != "" {
        while end < input.length() && input[end].kind == child {
          end += 1
        }
        if end < input.length() &&
          input[end].kind == "SEQEND" &&
          (child == "VERTEX" || end > i + 1 || record.get_int(66, 0) == 1) {
          end += 1
        }
      }
      let mut space = resolve_space(record, layout_owner(record, owners))
      for offset in (i + 1)..<end {
        if resolve_space(input[offset], Some(space)) is UnknownSpace {
          space = UnknownSpace
          break
        }
      }
      match space {
        ModelSpace => model_count += 1
        PaperSpace(_) => paper_count += 1
        UnknownSpace => {
          unknown_count += 1
          if warnings.length() < 100 {
            warnings.push(
              "实体 \{record.kind}（记录 \{i + 1}）空间归属不明确；已排除，检查不完整",
            )
          }
        }
      }
      if same_check_space(scope, space) {
        for offset in i..<end {
          records.push(input[offset])
        }
      }
      i = end
    }
  }
  if unknown_count > warnings.length() {
    warnings.push(
      "另有 \{unknown_count - warnings.length()} 个空间归属不明确的实体",
    )
  }
  {
    records: if records.is_empty() {
      self.stored_paper_layout(scope, owners, warnings)
    } else {
      records
    },
    scope,
    warnings,
    counts: { model: model_count, paper: paper_count, unknown: unknown_count, },
  }
}

///|
/// Counts top-level ENTITIES before expansion. Named layouts stored only
/// in BLOCKS can be previewed separately and are not included in this count.
pub fn Drawing::space_counts(self : Drawing) -> SpaceCounts {
  self.classify_space().counts
}

///|
fn same_check_space(requested : EntitySpace, actual : EntitySpace) -> Bool {
  match (requested, actual) {
    (ModelSpace, ModelSpace) => true
    (PaperSpace(a), PaperSpace(b)) => a.to_upper() == b.to_upper()
    _ => false
  }
}

///|
pub fn SpaceCounts::to_text(self : SpaceCounts) -> String {
  "检查范围：模型空间 \{self.model} 个实体，已隔离纸空间 \{self.paper} 个，归属不明确 \{self.unknown} 个（仅 ENTITIES 顶层，合计 \{self.model + self.paper + self.unknown} 个，不含仅存于 BLOCKS 的布局）"
}

///|
/// The AcDbLayout group 330 follows the base object's dictionary owner.
fn Drawing::register_named_layouts(
  self : Drawing,
  owners : Map[String, EntitySpace],
) -> Unit {
  let named : Map[String, String] = Map([])
  if self.section("OBJECTS") is Some(objects) {
    for record in objects.records {
      guard record.kind == "LAYOUT" &&
        record.get_in("AcDbLayout", 330) is Some({ value: Str(handle), .. }) &&
        record.get_in("AcDbLayout", 1) is Some({ value: Str(name), .. }) else {
        continue
      }
      let key = handle.to_upper()
      if named.contains(key) {
        owners[key] = UnknownSpace
        continue
      }
      named[key] = name
      match owners.get(key) {
        Some(PaperSpace(_)) if name.trim().to_owned() != "" &&
          name.to_upper() != "MODEL" =>
          owners[key] = PaperSpace(name.trim().to_owned())
        Some(ModelSpace) if name.to_upper() == "MODEL" => ()
        Some(_) => owners[key] = UnknownSpace
        None => ()
      }
    }
  }
}

///|
/// Other paper layouts can be stored as layout-owned BLOCK records. Only use
/// this storage when ENTITIES did not already supply the requested layout.
fn Drawing::stored_paper_layout(
  self : Drawing,
  scope : EntitySpace,
  owners : Map[String, EntitySpace],
  warnings : Array[String],
) -> Array[Record] {
  guard scope is PaperSpace(_) && self.section("BLOCKS") is Some(blocks) else {
    return []
  }
  let input = blocks.records
  let mut found : Array[Record]? = None
  let mut i = 0
  while i < input.length() {
    let header = input[i]
    i += 1
    if header.kind != "BLOCK" {
      continue
    }
    let start = i
    while i < input.length() &&
          input[i].kind != "BLOCK" &&
          input[i].kind != "ENDBLK" {
      i += 1
    }
    let name = header.get_string(2).to_upper()
    guard layout_block_space(name) is Some(PaperSpace(_)) else { continue }
    let effective = match layout_owner(header, owners) {
      Some(space) => space
      None =>
        if name == "$PAPER_SPACE" || name == "*PAPER_SPACE" {
          PaperSpace("")
        } else {
          UnknownSpace
        }
    }
    if same_check_space(scope, effective) {
      if found is Some(_) {
        warnings.push(
          "多个布局块指向同一纸空间；无法确定预览来源",
        )
        return []
      }
      found = Some(input[start:i].to_owned())
    }
  }
  found.unwrap_or([])
}
