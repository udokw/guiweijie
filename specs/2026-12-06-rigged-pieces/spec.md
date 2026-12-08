# 可动版棋子资产方案（共享骨架 · 生成与绑定 · 成本）

- 日期：2026-12-06
- 目标工程：`G:\AI\app逆向\KnightChessGodot`
- 范围：只做方案与调研；本次只新增本文档，**未对 `assets/` 与 `src/` 做任何写入**（git 中已有的 src 修改不是本次产生）。
- 口径说明：工程内“24 个角色”= 12 职业 × 2 系列（国风 12 + 黏土 Q 版 12），不是 24 个不同职业。

---

## 0. 结论摘要

1. **现有 24 个 GLB 全是静态网格**：`skins=0`、`animations=0`，身高统一 156.0（仅 `yingwei` 因武器为 156.2），三角面 17.5k–60.7k，贴图 3×4096²。当前“会动”靠 `PieceAnim.gd` 的整体位移 + squash & stretch，不是骨骼动画。直接给这批网格加骨骼不可行，**必须先有 A-pose 源网格**。
2. **“生成服务只出静态网格”这句话只对了一半**：图生 3D 的**生成接口**确实只出带贴图网格；但 Tripo / Meshy / 混元现在都提供**单独计费的自动绑骨接口**，可直接返回带骨骼的 GLB/FBX，三家都能 API 批量。区别在骨骼命名规范、是否含动作、对道具/披风的容忍度。
3. **混元对“可绑骨输入”的限制最硬**：官方接口文档明确要求 A/T Pose，且“模型中不应包含人体以外的组件（如武器、坐骑、翅膀等），避免松散衣物、配饰及复杂发型”。本项目大量角色有披风、裙摆、手持武器，**直接送混元绑骨会大面积失败**。
4. **成本不是主要矛盾，返工才是**：24 角色的生成 + 绑骨 + 8 段动作 API 费用大约 **¥190–430**（Tripo/混元）或 **US$40–100**（Meshy 订阅制）；真正的大头是 A-pose 重生成、分件/修权重、Godot 接入与验收，三档总成本约 **¥6,000–46,600**。
5. **推荐路线**：先拿 3 个最难的（剑客/机关/黏土骑士）做 A-pose 重生成 → Tripo Auto Rig（`spec=unity`）→ 8 段 retarget → Godot `SkeletonProfileHumanoid` 接入 → 60px 验收；用实测通过率决定是否批量。**不要一次给 24 个全部绑骨**。

---

## 1. 工程现状核查（这些数字来自实际文件，不是估算）

扫描 `assets/pieces/*/gen/*.glb` 的 JSON 块与 accessor：

| 事实 | 数值 |
| --- | --- |
| 文件数 | 24（国风 12 + 黏土 12） |
| 骨骼 | 全部 `skins = 0` |
| 动画 | 全部 `animations = 0` |
| 身高 | 全部 156.0（`yingwei` 156.2，含武器尖端） |
| 三角面 | 17,551–60,718 |
| 贴图 | 每个 3 张 4096×4096（baseColor / normal / metallicRoughness） |
| 节点 | 多数 1 个 mesh 节点；个别 6–7 个（眼睛/武器分件） |
| 地台 | 生成时已 `strip_base` 去掉；现由 `Arena.gd` 单独挂底座 |

**含义**：

- 这批网格是“展示姿态”（剑客一手举剑、手臂弯在胸前，披风与身体连成一片），不是 A-pose；见 `.screenshots/final_swordsman_y0.png`。自动绑骨需要清晰的手肘、手腕、膝盖轮廓，这批网格不满足。
- 贴图开销：4096² RGBA8 单张约 67 MB，3 张/角色 ×24 ≈ **4.8 GB 显存**（未压缩）；GLB 包体约 **0.4–0.7 GB**。移动端 30fps 下 24 个同时显示已经很重；加蒙皮与动画后必须做 LOD / 贴图降级 / 只让当前行动棋子播放。
- 三角面是 AI 生成的“三角汤”，没有关节环线；即使绑定成功，肘/膝弯曲也会塌陷。这是“自动绑定成功率”之外的第二道坎。

> 核查方式：用只读脚本解析每个 GLB 的 JSON chunk 与 `POSITION` accessor 的 min/max，统计 `skins`/`animations`/三角面/贴图尺寸；未写入或改动任何资产。

---

# 第一部分 · 共享骨架规格（可直接发给美术/生成流程）

## 2.1 单位、坐标与朝向

| 项 | 约定 |
| --- | --- |
| 单位 | 工程世界按 156 身高标定（不是米制 1.56m）；统一按 156 导出，不按米制重导 |
| 身高 | 脚底 y=0，头顶 y≈156；所有角色统一 |
| 世界轴 | +Y 向上，+Z 为角色正前方，+X 为角色左侧（右手系，与 glTF 一致） |
| 面朝 | 网格面朝 **+Z**（Tripo/Meshy/Mixamo 的标准前向）；进 Godot 后按现有棋子朝向统一加一次 `rotation.y = PI`（先确认 `Arena.gd` 现有朝向，避免重复旋转），或在代码里按 +Z 处理 |
| 原点 | 双脚中点、地面 y=0；X/Z 居中 |
| 变换 | 导出前 Apply Rotation/Scale；Armature scale=1；禁止非均匀缩放 |
| 骨骼局部轴 | 长轴 = 局部 +Y（head→tail）；roll 统一用 Blender `Recalculate Roll → Global +Z`，左右骨自动镜像；不要手工逐骨拧 roll |

> 为什么强调 +Z：Meshy 的绑骨接口明确要求角色正面朝 +Z，否则姿态估计失败；Tripo/Mixamo 也以 +Z 为前向。源文件保持 +Z，Godot 侧再转，最省事。

## 2.2 骨骼清单

命名直接采用 **Godot `SkeletonProfileHumanoid` 的骨名**（Root/Hips/Spine/Chest/Neck/Head/LeftShoulder/LeftUpperArm/LeftLowerArm/LeftHand/LeftUpperLeg/LeftLowerLeg/LeftFoot…），这样 Godot 的 BoneMap 可以 1:1 映射，不需要改名。左右统一用 `Left*` / `Right*`，不要用 `_L` / `.L`。

### 2.2.1 层级

```
Root
└─ Hips
   ├─ Spine
   │  └─ Chest
   │     ├─ Neck
   │     │  └─ Head
   │     ├─ LeftShoulder
   │     │  └─ LeftUpperArm
   │     │     └─ LeftLowerArm
   │     │        └─ LeftHand
   │     ├─ RightShoulder
   │     │  └─ RightUpperArm
   │     │     └─ RightLowerArm
   │     │        └─ RightHand
   │     │           └─ Weapon_R        （挂点骨，不蒙皮）
   │     ├─ Cape_01
   │     │  └─ Cape_02
   ├─ Skirt_F
   ├─ Skirt_B
   ├─ LeftUpperLeg
   │  └─ LeftLowerLeg
   │     └─ LeftFoot
   └─ RightUpperLeg
      └─ RightLowerLeg
         └─ RightFoot
```

### 2.2.2 完整版 25 根（23 蒙皮骨 + Root + 1 武器挂点骨）

