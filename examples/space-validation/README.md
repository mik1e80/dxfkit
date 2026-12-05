# 空间隔离复现与验证

[01-paper-masks-model-gap.dxf](models/01-paper-masks-model-gap.dxf) 为项目自建 AC1009 文件，按根目录 [Apache-2.0](../../LICENSE) 许可分发。原件 SHA-256 为 `6d9fb45a6d25e3ed360417178c9dd83b2414c4d9e18f94f87fae4e0b08913c21`。三个模型空间 LINE 与一个同层纸空间 LINE 构成最小反例，对照 [十一月基线日志摘要和 SVG](../../docs/december-2026/baseline.md)。

外部输入之一是现有 ezdxf 语料中按 MIT 分发的 [viewports.dxf](../../testdata/ezdxf/viewports.dxf)，来源与哈希见[清单](../../testdata/ezdxf/MANIFEST.json)。它用于核对真实多空间输入的实体归属。另核对项目已有的 [QCAD 专业版 R12 原件](../cad-ocs/qcad-array-pro.dxf)，该导出保留一个模型 INSERT 和一个纸空间 VIEWPORT，许可和正式导出方法见 [CAD 来源说明](../cad-ocs/README.md)。

[双布局共享块](models/02-layout-and-shared-inserts.dxf) 是项目通过 ezdxf 1.4.4 构造的 AC1027 对照件，按 Apache-2.0 分发，SHA-256 为 `d93454ed3e1edf4b3a9da923a6645d1660a079148bb6fd2805023a5921c76336`。模型空间包含一个使用负缩放、旋转和非默认 OCS 的 2×2 INSERT，两个纸空间各有一个独立实例。用 ezdxf 逐段核对生成 SVG 的 WCS 端点，分别得到 16、4、4 段。可用 `python examples/space-validation/oracle.py --generate` 重建图纸，日期与标识符可能使原始哈希变化。

```sh
moon run cli -- check examples/space-validation/models/01-paper-masks-model-gap.dxf --space model --strict
moon run cli -- stats examples/space-validation/models/01-paper-masks-model-gap.dxf --by-space
moon run cli -- svg examples/space-validation/models/01-paper-masks-model-gap.dxf --space paper
moon test space_wbtest.mbt --target wasm --deny-warn
python -m pip install ezdxf==1.4.4
python examples/space-validation/oracle.py
```

独立 Python 验证的依赖为 MIT 许可的 ezdxf 1.4.4，仅用于验证。最小模型、ezdxf 语料和 QCAD 原件分别实测为模型/纸空间 3/1、17/19 和 1/1。最小模型还独立计算开口端点 `(0,0,0)` 与 `(0,60,0)`，严格退出码为 1。该验证覆盖实体归属和这个反例的开口，完整 CAD 布局视觉呈现、复杂纸空间投影和整图加工几何超出验证范围。

## BricsCAD 原生 AC1009 重放

[原生混合空间图](models/03-bricscad-v20-r12-mixed-spaces.dxf)在 BricsCAD V20.1.08（20.1.08.74241，Windows x64 简体中文版）内创建。项目自建三条模型 LINE 和一条纸空间 LINE，同用 CUT 图层。通过 [生成命令](SpaceFixture.cs) 在独立 CAD 数据库中写入，再调用 `DxfOut(path, 16, DwgVersion.AC1009)` 原样导出。图纸及命令采用 Apache-2.0。BricsCAD 和 SDK 按厂商许可，仓库无需分发厂商组件。原始文件哈希见[来源清单](provenance.json)。

在 BricsCAD V20 SDK 下引用 TD_Mgd.dll、BrxMgd.dll 编译 SpaceFixture.cs，在空白图纸用 NETLOAD 加载并运行 DXFKITSPACEFIXTURE。导出在程序集目录，或用启动进程的 DXFKIT_SPACE_EXPORT_DIR 指定目录。

ezdxf 1.4.4 核验 3 条模型线、1 条纸空间线和两个开口端点。dxfkit 严格退出 1，报告 1 处开口。
