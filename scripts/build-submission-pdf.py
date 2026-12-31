"""Rebuild the historical 0.2.1 one-page brief with audited OFL Noto fonts.
Requires PyMuPDF, fonttools and the pinned Noto Sans CJK TTC files.
This re-embeds fonts only; it does not revise the historical source/CI identity.
"""
import argparse
from pathlib import Path
import hashlib
import io
import fitz
from fontTools import subset
from fontTools.ttLib import TTCollection

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--font-dir', type=Path, default=Path('/usr/share/fonts/opentype/noto'))
args = parser.parse_args()
FONT_SOURCES = {
    "Regular": "b76b0433203017ca80401b2ee0dd69350349871c4b19d504c34dbdd80541690a",
    "Bold": "faa5f3656a78b2e2d450d27fe8382c778bc2b6bb5ea29c986664a6a435056ceb",
}
# Preserve the historical release claims and fixed references; do not
# present this PDF as proof of the current 0.3.6 candidate.
lines = [
    ("dxfkit", "Bold", 25, 33),
    ("MoonBit ASCII DXF R12 记录读取与二维轮廓辅助检查库", "Regular", 13, 23),
    ("历史项目说明 | 工业软件 / 开发者工具 | 正式发布 0.2.1", "Regular", 9, 23),
    ("基线：ASCII R12 / AC1009   输出：原始记录 / WCS XYZ / 轮廓 / 诊断", "Bold", 10, 17),
    ("入口：库 / CLI / 浏览器", "Bold", 10, 23),
    ("01 用途与读取范围", "Bold", 13, 20),
    ("面向 MoonBit 图纸导入、预览和 CAM 前人工复核。以 ASCII DXF R12（AC1009）为基线，在读取预算内保留源字节、有序组码、重复及未知字段、XDATA 和结构记录，并诊断段、表、块与子实体序列问题。已校验的字段及实体语义见兼容矩阵。", "Regular", 10.4, 15),
    ("02 坐标、轮廓与检查边界", "Bold", 13, 20),
    ("适用实体从 OCS 转为 WCS 并保留 XYZ。INSERT 支持行列阵列、三维基点、缩放、旋转、八层内嵌套和实例来源。对位于 WCS Z=0 容差内的受支持轮廓检查闭合、自交、共线重叠、退化和指定净距。损坏、未覆盖内容和预算截断会报告检查不完整。项目范围限 ASCII DXF 读取与受支持的二维辅助检查。", "Regular", 10.4, 15),
    ("03 接口与使用入口", "Bold", 13, 20),
    ("MoonBit API、CLI 和在线预览共用核心实现，提供原始记录、坐标及块实例、二维轮廓、诊断和 SVG。CLI 严格模式可在检查不完整时返回失败。历史安装：mik1e80/dxfkit@0.2.1。项目采用 Apache-2.0，第三方代码及语料分别记录许可。", "Regular", 10.4, 15),
    ("04 案例与独立对照", "Bold", 13, 20),
    ("十类参数模型和十四个输入边界案例保存预期与实际结果。BricsCAD V20.1.08 原生 R12 开放三次 B 样条导出的 56 个样点全部在容差内，最大偏差约 2.18×10^-15 图纸单位。47 份 ezdxf 文件用于分层回归，字段对照、几何验证与样例来源分别记录。", "Regular", 10.4, 15),
    ("05 固定源码与完整 CI", "Bold", 13, 20),
    ("v0.2.1 对应源码 e07ec17f478628d38d3558b1bcf7532e55191c86。完整 CI #45405781541 已通过该提交构建及 Wasm、JavaScript、Native、Wasm GC 四后端测试。Mooncakes 0.2.1 和当时线上演示使用同一源码。此记录不代表后续候选已经验收。", "Regular", 10.4, 15),
    ("GitHub: github.com/mik1e80/dxfkit/tree/v0.2.1", "Regular", 9, 17),
    ("CI: github.com/mik1e80/dxfkit/actions/runs/45405781541", "Regular", 9, 17),
    ("Mooncakes: mooncakes.io/docs/mik1e80/dxfkit@0.2.1", "Regular", 9, 17),
]
foot = "字体：Noto Sans CJK SC，OFL 1.1；历史证据身份保持不变。"
text = "".join(row[0] for row in lines) + foot
doc = fitz.open()
page = doc.new_page(width=595, height=842)
page.draw_line((42, 28), (553, 28), color=(.03,.49,.51), width=3)
fonts = {}
for weight, digest in FONT_SOURCES.items():
    path = args.font_dir / f"NotoSansCJK-{weight}.ttc"
    assert hashlib.sha256(path.read_bytes()).hexdigest() == digest, f"Unreviewed font: {path}"
    collection = TTCollection(path)
    font = next(f for f in collection.fonts if f["name"].getDebugName(1) == "Noto Sans CJK SC")
    assert "SIL Open Font License" in font["name"].getDebugName(13)
    assert set(ord(c) for c in text) <= set(font.getBestCmap()), "Font missing a character"
    sub = subset.Subsetter(options=subset.Options(retain_gids=True))
    sub.populate(text=text)
    sub.subset(font)
    out = io.BytesIO()
    font.save(out)
    buf = out.getvalue()
    fonts[weight] = fitz.Font(fontbuffer=buf)
    page.insert_font(fontname=weight, fontbuffer=buf)
y = 65
for value, weight, size, height in lines:
    chunks = []
    chunk = ""
    for c in value:
        if chunk and fonts[weight].text_length(chunk + c, fontsize=size) > 511:
            chunks.append(chunk)
            chunk = ""
        chunk += c
    if chunk:
        chunks.append(chunk)
    for chunk in chunks:
        page.insert_text((42, y), chunk, fontname=weight, fontsize=size,
                         color=(.03,.49,.51) if weight == "Bold" else (.09,.16,.25))
        y += height
assert y < 785, "Historical brief does not fit one A4 page"
page.insert_text((42,805),foot,fontname="Regular",fontsize=8.5,color=(.38,.42,.46))
doc.set_metadata({"title":"dxfkit 0.2.1 历史项目说明","author":"mik1e80",
                  "creator":"scripts/build-submission-pdf.py","producer":"PyMuPDF"})
doc.save(ROOT / "output/pdf/dxfkit-submission-one-page.pdf",
         garbage=4, deflate=True, no_new_id=True)