坐标按身高 156、A-pose 40° 给出；右侧为左侧 X 取负。允许逐角色 ±8% 的关节高度偏差，自动绑骨以网格实际关节为准，下表是“生成/手工绑定”的参考值。

| # | 骨骼名 | 父级 | 类型 | 头 (x,y,z) | 尾 (x,y,z) | Godot Profile | 说明 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Root | — | 非变形 | 0,0,0 | 0,8,0 | Root | 根，保持原点；不做位移 |
| 2 | Hips | Root | 蒙皮 | 0,58,0 | 0,64,0 | Hips | 骨盆 |
| 3 | Spine | Hips | 蒙皮 | 0,64,0 | 0,84,0 | Spine | 腰/下胸 |
| 4 | Chest | Spine | 蒙皮 | 0,84,0 | 0,102,0 | Chest | 胸/肩带 |
| 5 | Neck | Chest | 蒙皮 | 0,102,0 | 0,110,0 | Neck | 颈 |
| 6 | Head | Neck | 蒙皮 | 0,110,0 | 0,150,0 | Head | 头 |
| 7 | LeftShoulder | Chest | 蒙皮 | 6,101,0 | 21,102,0 | LeftShoulder | 锁骨 |
| 8 | LeftUpperArm | LeftShoulder | 蒙皮 | 21,102,0 | 33.9,86.7,0 | LeftUpperArm | 上臂 |
| 9 | LeftLowerArm | LeftUpperArm | 蒙皮 | 33.9,86.7,0 | 45.4,72.9,0 | LeftLowerArm | 前臂 |
| 10 | LeftHand | LeftLowerArm | 蒙皮 | 45.4,72.9,0 | 51.8,65.2,0 | LeftHand | 手（Q 版连指/拳套） |
| 11 | RightShoulder | Chest | 蒙皮 | -6,101,0 | -21,102,0 | RightShoulder | 镜像 |
| 12 | RightUpperArm | RightShoulder | 蒙皮 | -21,102,0 | -33.9,86.7,0 | RightUpperArm | 镜像 |
| 13 | RightLowerArm | RightUpperArm | 蒙皮 | -33.9,86.7,0 | -45.4,72.9,0 | RightLowerArm | 镜像 |
| 14 | RightHand | RightLowerArm | 蒙皮 | -45.4,72.9,0 | -51.8,65.2,0 | RightHand | 镜像 |
| 15 | LeftUpperLeg | Hips | 蒙皮 | 10.5,56,0 | 10.5,34,0 | LeftUpperLeg | 大腿 |
| 16 | LeftLowerLeg | LeftUpperLeg | 蒙皮 | 10.5,34,0 | 10.5,15,0 | LeftLowerLeg | 小腿 |
| 17 | LeftFoot | LeftLowerLeg | 蒙皮 | 10.5,15,0 | 10.5,2,20 | LeftFoot | 脚/靴 |
| 18 | RightUpperLeg | Hips | 蒙皮 | -10.5,56,0 | -10.5,34,0 | RightUpperLeg | 镜像 |
| 19 | RightLowerLeg | RightUpperLeg | 蒙皮 | -10.5,34,0 | -10.5,15,0 | RightLowerLeg | 镜像 |
| 20 | RightFoot | RightLowerLeg | 蒙皮 | -10.5,15,0 | -10.5,2,20 | RightFoot | 镜像 |
| 21 | Cape_01 | Chest | 蒙皮 | 0,96,-9 | 0,72,-13 | — | 披风上段 |
| 22 | Cape_02 | Cape_01 | 蒙皮 | 0,72,-13 | 0,42,-15 | — | 披风下段 |
| 23 | Skirt_F | Hips | 蒙皮 | 0,58,7 | 0,32,9 | — | 前裙摆 |
| 24 | Skirt_B | Hips | 蒙皮 | 0,58,-7 | 0,32,-9 | — | 后裙摆 |
| 25 | Weapon_R | RightHand | 挂点 | -45.4,72.9,0 | -45.4,92.9,0 | — | 武器挂点，不蒙皮；武器用 BoneAttachment3D 挂上 |

**武器左右手问题**：默认挂 `RightHand`。弓手、乐师等左手持械角色，不新增骨，直接把武器 100% 蒙皮到 `LeftHand` 或把 `BoneAttachment3D` 改挂 `LeftHand`；不要为个别角色改共享骨架层级。

### 2.2.3 最小版 18 根（适合 Q 版、不指手）

最小版 = Godot Humanoid 17 根必需骨 + Root，正好 18 根；**Chest/Neck 省略，Spine 直接到颈根，Head 从 y=104 起**；无披风/裙摆/武器骨。

| # | 骨骼名 | 父级 | 头 (x,y,z) | 尾 (x,y,z) |
| --- | --- | --- | --- | --- |
| 1 | Root | — | 0,0,0 | 0,8,0 |
| 2 | Hips | Root | 0,58,0 | 0,64,0 |
| 3 | Spine | Hips | 0,64,0 | 0,104,0 |
| 4 | Head | Spine | 0,104,0 | 0,150,0 |
| 5 | LeftShoulder | Spine | 6,101,0 | 21,102,0 |
| 6 | LeftUpperArm | LeftShoulder | 21,102,0 | 33.9,86.7,0 |
| 7 | LeftLowerArm | LeftUpperArm | 33.9,86.7,0 | 45.4,72.9,0 |
| 8 | LeftHand | LeftLowerArm | 45.4,72.9,0 | 51.8,65.2,0 |
| 9 | RightShoulder | Spine | -6,101,0 | -21,102,0 |
| 10 | RightUpperArm | RightShoulder | -21,102,0 | -33.9,86.7,0 |
| 11 | RightLowerArm | RightUpperArm | -33.9,86.7,0 | -45.4,72.9,0 |
| 12 | RightHand | RightLowerArm | -45.4,72.9,0 | -51.8,65.2,0 |
| 13 | LeftUpperLeg | Hips | 10.5,56,0 | 10.5,34,0 |
| 14 | LeftLowerLeg | LeftUpperLeg | 10.5,34,0 | 10.5,15,0 |
| 15 | LeftFoot | LeftLowerLeg | 10.5,15,0 | 10.5,2,20 |
| 16 | RightUpperLeg | Hips | -10.5,56,0 | -10.5,34,0 |
| 17 | RightLowerLeg | RightUpperLeg | -10.5,34,0 | -10.5,15,0 |
| 18 | RightFoot | RightLowerLeg | -10.5,15,0 | -10.5,2,20 |

> 18 根里没有 Chest/Neck，躯干弯曲只能靠 Spine + Head 两段，Q 版短颈下视觉可接受；代价见 2.6。
>
> **兼容性提醒**：Godot 的 `SkeletonProfileHumanoid` 把 Chest/Neck 标为可选，但个别版本可能要求 Shoulder 的父级是 Chest、Head 的父级是 Neck。若 BoneMap 出现红点，直接补 Chest/Neck（变成 19–20 骨），不要为了“18 这个数字”牺牲可重定向性；以实测 BoneMap 全绿为准。

## 2.3 绑定姿态：A-pose 标准

