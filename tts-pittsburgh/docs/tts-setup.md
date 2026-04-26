# TTS 部署指南

## 0. 准备

- Tabletop Simulator (Steam) v13+
- 一个图床：Steam Cloud / Imgur 直链 / 自家 OSS
- 文本编辑器（VSCode 推荐）

> TTS **不能**直接读你电脑里的本地图片给别人看；多人联机时所有美术资源
> 必须是公网可访问的 URL。

## 1. 文件落位

```bash
# Windows 默认存档目录
%USERPROFILE%\Documents\My Games\Tabletop Simulator\Saves\

# macOS
~/Library/Tabletop Simulator/Saves/
```

把 `tts-save/Pittsburgh-CityOfSteel.json` 复制到上面任一目录。
TTS 主菜单 → Games → Saves → 即可看到 "Pittsburgh: City of Steel"。

## 2. 替换美术资源 URL

存档 JSON 中所有 `"FaceURL"`, `"BackURL"`, `"ImageURL"` 都是占位符
`https://REPLACE-ME/...`。批量替换思路：

1. 把 `assets/` 里你做好的图全部上传到图床。
2. 用 VSCode 打开存档 JSON，Ctrl+H 全局替换：
   - `https://REPLACE-ME/board/main` → 你的主板图直链
   - `https://REPLACE-ME/cards/contracts/back` → 订单卡背
   - …
3. 保存。

或者跑脚本（需要 Python 3.8+）：
```bash
python tools/replace_urls.py tts-save/Pittsburgh-CityOfSteel.json url-map.json
```
`url-map.json` 是一份键值对（占位符 → 真实 URL）。

## 3. 加载脚本

存档 JSON 已经包含 `LuaScript` 字段；如果你修改了 `lua/*.lua` 想同步进存档：

```bash
python tools/inject_lua.py tts-save/Pittsburgh-CityOfSteel.json lua/
```
脚本会把 `lua/Global.lua` 注入到 `LuaScript`，并把按 GUID 命名的
`lua/<GUID>.lua` 注入对应对象。

或在 TTS 内手动：F2 打开脚本编辑器 → Global → 粘贴。

## 4. 第一次跑

1. 主持人在桌面找到红色"Start"按钮（GUID `aaa001`）。
2. 点一下，控制台 (~) 应当输出：
   ```
   [PGH] Setup begin (4 players)
   [PGH] Decks shuffled
   [PGH] Initial resources distributed
   [PGH] Era I, Round 1, Phase Income
   ```
3. 把每位玩家的颜色座位坐好（红/蓝/黄/黑）。
4. 当前阶段会以 XML UI 显示在屏幕顶部。

## 5. 常见问题

| 问题 | 排查 |
|------|------|
| 加载存档后牌堆是白色 | 图床 URL 失效 / 没替换占位符 |
| 工人放下没反应 | 检查 onObjectEnterZone 是否触发；Scripting Zone 是否覆盖动作位 |
| 阶段不推进 | 主持人板上的 PASS 按钮所有玩家都按了吗？ |
| Lua 报错 | 控制台 (~) 看堆栈；常见是 GUID 写错 |

## 6. 修改与扩展

- 改卡：编辑 `data/contracts.json` → 跑 `tools/regen_decks.py` → 重新加载存档
- 改地图：改 `data/neighborhoods.json` → 重做主板图 → `tools/regen_board.py`
- 加扩展：在 `data/` 里新建一个 `expansion-aliquippa/` 目录，按相同结构扔卡

## 7. 工具脚本（建议自行实现）

`tools/` 目录里建议补这些 Python 脚本（本仓库未必都已实现，是开发清单）：
- `replace_urls.py` — 批量替换占位符
- `inject_lua.py` — 把 Lua 文件塞回 TTS 存档
- `regen_decks.py` — 从 JSON 生成 TTS 牌堆对象
- `regen_board.py` — 把 neighborhoods.json 渲染成主板辅助层
- `validate.py` — 检查存档 JSON 与 data/ 一致性
