"""Run at repo root with ezdxf 1.4.4. Compare fields before semantic reconstruction."""
from pathlib import Path
from collections import Counter
import json
import math
import subprocess

import ezdxf
from ezdxf.entities import factory
from ezdxf.lldxf.extendedtags import ExtendedTags
from ezdxf.lldxf.tags import group_tags
from ezdxf.lldxf.tagger import tag_compiler
from ezdxf.lldxf.tagger import ascii_tags_loader
from ezdxf.lldxf.types import DOUBLE


def geometry(e):
    d = e.dxf
    k = e.dxftype()
    if k == "LINE":
        return [*d.start, *d.end]
    if k == "POINT":
        return list(d.location)
    if k == "CIRCLE":
        return [*d.center, d.radius]
    if k == "ARC":
        return [*d.center, d.radius, math.radians(d.start_angle), math.radians(d.end_angle)]
    if k == "ELLIPSE":
        return [*d.center, *d.major_axis, d.ratio, d.start_param, d.end_param]
    if k in ("3DFACE", "SOLID", "TRACE"):
        return [v for i in range(4) for v in getattr(d, "vtx" + str(i))]
    if k in ("TEXT", "MTEXT", "ATTDEF", "ATTRIB"):
        return list(d.insert)
    if k == "INSERT":
        return [*d.insert, d.xscale, d.yscale, d.zscale, math.radians(d.rotation)]
    if k == "LWPOLYLINE":
        return [int(e.closed)] + [v for p in e.get_points("xyb") for v in p]


def compare(name, actual, expected):
    if len(actual) != len(expected):
        raise ValueError((name, len(actual), len(expected)))
    for i, ((k, a), (key, b)) in enumerate(zip(actual, expected)):
        if k != key or len(a) != len(b) or not all(
            math.isclose(x, y, abs_tol=1e-10, rel_tol=1e-13) for x, y in zip(a, b)
        ):
            raise ValueError((name, i, k, key, a[:12], b[:12]))


def verify(path, fields, decoded):
    with path.open(encoding="latin1") as stream:
        expected = [(t.code, [float(t.value)]) for t in ascii_tags_loader(stream) if t.code in DOUBLE]
    compare(path.name, [(k, [v]) for k, v in fields], expected)
    # Compare before layout linking merges MTEXT columns and INSERT attributes.
    entities = []
    active = False
    with path.open(encoding="latin1") as stream:
        for group in group_tags(tag_compiler(ascii_tags_loader(stream))):
            kind = group[0].value
            if kind == "SECTION":
                active = group[1].value == "ENTITIES"
            elif kind == "ENDSEC":
                active = False
            elif active:
                entities.append(factory.load(ExtendedTags(group)))
    reference = [(e.dxftype(), row) for e in entities if (row := geometry(e)) is not None]
    compare(path.name, decoded, reference)
    return dict(file=path.name, doubles=len(fields), entities=len(entities),
                compared=dict(sorted(Counter(k for k, _ in reference).items())),
                other=dict(sorted(Counter(e.dxftype() for e in entities if geometry(e) is None).items())))


def main():
    if ezdxf.__version__ != "1.4.4":
        raise RuntimeError("Requires ezdxf 1.4.4")
    raw = subprocess.check_output(
        ["moon", "run", "examples/corpus-oracle", "--target", "wasm", "--deny-warn"],
        encoding="utf8", timeout=180,
    )
    files = {p.name: p for p in Path("testdata/ezdxf").glob("*.dxf")}
    rows = []
    for line in raw.splitlines():
        name, fields, decoded = json.loads(line)
        path = files.pop(Path(name).name)
        rows.append(verify(path, fields, decoded))
    if files or len(rows) != 47:
        raise RuntimeError("Expected exactly 47 unique drawings")
    if sorted(rows, key=lambda r: r["file"]) != json.loads(Path(__file__).with_name("results.json").read_text()):
        raise RuntimeError("Corpus coverage changed; review per-file results")
    print("47 files:", sum(r["doubles"] for r in rows), "real fields,",
          sum(sum(r["compared"].values()) for r in rows), "entity parameter sets")


if __name__ == "__main__":
    main()