以下数值直接来自工程内手工骨架 `SwordsmanRig.gd` 的关节高度（hips 58 / knee 34 / ankle 15 / shoulder 102 / elbow 82 / wrist 64 / head 113 / 头顶约 155），只把手臂从“自然下垂”旋转到 A-pose；方案统一按身高 156 计。

| 项 | 标准 | 容差 |
| --- | --- | --- |
| 上臂外展 | 与竖直方向 **40°**（即与水平线成 50°） | ±3° |
| 前臂 | 与上臂基本同向，肘微屈 **3–5°** | ±2° |
| 掌心 | **朝下**（palm down），拇指朝 +Z 前方 | — |
| 手腕 | 与前臂成直线，不内旋/外翻 | ±5° |
| 双脚踝间距 | **21 单位**（身高的 13.5%），踝中心 x=±10.5 | ±2 |
| 脚尖 | 朝前，外八 **5–8°**；膝盖朝前 | ±3° |
| 腿 | 伸直但不锁死；膝朝 +Z | — |
| 头/躯干 | 头朝正前，下巴微收；不歪头、不扭腰 | — |
| 身高 | 156（脚底 0 → 头顶 156） | ±2 |
| 头身比 | 3.2–3.5 头身；头宽 ≈ 0.28×身高 | ±10% |
| 肩宽 | ≈ 0.27×身高（肩关节 ±21） | ±8% |
| 胯宽 | ≈ 0.135×身高（腿根 ±10.5） | ±8% |

### 关节高度比例（身高 156）

| 关节 | y | y/156 | 说明 |
| --- | --- | --- | --- |
| 脚底 | 0 | 0% | 原点 |
| 踝（Foot 头） | 15 | 9.6% | |
| 膝（LowerLeg 头） | 34 | 21.8% | |
| 腿根（UpperLeg 头） | 56 | 35.9% | |
| 骨盆（Hips） | 58 | 37.2% | |
| 腰（Spine） | 64 | 41.0% | |
| 胸（Chest） | 84 | 53.8% | |
| 肩（UpperArm 头） | 102 | 65.4% | |
| 颈（Neck） | 102–110 | 65.4–70.5% | |
| 头底（Head 头） | 110 | 70.5% | |
| 头顶 | 156 | 100% | |
| 肘（A-pose） | 86.7 | 55.6% | 自然下垂时 82 |
| 腕（A-pose） | 72.9 | 46.7% | 自然下垂时 64 |

> 自动绑骨器会按网格实际形状拟合关节，不要求逐点等于上表；上表用于**生成 A-pose 参考图/手工绑定**，以及验收时判断比例是否跑偏。

### A-pose 三视图交付要求

- 正面、侧面、背面各一张，纯色背景，无地台、无武器（武器单独一张“持械参考”）。
- 手臂与躯干之间必须有可见空隙（≥ 8 单位），披风/裙摆不贴手臂。
- 不要给模型加“展示姿势”（举剑、叉腰、歪头）；绑定前保持中性。
- 参考图分辨率 ≥ 1024²，角色占画面高度 ≥ 80%。

## 2.4 蒙皮与分件要求

### 2.4.1 必须分件

| 分件 | 处理 | 权重 |
| --- | --- | --- |
| 身体（含头/发/手/脚） | 一个 SkinnedMesh | 17 或 23 根变形骨（+Root） |
| 武器（剑/枪/弓/琵琶/葫芦等） | **独立 mesh**，不焊接 | 100% `Weapon_R` 或 `LeftHand`；或 `BoneAttachment3D` 刚性挂接 |
| 披风 | **独立 mesh** | `Cape_01`/`Cape_02` 两段渐变，根部可混 10–20% `Chest`；禁止吃手臂/腿权重 |
| 裙摆 | **独立 mesh**（至少前/后两片） | `Skirt_F`/`Skirt_B` + 根部 `Hips`；禁止吃腿权重 |
| 地台/底座 | **独立节点**，不随角色导出 | 不蒙皮；继续由 `Arena.gd` 单独挂 |
| 头饰/翎子/发带 | 独立 mesh 或与头合并 | 100% `Head`（刚性） |

禁止：布尔合并、把武器/披风焊进身体、用同一材质把分件合并成一个 mesh。分件是自动绑骨与后续换装的唯一前提。

### 2.4.2 关节环线密度

| 部位 | 要求 |
| --- | --- |
| 肩、肘、髋、膝 | 关节中心两侧各 ≥3 圈环线（共 ≥6 圈），环线间距 ≤ 0.35×肢体半径 |
| 腕、踝 | 两侧各 ≥2 圈 |
| 颈 | ≥2 圈 |
| 腰（Spine–Chest） | ≥3 圈 |
| 裙摆/披风 | 沿长度 ≥4 段、横向 ≥6 段，保证 2 骨弯曲不折纸 |
| 手指 | 不做指骨；Q 版连指/拳套按整手一块蒙皮 |

**AI 三角网格的现实**：当前 24 个 GLB 没有环线，直接绑骨后肘/膝弯曲超过 ~45° 会明显塌陷。两条路：
1. 先做一次自动重拓扑（Tripo Retopology ¥2.45–2.80/件；混元智能拓扑 50 积分=¥6.00/件），再绑骨；
2. 接受三角网格，但把动作弯曲限制在 45° 内，并用“整体位移 + squash”补足表演（这也是现有 `PieceAnim` 的做法）。

### 2.4.3 权重规范

| 项 | 规范 |
| --- | --- |
| 最大影响骨数 | **4 骨/顶点**（Godot/glTF 默认）；关节区尽量 ≤2 骨主导；布料 ≤3 骨 |
| 权重和 | 每条顶点 = 1.0；无 0 权顶点；无负权 |
| 命名 | 顶点组名必须**逐字等于骨骼名**；不要 `mixamorig:` 前缀、空格、中文、`.L` 后缀 |
| 硬表面 | 甲片、武器、头饰、靴底单骨 100% |
| 软表面 | 披风/裙摆 2–3 骨线性渐变；不要跨身体（左臂不吸右胸） |
| 导出前 | `Limit Total = 4` → `Normalize All` → `Clean 0.001` → 左右 `Symmetrize` |
| 校验 | 随机抽 10 个顶点，权重和 0.99–1.01；摆 45° 肘/膝，看是否穿孔/塌陷 |

## 2.5 Godot 侧约定

### 2.5.1 节点与资源命名

| 对象 | 名称 | 说明 |
| --- | --- | --- |
| 根节点 | `PieceRoot` | 挂 `rotation.y = PI`（源文件 +Z → 引擎 -Z 前向） |
| 骨架 | `Skeleton3D` | 不要再嵌套第二个 Skeleton3D |
| 身体网格 | `Body` | SkinnedMesh3D |
| 武器 | `Weapon` | 独立 Mesh3D + `BoneAttachment3D(bone_name="Weapon_R")` |
| 动画播放器 | `AnimationPlayer` | 每个角色一个；共享库用 `add_animation_library` |
| 动画树 | `AnimationTree` | 可选；见 2.5.3 |
| 动画库 | `res://assets/anim/piece_humanoid.res` | 24 个角色共用一份，不要复制 24 份 |

