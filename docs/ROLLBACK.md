# 回退到两个老工程

## 结论

- 老工程 **没有被修改**：
  - `G:\AI\app逆向\KnightChessGodot`
  - `G:\AI\KnightChessParty`
- 本轮所有复制、移动、改名、去重与验证都发生在 `G:\AI\GuiWeiJie`。
- 回退 = 不再使用 `G:\AI\GuiWeiJie`，直接打开任一老工程即可；老工程不需要做任何恢复操作。

## 老工程现状

| 工程 | 说明 |
|---|---|
| `KnightChessGodot` | 仍是原来的 Git 仓库与工作区；未提交改动保持原样 |
| `KnightChessParty` | 仍是非 Git 目录；文件未被移动/删除/覆盖 |

> 新工程是复制 + 重组，不是 in-place 改造；老工程可以视为只读备份。

## 如果只想临时对比

1. 关闭 `G:\AI\GuiWeiJie` 的编辑器/游戏进程。
2. 用 Godot 4.3 打开 `G:\AI\app逆向\KnightChessGodot\project.godot` 或
   `G:\AI\KnightChessParty\project.godot`。
3. 老工程的 `.godot` 缓存会在打开时自行生成，不影响源码。

## 新工程产出的可回退资产

- 原始资源仍在 `assets/shared/` 与 `assets/modes/party/`，没有覆盖老工程。
- 若需要把某个共享资源改回老工程版本，直接从老工程对应路径复制回新工程即可。
- 废弃资源统一进 `assets/.deprecated/`，不会直接删除。

## 存档与 user:// 说明

- 工程名已从「骑士飞行棋3 - Godot复刻」改为「归位·劫」，因此 **`user://` 根目录会变化**。
- 桌面端的主存档本来就落在可执行文件同级的 `saves/`：
  - 骑士飞行棋：沿用 `saves/` 根目录（`SaveStore.new()`，不改变老路径）。
  - 岔路决斗：使用 `saves/party/`，并会在首次读取时自动迁移旧版 `user://save_party.json`。
- 若老工程曾把内容包安装到旧 `user://content/`，新工程不会自动搬过去；把旧包复制到新工程的
  `content/`（或重新安装）即可。统一加载器同时接受 `guiweijie / leiyu / party` 三种 game 标识。

## 彻底移除新工程

确认不再需要后，删除整个目录即可：

```powershell
Remove-Item "G:\AI\GuiWeiJie" -Recurse -Force
```

老工程不受影响。
