# 空间隔离复现与验证

[01-paper-masks-model-gap.dxf](models/01-paper-masks-model-gap.dxf) 为项目自建 AC1009 文件，按根目录 [Apache-2.0](../../LICENSE) 许可分发。原件 SHA-256 为 `6d9fb45a6d25e3ed360417178c9dd83b2414c4d9e18f94f87fae4e0b08913c21`。三个模型空间 LINE 与一个同层纸空间 LINE 构成最小反例，对照 [十一月基线日志摘要和 SVG](../../docs/december-2026/baseline.md)。

第二份输入是现有 ezdxf 语料中按 MIT 分发的 [viewports.dxf](../../testdata/ezdxf/viewports.dxf)，来源与哈希见[清单](../../testdata/ezdxf/MANIFEST.json)。它用于核对真实多空间输入的实体归属。

```sh
moon run cli -- check examples/space-validation/models/01-paper-masks-model-gap.dxf --space model --strict
moon run cli -- stats examples/space-validation/models/01-paper-masks-model-gap.dxf --by-space
moon run cli -- svg examples/space-validation/models/01-paper-masks-model-gap.dxf --space paper
moon test space_wbtest.mbt --target wasm --deny-warn
python -m pip install ezdxf==1.4.4
python examples/space-validation/oracle.py
```

独立 Python 验证的依赖为 MIT 许可的 ezdxf 1.4.4，仅用于验证。两份输入分别实测为模型/纸空间 3/1 与 17/19。最小模型还独立计算开口端点 `(0,0,0)` 与 `(0,60,0)`，严格退出码为 1。该验证覆盖实体归属和这个反例的开口，完整 CAD 布局视觉呈现、复杂纸空间投影和整图加工几何超出验证范围。