### 2.5.2 动画片段命名与规格（30 fps，原地）

| 片段 | 帧数 | 时长 | 循环 | 事件帧（方法轨） | 用途 |
| --- | --- | --- | --- | --- | --- |
| `idle` | 60 | 2.0s | 是 | — | 呼吸、轻微摆动 |
| `walk` | 30 | 1.0s | 是 | 8 / 23 脚步 | 走一格 |
| `run` | 21 | 0.7s | 是 | 5 / 15 脚步 | 快速移动/技能位移 |
| `attack` | 15 | 0.5s | 否 | 8 `on_hit` | 吃子/攻击 |
| `hit` | 12 | 0.4s | 否 | — | 被击/陷阱 |
| `death` | 36 | 1.2s | 否 | 24 `on_collapse` | 被吃/淘汰 |
| `skill` | 27 | 0.9s | 否 | 12 `on_cast` | 技能 |
| `victory` | 60 | 2.0s | 是 | 15 / 35 欢呼 | 胜利 |

要求：

- **全部原地**（in-place）：Root 与 Hips 的 XZ 位移每个循环 < 2 单位；棋盘位移由代码 tween 完成。
- 循环片段首尾帧姿势完全一致；不要缩放轨；不要负缩放。
- 8 段必须同名同序，24 个角色共用；风格差异只允许在 `skill`/`victory` 里用 2–3 个变体（`skill_a` / `skill_b`），不要每角色一套。
- 事件帧用方法轨（`AnimationPlayer` 的 method track）打给 `PieceRoot`，替代现在在代码里写死的时间点。

### 2.5.3 AnimationTree 用法

推荐两层：

```
AnimationNodeStateMachine (tree_root)
├─ idle        AnimationNodeAnimation(animation="idle")
├─ locomotion  AnimationNodeBlendSpace1D（blend_position 由 speed 驱动）
│              ├─ 0.0 → idle
│              ├─ 1.0 → walk
│              └─ 2.0 → run
├─ attack      AnimationNodeOneShot(shot="attack")
├─ hit         AnimationNodeOneShot(shot="hit")
├─ skill       AnimationNodeOneShot(shot="skill")
├─ death       AnimationNodeAnimation(animation="death")   # 终态，不自动回
└─ victory     AnimationNodeAnimation(animation="victory") # 循环
```

- 连线：`idle ↔ locomotion` 0.15s；`locomotion → attack/hit/skill` 0.08s；`* → death` 0.1s；`idle → victory` 0.2s。
- `AnimationTree.anim_player = AnimationPlayer`；`tree_root = 上述状态机`；`active = true`。
- 棋盘场景里**只让当前行动棋子** `active = true`；其余棋子 `active = false` + `AnimationPlayer.play("idle"); seek(0, true); pause()`，保持一个自然站姿而不是 A-pose。
- 如果嫌 AnimationTree 重，最低配可以只用 `AnimationPlayer.play("walk")` 做单次步进；但 `idle↔walk↔run` 的过渡会硬切。

### 2.5.4 GLB 导入选项（Godot 4.3）

选中 GLB → Import 面板 `Advanced...`：

| 面板 | 选项 | 设置 |
| --- | --- | --- |
| Scene | Import | 开 |
| Scene | Root Type | `Node3D` |
| Scene | Root Name | 留空 |
| Scene | Apply Root Scale | **关**（缩放已在 DCC 归一化） |
| Meshes | Generate LODs | 开（移动端；3 级） |
| Meshes | Ensure Tangents | 关（已有切线） |
| Animation | Import | 开 |
| Animation | FPS | **30** |
| Animation | Remove Immutable Tracks | 先关，验收后再开 |
| Animation | Optimize Animation Size | 先关，验收后再开 |
| Animation | Save to File | 开（共享动画库时） |
| Skeleton3D | Retarget → Bone Map | 新建 `BoneMap`，Profile = `SkeletonProfileHumanoid`，逐骨映射 17 根必需骨 |
| Materials | Extract | 可选；共用材质时开 |

导入后检查 Output：`BoneMap` 里 17 根必需骨不能有红点；有红点就是骨名或层级不对，先改源文件，不要靠 BoneMap 硬凑。

> 面板文案以 Godot 4.3 英文界面为准；中文汉化或小版本可能略有差异。

### 2.5.5 尺寸归一化的坑

Tripo/Meshy 的绑骨输出在不同 `skeleton_template` 下单位不同：Meshy 文档写明默认 `meshyrig` 用厘米，其他模板（`unity_humanoid`/`mixamo` 等）用**米**；Tripo/混元的 GLB/FBX 也可能按米或厘米。工程世界是 156 单位，**必须在 Blender 里统一乘到 156 并 Apply Scale**，不要在 Godot 里给带蒙皮的 `PieceRoot` 加 `scale`（会连带影响骨骼与法线）。

## 2.6 18 骨最小版 vs 25 骨完整版

| | 18 骨最小版 | 25 骨完整版 |
| --- | --- | --- |
| 骨骼数 | 18（17 必需 + Root） | 25（23 蒙皮 + Root + 1 武器挂点） |
| 躯干 | 只有 Spine，无 Chest/Neck | Spine+Chest+Neck |
| 披风/裙摆 | 无独立骨，只能刚性挂在 Chest/Hips，摆动僵硬 | 披风 2 段 + 裙摆 2 片，可做二次摆动 |
| 武器 | 刚性挂手，不能独立表演/拖尾 | `Weapon_R` 挂点，可独立转、做拖尾 |
| 可演动作 | idle / walk / run / attack / hit / death / victory（基础）；无躯干扭转、无头部独立转动、无裙摆飘动 | 上述全部 + 躯干扭转、头看、披风/裙摆摆动、武器独立动作 |
| 自动绑骨难度 | 低（骨少、无布料/道具） | 中高（布料/武器必须分件，混元会直接拒） |
| 蒙皮/修权重工时 | 基准 | +30–50% |
| 动画制作 | 8 段基础，1–2 天 | 8 段 + 4 根辅助骨，+1–2 天 |
| 适用 | 60px 棋盘、移动端、先跑通 | 预览/展示、特写、技能演出 |

**建议**：第一版用 18 骨把 24 个角色跑通；`Cape/Skirt/Weapon` 先做刚性挂接。等 60px 验收通过、确实需要特写时，再升级到 25 骨。不要第一版就上 25 骨。

## 2.7 交付与验收清单

美术/管线交付：

- [ ] `*.blend`：A-pose、Armature scale=1、所有变换已 Apply
- [ ] `*_rigged.glb`：带 Skeleton3D + 蒙皮，无动画
- [ ] `*_anim.glb`：8 段动画（或一份共享 `piece_humanoid.glb`）
- [ ] 贴图：baseColor / normal / metallicRoughness，≤2048²（移动端）
- [ ] `bone_map.md`：骨名 → Godot Profile 映射表
- [ ] 三视图截图 + 关节弯曲 45° 测试截图

验收：

