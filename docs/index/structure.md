# 目录结构（自动生成）

> 生成时间：2026-12-07T08:32:36Z
>
> 重新生成：`python tools/refresh_index.py`。

| 目录 | 职责 | 文件 | 体积 |
|---|---|---:|---:|
| `src/main/` | 模式选择壳 | 1 | 8.1 KB |
| `src/modes/knight/` | 骑士飞行棋（雷域） | 15 | 1.5 MB |
| `src/modes/party/` | 岔路决斗 | 7 | 882.4 KB |
| `src/shared/` | 共享服务与棋子工具 | 7 | 137.2 KB |
| `assets/shared/` | 两模式共享的唯一资源副本 | 1400 | 1.72 GB |
| `assets/modes/party/` | 岔路决斗同名不同内容/专属资源 | 3 | 330.3 KB |
| `content/catalog/` | 按域内容包清单（增量更新） | 9 | 133.0 KB |
| `dist/content/` | 按域 zip 内容包（默认只打小域） | 7 | 86.0 MB |
| `docs/index/` | 自动索引 | 3 | 97.3 KB |
| `docs/verification/` | 各阶段无头跑局与导入日志 | 46 | 15.6 MB |
| `tools/` | 索引/内容包/验收脚本 | 99 | 87.4 MB |

## 规则

- 两模式共用的资源只放在 `assets/shared/`，任何模式都不得再复制一份。
- 同名但内容不同的资源放 `assets/modes/<mode>/`，禁止覆盖 shared。
- 新增/删除资源后运行 `python tools/refresh_index.py`，同步索引与内容包清单。
- 废弃资源移入 `assets/.deprecated/`，保留一个版本周期后再清理。

## 模式入口

```
main.tscn (Launcher)
├─ src/modes/knight/knight.tscn → Main.gd   （骑士飞行棋）
└─ src/modes/party/party.tscn   → Game.gd   （岔路决斗）
```