"""Compare DXF space membership with an independent ezdxf 1.4.4 reader."""
import json
from pathlib import Path
import re
import subprocess

import ezdxf

ROOT = Path(__file__).resolve().parents[2]
FILES = (
    "examples/space-validation/models/01-paper-masks-model-gap.dxf",
    "testdata/ezdxf/viewports.dxf",
)


def cli(*args):
    return subprocess.run(
        ["moon", "run", "cli", "--target", "wasm", "--frozen", "--deny-warn", "--", *args],
        cwd=ROOT, capture_output=True, encoding="utf-8", timeout=60,
    )


def run():
    assert ezdxf.__version__ == "1.4.4"
    observed = []
    for name in FILES:
        document = ezdxf.readfile(ROOT / name)
        model = list(document.modelspace())
        paper = [item for layout in document.layouts if not layout.is_modelspace for item in layout]
        result = cli("stats", name, "--by-space")
        assert result.returncode == 0, result.stdout + result.stderr
        counts = tuple(map(int, re.findall(r"\d+", result.stdout)))
        assert counts == (len(model), len(paper), 0), (name, counts)
        row = {"file": name, "format": document.dxfversion, "model": len(model), "paper": len(paper), "unknown": 0}
        if name == FILES[0]:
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
    print(json.dumps({"oracle": "ezdxf 1.4.4", "cases": observed}, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    run()