- [ ] 骨名逐字匹配 2.2 表；无 `mixamorig:` 前缀；左右镜像
- [ ] 17 根必需骨在 Godot BoneMap 全绿
- [ ] 最大 4 骨/顶点；权重和 1.0；无 0 权顶点
- [ ] 武器/披风/裙摆/地台均为独立对象
- [ ] `idle` 首尾帧一致；`walk/run` 原地；`attack` 事件帧在第 8 帧
- [ ] 60px 棋盘截图：剪影可辨、无穿模、无抖动
- [ ] 24 个同屏 30fps：只让 1 个 `AnimationTree.active`，其余暂停

---

# 第二部分 · 生成与绑定流程 + 成本

## 3.1 事实核查：生成服务到底带不带骨骼？

**结论：生成接口不带骨骼；但三家都提供“第二次调用”的自动绑骨接口，可以直接出带骨骼模型。**

| 服务 | 生成接口产出 | 是否有绑骨接口 | 绑骨产出 | 备注 |
| --- | --- | --- | --- | --- |
| 混元生 3D（腾讯云 ai3d） | 带贴图网格（GLB/OBJ 等，看参数） | 有：`SubmitAutoRiggingJob`（Version 2025-05-13） | 带骨骼文件（TokenHub 文档示例为 **FBX**；ai3d 查询接口的实际格式以 `ResultFile3Ds` 为准）+ 1 个 `MotionType` 预设动作 | **要求 A/T Pose；明确禁止武器/坐骑/翅膀/松散衣物/配饰/复杂发型**；默认 1 并发；输入 ≤60MB |
| 混元 TokenHub | 同上 | 有：`hy-3d-rigging` | 带骨骼 FBX | 与 ai3d 同一能力，计费通道不同 |
| Tripo | 带贴图 GLB | 有：`POST /animations/rig`（Auto Rig v3.0-20260909） | 带骨骼 GLB/FBX | 可指定 `spec=tripo/mixamo/actorcore/unity/unreal/vrm`；`rig-check` 免费；`out_format=glb` 可直接进 Godot |
| Meshy | 带贴图 GLB | 有：`POST /openapi/v1/rigging` | 带骨骼 GLB/FBX + 自带 walk/run 基础动画 | `skeleton_template` 支持 `meshyrig/mixamo/ue5_mannequin/unity_humanoid/blender_rigify_basic_human` 等；要求正面朝 +Z；≤380k 三角面 |
| Mixamo | — | 有：网页 Auto-Rigger（非 API） | FBX | 免费；**中国大陆国家代码账号不可用**；道具/大披风/大头发容易失败 |
| AccuRig | — | 有：桌面 GUI（非 API） | FBX | 免费商用；支持 A/T Pose 与多 mesh；以人形骨架为主，武器/披风通常需另行挂接（未查到官方道具骨说明） |

**所以正确流程不是“生成 → 手工绑定”一条路，而是：**

```
A-pose 参考图
   ↓ 图生 3D（Tripo / 混元 / Meshy / 本机 Hunyuan3D）
静态 A-pose 网格（带贴图）
   ↓ 自动绑骨 API（Tripo ¥1.75 / Meshy 5 credits / 混元 10 积分）
带骨骼 GLB/FBX（骨骼命名选 unity / mixamo）
   ↓ 重定向到共享骨架（Tripo retarget ¥0.70/段，或 Meshy 动画库，或 Blender 手工）
8 段动作（idle/walk/run/attack/hit/death/skill/victory）
   ↓ Godot 导入 + BoneMap + AnimationTree
24 个角色共用一套骨架与一套动画库
```

**关于“已有 24 个静态网格”**：它们不是 A-pose，且武器/披风与身体粘连。混元会直接拒绝；Tripo/Meshy 可能绑上但手肘/膝盖权重会很差。**建议重生成 A-pose 源网格，而不是在这批网格上硬绑**。

## 3.2 价格、商用授权、API 批量能力

> 查询日期：**2026-12-06**。汇率按 1 USD ≈ 7.1 CNY 折算（假设，非报价）。价格均不含税。

### 3.2.1 生成

| 服务 | 单价（查证） | 24 角色（含 ~40% 重试） | API 批量 | 商用授权 |
| --- | --- | --- | --- | --- |
| Tripo 多视图 + 标准贴图 | **¥2.10/件**（H 系列价目页；P2 以控制台为准） | ≈ ¥50–71 | 有，异步 task + API Key | 免费 Studio 档 CC BY 4.0、非商用；付费档含私有/商用。API 商用条款建议向官方二次确认 |
| 混元生 3D 专业版 | Normal 20 + 多视图 10 + PBR 10 + 面数 10 = **50 积分 = ¥6.00/件**（0.12 元/积分） | ≈ ¥144–202 | 有，TC3 签名 / TokenHub Bearer | 按腾讯云服务协议；未见单独“生成内容授权”条款，建议企业协议/商务确认 |
| Meshy | 约 **30 credits/件**（Pro $20/月含 1,000 credits） | ≈ US$14–20（含重试约 720–1,000 credits） | 有，`/openapi/v1/*`，需付费档 | 免费档 CC BY 4.0（可商用但需署名）；付费档 Private license，无署名要求 |

### 3.2.2 绑骨 + 动作

| 服务 | 绑骨单价（查证） | 动作单价（查证） | 24 角色 8 段动作 | 备注 |
| --- | --- | --- | --- | --- |
| Tripo Auto Rig | **¥1.75/件**（25 credits，1 credit=¥0.07） | Animation Retarget **¥0.70/段**，单次最多 5 段 | 24×(1.75+8×0.70)=**¥176.40** | `rig-check` 免费；v3.0 只有 11 个 biped 预设（idle/walk/run/slash/shoot/hurt/fall/turn/jump/climb/dive），**没有 death/victory/skill**；v1.0 有 90+ 预设（含 defeat/victory/cast_a_spell），但绑定质量较旧 |
| Meshy Rigging | **5 credits/件**（第三方实测；官方文档未列单价；另有资料称 2 credits/次，存在口径差异） | **3 credits/段**（第三方实测）；walk/run 随绑骨附送 | 24×(5+6×3)=552 credits ≈ **US$7–14**（Pro 2¢/credit → Ultra 1.25¢/credit） | 有 600+ 动画库；免费档 CC BY 4.0，付费档 Private license |
| 混元绑骨蒙皮 | **10 积分 = ¥1.20/件**（ai3d，0.12 元/积分） | 绑骨时可带 **1 个** `MotionType`（48 个预设，含待机/走路/慢跑/奔跑/受击/受击倒地/蓄力攻击/后撤等） | 若要 8 段：24×8×¥1.20=**¥230.40** | 1 并发；输入 A/T Pose、无道具/披风；输出以 FBX 为例（以查询接口为准）；无 death/victory 对应预设 |
| 混元 TokenHub | **25 积分/次**（另见 TokenHub 价格页） | 动画重定向 **10 积分/段** | 按 TokenHub 积分单价折算 | 与 ai3d 是不同通道；1 积分单价在检索结果中有 0.12/0.1526 两种说法，需以控制台账单为准 |
| Mixamo | 免费 | 免费 | ¥0 | 需 Adobe ID；**中国国家代码账号不可用**；无 API；只能网页手动 |
| AccuRig | 免费 | 自带 ActorCore 动作库预览/套用 | ¥0 | 免费个人+商用；桌面 GUI；输出 FBX；无 API |
| Blender 自动权重 | 免费 | 手工/库 | ¥0 | 内置 Bone Heat 权重；重叠/松散几何容易失败（官方手册明确警告）；可脚本批处理 |

