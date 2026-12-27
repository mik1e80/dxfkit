"""Compare DXF space membership with an independent ezdxf 1.4.4 reader."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

import ezdxf

ROOT = Path(__file__).resolve().parents[2]
FILES = (
    "examples/space-validation/models/01-paper-masks-model-gap.dxf",
    "testdata/ezdxf/viewports.dxf",
    "examples/cad-ocs/qcad-array-pro.dxf",
    "examples/space-validation/models/03-bricscad-v20-r12-mixed-spaces.dxf",
)

GENERATED = "examples/space-validation/models/02-layout-and-shared-inserts.dxf"


def cli(*args):
    return subprocess.run(
        ["moon", "run", "cli", "--target", "wasm", "--frozen", "--deny-warn", "--", *args],
        cwd=ROOT, capture_output=True, encoding="utf-8", timeout=60,
    )


def generate_layout_fixture():
    """Build the project's own reference drawing using an independent writer."""
    doc = ezdxf.new("R2013")
    doc.layers.new("CUT")
    block = doc.blocks.new("PART")
    edge = [(0, 0), (12, 0), (12, 8), (0, 8), (0, 0)]
    for start, end in zip(edge, edge[1:]):
        block.add_line(start, end, dxfattribs={"layer": "0"})
    doc.modelspace().add_blockref(
        "PART", (10, 20),
        dxfattribs={"layer": "CUT", "rotation": 90, "xscale": -1,
                    "extrusion": (0, 0, -1), "row_count": 2, "column_count": 2,
                    "row_spacing": 30, "column_spacing": 40},
    )
    doc.layout().add_blockref("PART", (100, 200), dxfattribs={"layer": "CUT"})
    doc.layouts.new("Sheet B").add_blockref("PART", (300, 400), dxfattribs={"layer": "CUT"})
    doc.saveas(ROOT / GENERATED)


def comparison_segments(lines):
    def point(value):
        return tuple(round(coordinate, 7) for coordinate in value[:2])

    return sorted(tuple(sorted((point(start), point(end)))) for start, end in lines)


def verify_counts(name, model, paper):
    result = cli("stats", name, "--by-space")
    assert result.returncode == 0, result.stdout + result.stderr
    match = re.search(
        r"模型空间 (\d+) 个实体，已隔离纸空间 (\d+) 个，归属不明确 (\d+) 个"
        r"（仅 ENTITIES 顶层，合计 (\d+) 个",
        result.stdout,
    )
    assert match, (name, result.stdout)
    actual = tuple(map(int, match.groups()))
    assert actual == (model, paper, 0, model + paper), (name, actual)


def verify_generated_layouts():
    doc = ezdxf.readfile(ROOT / GENERATED)
    # The second layout lives in BLOCKS; count its preview separately below.
    verify_counts(GENERATED, 1, 1)
    result = {}
    for layout in doc.layouts:
        references = list(layout.query("INSERT"))
        assert len(references) == 1, layout.name
        ref = references[0]
        cells = list(ref.multi_insert()) if ref.mcount > 1 else [ref]
        expected = [
            (tuple(line.dxf.start), tuple(line.dxf.end))
            for cell in cells for line in cell.virtual_entities()
        ]
        selected = "model" if layout.is_modelspace else layout.name
        output = cli("svg", GENERATED, "--space", selected)
        assert output.returncode == 0, output.stdout + output.stderr
        svg = ET.fromstring(output.stdout)
        actual = [
            tuple(tuple(map(float, val.split(","))) for val in element.attrib["points"].split())
            for element in svg.findall(".//{http://www.w3.org/2000/svg}polyline")
        ]
        assert comparison_segments(expected) == comparison_segments(actual), layout.name
        result[layout.name] = {"insert_instances": len(cells), "wcs_segments": len(expected)}
    assert sorted(item["insert_instances"] for item in result.values()) == [1, 1, 4]
    return {"file": GENERATED, "format": doc.dxfversion, "layouts": result}



def run():
    assert ezdxf.__version__ == "1.4.4"
    origin = Path(__file__).parent
    manifest = json.loads((origin / "provenance.json").read_text(encoding="utf-8"))
    for entry in manifest["cases"]:
        assert entry["license"] == "Apache-2.0"
        assert hashlib.sha256((origin / entry["file"]).read_bytes()).hexdigest() == entry["sha256"]
    observed = []
    for name in FILES:
        document = ezdxf.readfile(ROOT / name)
        model = list(document.modelspace())
        paper = [item for layout in document.layouts if not layout.is_modelspace for item in layout]
        verify_counts(name, len(model), len(paper))
        row = {"file": name, "format": document.dxfversion, "model": len(model), "paper": len(paper), "unknown": 0}
        if name in (FILES[0], FILES[-1]):
            assert document.dxfversion == "AC1009"
            assert len(model) == 3 and len(paper) == 1
            assert all(entity.dxftype() == "LINE" for entity in model + paper)
            endpoints = {}
            for entity in model:
                for point in (tuple(entity.dxf.start), tuple(entity.dxf.end)):
                    endpoints[point] = endpoints.get(point, 0) + 1
            open_ends = sorted(point for point, count in endpoints.items() if count == 1)
            assert open_ends == [(0, 0, 0), (0, 60, 0)]
            assert sorted((tuple(paper[0].dxf.start), tuple(paper[0].dxf.end))) == open_ends
            result = cli("check", name, "--space", "model", "--strict")
            assert result.returncode == 1 and "1 处轮廓没闭合" in result.stdout, result.stdout + result.stderr
            row.update(open_endpoints=open_ends, strict_exit=result.returncode)
        observed.append(row)
    observed.append(verify_generated_layouts())
    print(json.dumps({"oracle": "ezdxf 1.4.4", "cases": observed}, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    if sys.argv[1:] == ["--generate"]:
        assert ezdxf.__version__ == "1.4.4"
        generate_layout_fixture()
    else:
        run()
