# 棋子 3D 生产路线评估（2026-12-01）

目标：给国风 12 职业 + 黏土 Q 版 12 职业提供可批量、可复现的“真 3D”来源，满足 60px 棋盘可辨识、外观贴近概念图，禁用旧 PieceRig 换皮。

## 结论先行

**选定路线 2：本机 Hunyuan3D 2.1 图生形体 + 现有多视角投影着色器。**

- 已在 RTX 3060 Ti 8G / 16G RAM 跑通，单角色约 130-136 秒（含加载约 230 秒），零 API 成本。
- 同一套概念图输入下，Hunyuan3D 的网格完整度、底座、裙摆/披帛连续性明显优于此前 TripoSR 结果。
- 付费云（路线 1）保留为“个别角色反复不达标”时的单点兜底，不进入常规批量。
- 路线 3（底模 + 手工配件）质量上限最高，但成本/周期与当前阶段不匹配，暂不采用。

## 路线 1：付费图生 3D 云服务

| 服务 | 计费 | 单角色成本 | 24 角色量级 | 备注 |
| --- | --- | --- | --- | --- |
| Tripo H3.1 图生 3D | 20 credits 无贴图 / 30 credits 标准贴图，1 credit=¥0.07 | ¥1.40 / ¥2.10 | ¥34-51 | 另有 Auto Rig 25 credits=¥1.75 |
| Tripo H3.5 图生 3D | 30 / 40 credits | ¥2.10 / ¥2.80 | ¥50-67 | 预览定价，几何/贴图质量更高 |
| Meshy 7.1 图生 3D | 20-25 credits/次，Pro $20/月含 1000 credits | 约 $0.40-0.50 | 单月额度内可覆盖 | 需订阅 |
| Hyper3D Rodin | 直购 $1.5/credit；Creator $30/月 | 中低档可免费预览、确认才扣费 | $30/月约 60 个模型 | 按结果付费，试错友好 |
| 腾讯混元生 3D | 1.8 元/个；专业版 2.4 元/个 | ¥1.8-2.4 | ¥43-58 | 国内直连、无需外币 |

- 周期：单模型 1-3 分钟；24 个角色含排队/重试约 1-2 天；若加自动绑骨与动作重定向再加 1-2 天。
- 相似度：当前商业模型对“单张 Q 版正面图”的还原最好，尤其 Rodin/Tripo H3.5 的轮廓与贴图；但风格一致性仍需逐角色人工挑选，且多视角信息不足时背面会自由发挥。
- 阻塞：本机未配置任何一家的 API Key；需要账号与支付，无法在当前自主流程里直接落地。

## 路线 2：本机开源模型（已落地）

| 模型 | 8G 显存可行性 | 实测 | 结论 |
| --- | --- | --- | --- |
| TripoSR | 可行 | 已产出 24 角色 | 有悬空碎块、裙摆毛边、底座扫描噪声，60px 可辨但近看脏 |
| Hunyuan3D 2.1（WinPortable） | 可行（shape-only，mmgp profile 5） | 剑客 + 四返工角色全部跑通 | 形体完整、底座干净，当前最优本机方案 |
| Stable Fast 3D | 显存 7G 级可跑 | 未跑：权重需 HF 授权 + VS Build Tools | 备用，不是必需 |
| TRELLIS / TRELLIS.2 | 需 16G / 24G 显存 | 不可行 | 排除 |

- 成本：0 元 API 费用，仅电费；一次性环境约 8GB 权重。
- 周期：批量脚本一次加载、连续生成；单角色 130-136 秒，24 个角色约 1 小时（含人工验收）。
- 相似度：正面与 3/4 视角贴近概念图，背面依赖色带兜底；配合现有投影着色器后，60px 下的辨识度已通过整盘截图验证。
- 已知问题：约 5% 角色会出现朝向翻转或多余薄壳，需要按角色检查一次；翻转用 trimesh 烘焙到顶点解决，薄壳靠 alpha 裁切与减面清理。

## 路线 3：Q 版人体底模 + 12 套配件换装

- 现成底模：CGTrader / TurboSquid 的 rigged chibi base 约 $2-25，可直接买。
- 12 套国风头饰/武器/服装：现成资产无法覆盖“同一角色设定图”的独占造型，必须手工雕或找外包。
- 成本：风格化角色建模外包约 $1,500-5,000/角色，12 个角色约 $18,000-60,000；仅配件也要数千美元。
- 周期：单角色 2-8 周，12 套并行至少 6-10 周（含返修）。
- 相似度：理论上最高，且天然支持换装/绑骨/动作复用；但对本项目当前“先让 24 枚棋子上棋盘”的阶段来说，成本和周期都不可接受。

## 拍板与后续

1. 常规批量：本机 Hunyuan3D 2.1 生成形体 → 减面至约 24k → 投影着色器 → 60px 自验 → 入棋盘。
2. 单点兜底：某角色连续两版仍不达标时，用 Tripo H3.5 图生 3D（约 ¥2.8/次）生成一版对比，达标才替换。
3. 路线 3 仅作为“未来要真正做骨骼动画与换装”时的中长期方案，不在本轮执行。

## 本轮返工验收（2026-12-01）

| 角色 | 处理 | 结果 |
| --- | --- | --- |
| jiguan | Hunyuan3D 重生成 | 青铜兽面头盔下身体/四肢完整，不再“黑壳吞头”，通过 |
| nvjiang | Hunyuan3D 重生成 + 烘焙 180° | 红甲、面部、枪缨、裙摆清晰，通过 |
| yueshi | Hunyuan3D 重生成 | 面部、琵琶、披帛、裙摆分离清楚，通过 |
| clay_dragoon | Hunyuan3D 重生成 + 烘焙 90° | Q 版比例、头盔、红甲、长剑完整，不再瘦长竹签，通过 |

旧文件已备份到 `_asset_backup/*_clean_old.glb.bak`；临时 `*_hy3d_clean`、`*_rot*`、`*_flipnorm` 已清理。

## 证据图

- 四角色新版单体贴图：`.screenshots/final_jiguan.png`、`final_nvjiang.png`、`final_yueshi.png`、`final_clay_dragoon.png`
- 四角色 60px 三倍放大：`.screenshots/rework_four_60px_3x.png`
- Hunyuan vs TripoSR 对比：`.screenshots/hy3d_vs_triposr.png`
- Arena 国风/黏土整盘：`.screenshots/arena_guofeng_final.png`、`.screenshots/arena_clay_final.png`
- Arena 特写：`.screenshots/arena_guofeng_close2.png`、`.screenshots/arena_clay_close2.png`

## Sources

- Tripo 开发者定价：https://developers.tripo3d.com/en/pricing
- Tripo H3.1 模型页：https://developers.tripo3d.com/zh/models/v3-1
- Meshy 定价：https://docs.meshy.ai/zh/webapp/pricing
- Hyper3D Rodin 定价：https://hyper3d.ai/pricing
- 腾讯混元生 3D 计费：https://cloud.tencent.com.cn/document/product/1804/123461
- 腾讯云混元生 3D 计费概述：https://cloud.tencent.com/document/product/1759/127342
- TRELLIS 显存要求：https://otoy.studio/guides/run-trellis-without-a-gpu
- Hunyuan3D / TRELLIS / TripoSR 显存对比：https://triposr.org/blog/free-image-to-3d
- Chibi 底模价格示例：https://www.cgtrader.com/3d-models/character/other/anime-chibi-base
- 风格化角色建模外包报价：https://framesixty.com/3d-character-modeling-services/