> Mixamo 的商用依据是 Adobe FAQ“个人、商业、非营利项目均可，无需版税”；社区普遍反馈不强制署名。以 Adobe 最新条款为准。

> **重要差异**：Tripo 的 8 段动作需要“v3.0 新骨架”才有 idle/walk/run/slash/hurt 等；death/victory/skill 在 v3.0 缺失。要么用 v1.0 旧骨架（质量下降），要么用 Meshy 600+ 库，要么自己补 3 段。混元的 48 个 `MotionType` 也没有“胜利/死亡”语义，需要挑近似（受击倒地、沮丧、街舞/扭扭舞）或手 K。

> **Meshy 总量**：若生成 + 绑骨 + 8 段动作都在 Meshy 做，24 角色约 24×(30+5+24)=**1,416 credits**，需要 2 个月 Pro（US$40）或 1 个月 Ultra（US$100）。

### 3.2.3 Blender 里可用的自动权重方案

| 方案 | 价格 | 适用 | 限制 |
| --- | --- | --- | --- |
| `Armature Deform → With Automatic Weights`（Bone Heat） | 免费 | 单一人形网格、A/T Pose、无重叠 | 官方手册明确说“重叠/复杂骨架会变形不理想”；松散甲片、披风、非流形网格容易失败 |
| `With Envelope Weights` | 免费 | 快速兜底、硬表面 | 权重按骨骼包络算，弯曲生硬；改包络后要重新绑定 |
| `Data Transfer`（顶点组权重传递） | 免费 | **黏土版复用国风版权重**、同拓扑换装 | 要求源/目标拓扑接近；拓扑不同会错位 |
| `Rigify` | 免费 | 手工路线、需要 IK/FK 控制 | 生成的是控制骨架，不是游戏用 18/25 骨；仍需手工收敛权重 |
| `Auto-Rig Pro` | 付费（价格本次未核实） | 比内置更好的重定向/权重 | 商业插件；Q 版短肢仍需手工修 |
| `Voxel Heat Diffuse Skinning` 类插件 | 付费（价格本次未核实） | 重叠/松散几何、内置 Bone Heat 失败时 | 第三方插件；结果仍需目检 |

批量做法：用 `bpy` 脚本对 24 个 GLB 依次执行“建骨架 → 自动权重 → Limit Total 4 → Normalize All → 导出”，把失败清单单独输出；失败的角色再进手工档。

## 3.3 推荐生产流程（可批量）

### 步骤 1：A-pose 参考图（24 张）

- 用现有 `design-demos/pieces` 的概念图做图生图，提示词固定“A-pose、双臂 40°、掌心朝下、双脚与肩同宽、无底座、武器单独一张、披风在身后不贴手臂”。
- 参考图统一 1024²、纯色背景、角色占高 ≥80%；正面/侧面/背面三张。
- 成本：图像 API 近乎忽略；美术修图按 ¥30–100/张估算（【估算】）。

### 步骤 2：生成 A-pose 网格（24 件）

- 首选 Tripo 多视图（`/generation/multiview-to-model`，标准贴图 ¥2.10/件）；混元作备选（¥6.00/件，但风格更“雕塑感”）。
- 统一后处理（沿用 `tools/piecepipe/api_tripo.py` 的 `normalize_piece`）：朝上、去底座、156 高、水平居中、脚底 y=0、面数 ≤30k、保留 UV/贴图。
- 产出门槛：`qa_piece_v3.py` 通过；正面/侧面/背面 A-pose 目检通过。

### 步骤 3：自动绑骨（24 件）

- **Tripo Auto Rig v3.0**：先 `rig-check`（免费），再 `POST /animations/rig`：
  - `input`: 上一步 `task_id` 或 `file_token`
  - `model`: `v3.0-20260909`
  - `rig_type`: `biped`
  - `spec`: **`unity`**（骨名与 Godot Profile 最接近；也可 `mixamo`，但会带 `mixamorig:` 前缀）
  - `out_format`: `glb`
- 混元作备选，但**必须先把武器/披风/裙摆从身体上分离**，否则它的文档明确说会失败。
- Meshy 作第二备选，`skeleton_template=unity_humanoid`，`include_fingers=false`（Q 版连指手不需要手指），并确认输出单位（米）后归一化到 156。

### 步骤 4：动作

- Tripo retarget：`preset:idle`、`preset:walk`、`preset:run`、`preset:slash`（≈attack）、`preset:hurt`（≈hit）、`preset:fall`（≈death）；`animate_in_place=true`。`preset:turn` 可留作备用。
- 剩下 `skill` / `victory` 两段：
  1. 用 v1.0 骨架的 `preset:biped:cast_a_spell` / `victory_celebration`（质量旧）；
  2. 用 Meshy 600+ 库挑近似；
  3. 自己 K 2 段（每段 2–4 小时，一套共用）。推荐 3，因为共享骨架只需要做一套；`death` 若对 `fall` 不满意，再加 1 段手 K。
- 输出统一为 8 段同名 clip；`walk/run` 原地；`attack` 第 8 帧打事件。

### 步骤 5：Godot 接入

- 24 个角色共用 `res://assets/anim/piece_humanoid.res`；每个角色场景只保留自己的 `Skeleton3D` + `Body` + `AnimationPlayer`。
- 按 2.5.4 导入；BoneMap 用 `SkeletonProfileHumanoid`。
- 替换 `Arena.gd` 里 `PieceAnim` 的调用点：`idle` 交给 AnimationPlayer；走棋/吃子/受击改为 `travel("walk")` / `travel("attack")` 等；棋盘位移仍由现有 tween 负责。
- 先保留 `PieceAnim` 作为降级路径（骨骼失败时一键回退），不要一次删掉。

## 3.4 24 角色成本三档

### 成本口径

- 24 = 12 职业 × 2 系列。
- API 价格见 3.2（【查证】）；人力单价按 **¥100–200/小时**（国内中级 3D/TA，【估算】）；国际外包按 **US$25–50/小时**。
- 不含：硬件、电费、软件订阅、税费；不含“重做贴图”的大改（单独列风险）。
- 所有工时都是**估算**，不是报价；实际以试点实测为准。

| 档 | 假设 | 人力工时 | API 费用 | 合计（人民币） |
| --- | --- | --- | --- | --- |
| A 全自动 + 少量修权重 | 70–80% 可直接用，20–30% 修 1–2h | 57–65h | ¥193–250 | **¥6,000–13,300** |
| B 自动 + 每角色修权重 | 全部要修，平均 2h/角色 | 96–104h | ¥193–250 | **¥9,800–21,100** |
| C 全部手工绑定 | 自建 6h/角色，或外包 | 168h（自建） | ¥50–202 | **¥21,000–46,600**（自建） |
| C 全部手工绑定 | 外包 ¥300–800/角色 | 24h 接入 | ¥50–202 | **¥13,600–37,000**（外包） |

> 表中 API 费用按 Tripo 路线（生成 + 绑骨 + 8 段 retarget）估算；Meshy/混元路线见 3.2.2，金额量级相近或略高。

