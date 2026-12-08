# 偏枯「劫」渲染源码与复现说明

本目录是可复现的源码归档。成品由图中的 `ink.py` + `logo_lib.py` + `ZhiMangXing.ttf` + `tex_ink.jpg` 生成，**参数与随机种子未改动**。

## 文件

| 文件 | 作用 |
|---|---|
| `logo_lib.py` | 字体栅格化、遮罩缩放/定位、噪声、距离场、合成等基础函数 |
| `ink.py` | 偏枯水墨渲染（`shuimo(mask, variant, 'dry', seed=21)`）与材质贴图采样 |
| `ZhiMangXing.ttf` | 志莽行书（SIL OFL 1.1），字形底稿 |
| `tex_ink.jpg` | AI 生成的墨/纸材质，仅取高频墨粒，用于字内质感 |
| `build_choice.py` | 定稿成套导出脚本（图标、组合、启动图、验证图） |

## 定稿参数（dry 档，seed = 21）

| 参数 | 值 | 说明 |
|---|---|---|
| 边缘扰动 amp | 1.35 | 位移与笔压阈值放大的倍率 |
| 笔压噪声 | 0.26（代码中再乘 amp，等效 0.351） | 边缘粗细/毛边的低频扰动 |
| core_r | 0.003 × 字高 | 实笔核心的腐蚀量 |
| band_r | 0.012 × 字高 | 干笔边缘带宽度 |
| tex_gain | 0.95 | 材质墨量在边缘带上的强度 |
| hole_amt | 0.80 | 中心干笔空隙强度 |
| edge_break | 0.22 | 边缘按墨量进一步破碎 |
| core_amt | 0.88 | 实笔核心的不透明度 |
| 飞墨 count | 46 | 贴边飞出的墨粒数量 |
| 笔锋分叉 | 8 支 | 沿笔画方向的细缝 |
| bleed | 0.0045 × 字高 | 边缘渗墨 |
| 墨色 dark | `#101819` | 浅底用深墨 |
| 墨色 light | `#F2EBDB` | 深底用米白墨（只换颜色，alpha 不变） |
| 墨色 mono | `#0C1112` | 单色填充，保留毛边 alpha |
| 底色（展示） | `#F2EBDB` | 宣纸米白 |
| seed | 21 | 决定所有随机项；固定后每次结果一致 |

## 输出规格

- 先在 3072×3072 画布渲染（字高 = 0.66 × 画布），再用**预乘 alpha** 缩放：
  - 图标：2048 / 1024 / 512 / 256
  - 组合、启动图：2048、1024、2560×1440
- 预乘缩放代码在 `build_choice.py` 的 `resize_rgba()`，避免半透明边缘出现黑边。

## 复现一张图

```python
import sys
sys.path.insert(0, r'G:\AI\app逆向\KnightChessGodot\design-demos\logo\src')
from logo_lib import glyph_mask, fit_mask, place
from ink import shuimo

m = glyph_mask(wght=400, px=2400, path='ZhiMangXing.ttf')
m, _ = fit_mask(m, 1350)                 # 字高
layer = shuimo(m, 'dark', 'dry')          # 定稿笔意，seed 默认 21
```

成套导出（在同一目录运行）：

```bash
python build_choice.py all
```

## 授权

- **ZhiMangXing.ttf（志莽行书）**：SIL Open Font License 1.1（Google Fonts 仓库 `ofl/zhimangxing/OFL.txt` 已核对）。允许商用、修改与嵌入；若再分发修改后的字体文件，需沿用 OFL 且不得使用保留字体名。
- `tex_ink.jpg`：AI 生成材质，仅作渲染贴图，不含第三方版权素材。
- 本目录代码可自由用于本项目。