### 档 A：全自动绑定 + 少量人工修权重

假设：70–80% 角色自动绑骨可直接用（≤0.5h 检查），20–30% 需要 1–2h 修权重；不做重拓扑。

| 项目 | 金额/工时 |
| --- | --- |
| 生成 API（Tripo，含重试） | ¥50–71 |
| 绑骨 + 动作 retarget API（按 8 段上限估） | ¥176（实际 6 段自动 + 2 段手 K ≈ ¥143） |
| 小计 API | **¥193–250** |
| 试点 3 个角色（含 A-pose 图、绑骨、导入、验收） | 12h |
| 24 个批量导入 + QA | 12h |
| 失败角色修权重（25%×1.5h） | 9h |
| Godot AnimationTree/替换 PieceAnim/回归 | 16h |
| 动画补 2 段（skill/victory；death 用 fall 近似） | 8–16h |
| 人力合计 | **57–65h → ¥5,700–13,000** |
| **合计** | **约 ¥6,000–13,300** |

### 档 B：自动绑定 + 每个角色手工修权重

假设：自动绑骨全部要修，平均 2h/角色；不做重拓扑。

| 项目 | 金额/工时 |
| --- | --- |
| API | ¥193–250 |
| 试点 + 批量导入 + QA | 24h |
| 24 角色修权重（2h/个） | 48h |
| Godot 接入 + 回归 | 16h |
| 动画补 2 段（skill/victory） | 8–16h |
| 人力合计 | **96–104h → ¥9,600–20,800** |
| **合计** | **约 ¥9,800–21,100** |

### 档 C：全部手工绑定

假设：不依赖自动绑骨；每个角色 6h（含分件、权重、45° 弯曲测试），不做重拓扑；或外包。

| 路线 | 金额/工时 |
| --- | --- |
| 生成 API（可复用档 A 的 A-pose 网格） | ¥50–202 |
| 自建：24×6h + 接入 24h | 168h → ¥16,800–33,600 |
| 外包：24×¥300–800 + 接入 24h | ¥7,200–19,200 + ¥2,400–4,800 = **¥9,600–24,000** |
| 动画：一套 8 段手工 K | 40–64h → ¥4,000–12,800（或外包 US$150–200/段 ×8 = US$1,200–1,600） |
| **合计（自建）** | **约 ¥21,000–46,600** |
| **合计（外包）** | **约 ¥13,600–37,000** |

> 三档都不含“重拓扑/重贴图”。如果 AI 三角网格弯曲塌陷严重，需加 Tripo Retopology ¥2.45–2.80×24 ≈ ¥59–67（便宜），但重拓扑后 UV/贴图可能要重做，这才是大成本（见 3.6）。

### 成本杠杆

- **只做 12 个国风**：API 与人力约减半（档 A ¥3,000–6,500；档 B ¥5,000–10,500；档 C ¥7,000–18,500）。
- **黏土复用国风底模**：同职业若拓扑一致，用 Blender `Data Transfer` 传权重，可省 30–50% 绑定工时；若拓扑不同则省不了。
- **只让当前行动棋子播动画**：GPU/CPU 成本降一个量级，不需要为 24 个都做高精度 LOD。
- **贴图降到 1024²**：显存从 ~4.8GB 降到 ~300MB；512² 约 75MB；60px 棋盘完全够用。

## 3.5 推荐路线

1. **先做 3 个试点，不要 24 个一起上**：剑客（长袍/披风/持剑）、机关（硬表面/无脸）、黏土骑士（短肢/大头）。这三个覆盖了最容易失败的三类。
2. 试点流程：A-pose 图 → Tripo 多视图生成 → `rig-check` → Auto Rig（`spec=unity`）→ 8 段 retarget → Godot BoneMap → 60px 截图 + 45° 弯曲测试。
3. **门槛**：
   - 3 个里 ≥2 个自动绑骨可用、每个修权重 ≤1h → 走档 A，批量 24。
   - 3 个里只有 1 个可用 → 走档 B，逐角色修。
   - 3 个全部失败 → 不要继续；退回 `PieceAnim` 整体动效，或只做 12 个国风手工绑定（档 C）。
4. 批量时**一套骨架 + 一套动画库**；24 个角色只换 mesh 与贴图，不复制动画。
5. 先在 60px 棋盘验收，再决定要不要 25 骨/披风摆动；不要先做特写级资产再缩到棋盘。

**为什么推荐 Tripo 而不是混元**：
- Tripo 绑骨输出 GLB、骨名可选 `unity`（与 Godot Profile 接近）、retarget 便宜（¥0.70/段）、有 `rig-check` 免费预检、API 异步可批量。
- 混元更便宜（绑骨 ¥1.20），但对输入最挑剔（禁武器/披风/松散衣物），而本项目恰好是“武器+披风+裙摆”重灾区；混元输出以 FBX 为例，多一道转换。
- Meshy 动画库最全（600+），但订阅制 + 单位/骨名要额外核对，适合作为 Tripo 动作不够时的补充。

## 3.6 最大风险点（按影响排序）

| 风险 | 证据/原因 | 影响 | 缓解 |
| --- | --- | --- | --- |
| **自动绑骨在 Q 版短肢/大头/粘连道具上失败** | 混元文档明确禁武器/披风/松散衣物；Mixamo FAQ 说道具/大头发/大衣服可能失败；现有网格剑与手/身体粘连 | 高：整批返工 | 先 3 个试点；A-pose 重生成；武器/披风分件；用 `rig-check` 预检 |
| **AI 三角网格没有关节环线，弯曲塌陷** | 24 个 GLB 均为三角汤，无环线 | 高：动作难看 | 自动重拓扑（¥2.45–2.80/件）或限制弯曲 ≤45°；或只做整体动效 |
| **A-pose 重生成后风格/贴图不一致** | 现有 24 个是展示姿态，重生成必然改轮廓/纹理 | 高：24 个风格漂移 | 固定参考图/提示词/模型版本；先出 3 个对比；保留旧静态版做棋盘降级 |
| **贴图重做/包体** | 当前 3×4096²×24 解码后约 4.8GB 显存、GLB 包体约 0.4–0.7GB | 中高：移动端包体/显存 | 统一降到 1024²（显存约 300MB）；只给特写用 2048²；图集合并 |
| **Godot 重定向骨名/rest pose 不匹配** | Tripo/Meshy 骨名带前缀或单位不同；Godot 4.3 BoneMap 的 Humanoid Profile 有 17 根必需骨 | 中：导入报错/扭转 | 统一 `spec=unity`；Blender 里 Apply Scale；BoneMap 全绿再往下 |
| **Mixamo 不可用** | Adobe FAQ：中国大陆国家代码账号不可用 | 中：少一条免费路线 | 不用 Mixamo；用 Tripo/Meshy/AccuRig |
| **授权/商用条款** | Tripo 免费档 CC BY 4.0 非商用；Meshy 免费档需署名；混元条款需商务确认 | 中：上线合规 | 只用付费档；保留账单/授权截图；企业协议 |
| **60px 下收益有限** | 棋盘单格 60px，骨骼动画的细节几乎看不见 | 中：ROI 低 | 先做“当前行动棋子 + 特写”两档；其余静态 |
| **24 个蒙皮同屏性能** | 30k tri ×24 + 蒙皮 + 4K 贴图 | 中：移动端掉帧 | 只激活 1 个 AnimationTree；LOD；贴图降级；静态棋子合批 |

---

# 附录 · 价格来源与查询日期

> 查询日期均为 **2026-12-06**（页面标注的更新时间另行注明）。【查证】= 官方/可核对页面；【市场报价】= 第三方市场页面，非正式报价；【估算】= 本文假设。

| 事项 | 价格/结论 | 来源 | 性质 |
| --- | --- | --- | --- |
| Tripo 图生 3D（多视图 + 标准贴图） | ¥2.10/件 | https://developers.tripo3d.com/en/pricing | 【查证】 |
| Tripo Auto Rig | ¥1.75/件（25 credits，1 credit=¥0.07） | https://developers.tripo3d.com/en/pricing ；https://developers.tripo3d.com/en/docs/animations-rig | 【查证】 |
| Tripo Animation Retarget | ¥0.70/段，单次最多 5 段 | https://developers.tripo3d.com/en/docs/animations-retarget | 【查证】 |
| Tripo 绑定预设 | v3.0 biped 仅 11 个；v1.0 有 90+ | https://developers.tripo3d.com/en/docs/animations-retarget | 【查证】 |
| Tripo 商用 | 免费档 CC BY 4.0 非商用；付费档含商用 | https://tripo3ds.com/ （定价页摘要）；官方条款 https://www.tripo3d.com/terms | 【查证/摘要】 |
| 混元 ai3d 积分单价 | 0.12 元/积分（后付费）；资源包 0.09–0.10 | https://cloud.tencent.com/document/product/1804/123461 （页面更新 2026-07-24） | 【查证】 |
| 混元专业版生成 | Normal 20 + 多视图 10 + PBR 10 + 面数 10 = 50 积分 = ¥6.00 | 同上 | 【查证】 |
| 混元绑骨蒙皮 | 10 积分 = ¥1.20/件 | 同上 | 【查证】 |
| 混元绑骨输入限制 | A/T Pose；禁武器/坐骑/翅膀；避免松散衣物/配饰/复杂发型；≤60MB；1 并发 | https://cloud.tencent.com/document/api/1804/131618 | 【查证】 |
| 混元 48 个 MotionType | 含待机/走路/慢跑/奔跑/受击/受击倒地/蓄力攻击/后撤等；无 victory/death 语义 | 同上 | 【查证】 |
| 混元 TokenHub 绑骨/重定向 | 自动绑骨 25 积分/次；动画重定向 10 积分/段 | https://cloud.tencent.com/document/product/1823/130055 ；https://cloud.tencent.com/document/product/1823/137779 | 【查证/摘要】 |
| TokenHub 积分单价 | 检索结果出现 0.12 与 0.1526 两种说法 | 同上页面/搜索摘要 | 【未定】需以账单为准 |
| Meshy 定价 | Pro US$20/月 1,000 credits；Ultra US$100/月 8,000 | https://meshy.cn/pricing ；https://ludo.ai/compare/best-ai-3d-model-generators （2026） | 【市场报价】 |
| Meshy 绑骨/动画 credits | 绑骨 5 credits；动画 3 credits/段（官方文档未列单价；另有资料称 2 credits/次） | https://afk.ai/auto-rigging-api-pricing （2026） | 【市场报价】 |
| Meshy 绑骨 API | 支持 humanoid/quadruped；`skeleton_template` 含 unity_humanoid/mixamo/blender_rigify_basic_human；正面朝 +Z；≤380k tri | https://docs.meshy.ai/zh/api/rigging-and-animation | 【查证】 |
| Meshy 商用 | 免费档 CC BY 4.0；付费档 Private license | https://meshy.cn/features/ai-animation-generator ；https://www.taichi-graphics.com/meshy/features/ai-auto-rigging | 【查证/摘要】 |
| Mixamo | 免费、可商用、无需署名；**中国国家代码账号不可用**；道具/大衣服/大头发可能失败 | https://helpx.adobe.com/hk_zh/creative-cloud/faq/mixamo-faq.html | 【查证】 |
| AccuRig | 免费、个人+商用；支持 A/T Pose、多 mesh；桌面 GUI | https://actorcore.reallusion.com/learn-and-support/faq/accurig | 【查证】 |
| Blender 自动权重 | 内置 Bone Heat；重叠/复杂骨架容易变形不理想 | https://docs.blender.org/manual/en/latest/animation/armatures/skinning/parenting.html | 【查证】 |
| Godot 骨架重定向 | SkeletonProfileHumanoid + BoneMap；17 根必需骨 | https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html | 【查证】 |
| Godot Humanoid 骨名 | Root/Hips/Spine/Chest/Neck/Head/LeftUpperArm… | https://docs.godotengine.org/en/stable/classes/class_skeletonprofilehumanoid.html | 【查证】 |
| Godot FBX 支持 | 4.3+ 用 ufbx 导入 FBX | https://docs.godotengine.org/zh-cn/4.x/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html | 【查证】 |
| 国内绑骨外包 | 猪八戒：¥100–500/次；淘宝：¥10–300（低端） | https://m.zbj.com/fw/yxdzsj/ ；https://www.taobao.com/list/product/3dmax%E7%BB%91%E5%AE%9A.htm | 【市场报价】 |
| 海外绑骨外包 | 绑骨 add-on US$500–2,500；Upwork 高级绑骨项目 US$4,000–6,500 | https://framesixty.com/3d-character-modeling-services/ ；https://www.upwork.com/hire/video-game-character-designers/ | 【市场报价】 |
| 海外动画外包 | 单段 3D 动画约 US$150–200 | https://www.gamedevoutsourcing.com/best/character-animation-studios | 【市场报价】 |
| 人力工时 | ¥100–200/小时（国内中级）；US$25–50/小时（海外） | 本文假设 | 【估算】 |
| 汇率 | 1 USD ≈ 7.1 CNY | 本文假设 | 【估算】 |
| 自动绑骨失败率 | **查不到公开的 Q 版/短肢失败率** | — | 【查不到】必须试点实测 |
| 混元绑骨输出骨名规范 | 文档未列出骨骼命名/层级 | — | 【查不到】需实测 |
| Meshy 官方每操作 credits | 官方文档未列单价（只列任务对象） | — | 【查不到】以账户扣费为准 |
| Hy3D 3.6 积分调整 | 检索到“2026-12-08 起调整”的第三方消息，未核实新价 | 第三方资讯 | 【未核实】按现价估算 |

---

## 附：一句话回答“生成服务是不是只出静态网格”

- **生成接口**：是，只出带贴图网格（本项目 24 个 GLB 已证实 `skins=0`）。
- **平台能力**：不是。Tripo/Meshy/混元都能通过**第二次付费调用**直接返回带骨骼模型；Tripo/Meshy 还能顺带套动作库。
- **但要直接用在本项目**：仍必须先解决 A-pose、武器/披风分件、三角网格无环线三件事；否则“自动绑骨成功”不等于“能看”。
