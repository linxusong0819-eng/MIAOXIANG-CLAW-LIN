# 匹兹堡：钢铁之城 (Pittsburgh: City of Steel)

一款基于匹兹堡 19 世纪末 — 20 世纪初工业崛起为主题的中重度策略桌游，专为
**Tabletop Simulator (TTS)** 设计。

- 玩家人数：2 – 4
- 时长：90 – 120 分钟
- 类型：工人放置 / 引擎构筑 / 网络铺设
- 难度：中重度

## 主题

玩家扮演 19 世纪末的匹兹堡工业大亨：开采煤炭、铁矿、石灰石；在莫农加希拉河、
阿勒格尼河两岸建造钢厂；用桥梁与铁路把"金三角"和河谷连成网；接订单、做政治献金、
赞助卡内基图书馆；在四个时代（贝塞麦、平炉、美国钢铁、转型）里争夺"钢铁之王"的称号。

## 仓库结构

```
tts-pittsburgh/
├── README.md                  本文件，总览
├── docs/
│   ├── rulebook.md            完整规则书（中文）
│   ├── components.md          所有组件清单与美术规格
│   ├── design-notes.md        设计思路、平衡、模块化拆解
│   └── tts-setup.md           如何把这套搬进 TTS（导入步骤、托管资源）
├── lua/                       TTS 内的 Lua 脚本（按对象拆分）
│   ├── Global.lua             全局：阶段机、回合控制、胜分计算
│   ├── MainBoard.lua          主板：snap points、地形信息、矿区产出
│   ├── PlayerBoard.lua        个人板：工人、产能、污染、金钱
│   ├── ContractDeck.lua       订单卡组：抽卡、判定、结算
│   ├── EventDeck.lua          时代事件
│   ├── TechDeck.lua           创新/科技
│   └── Util.lua               通用工具：洗牌、广播、提示
├── data/                      纯数据，规则与脚本共享
│   ├── neighborhoods.json     地图 24 个区域（hex/region）的元数据
│   ├── resources.json         资源种类、颜色、堆叠规则
│   ├── buildings.json         可建建筑（钢厂、焦炉、码头…）
│   ├── contracts.json         订单卡牌库
│   ├── events.json            时代事件牌
│   ├── tech.json              创新卡
│   └── scoring.json           计分项与权重
├── tts-save/
│   └── Pittsburgh-CityOfSteel.json   TTS 存档骨架（可直接放入
│                                     Documents/My Games/Tabletop Simulator/Saves）
└── assets/
    └── README.md              所有图片/模型的尺寸与命名规范
```

## 功能模块（一眼看清楚游戏每块在做什么）

| 模块 | 负责什么 | 实现位置 |
|------|----------|----------|
| 阶段机 | 4 个时代 × 4 个回合 × 5 个阶段（收入→行动→生产→市场→清理） | `lua/Global.lua` |
| 工人放置 | 17 个公共动作位 + 个人动作位 | `lua/MainBoard.lua` |
| 资源链 | 煤+铁+石灰石 → 钢；钢+订单 → $ + VP | `lua/PlayerBoard.lua` + `data/buildings.json` |
| 物流网络 | 河运（便宜慢、限三河）/ 铁路（贵快、需铺轨） | `lua/MainBoard.lua` |
| 桥梁系统 | 河面桥位，限定数量，允许跨河铺路 | `data/neighborhoods.json` |
| 污染 | 生产与移民推高污染，影响终局负分与事件触发 | `lua/Global.lua` |
| 订单系统 | 抽订单、保留 5 张、按需求交货结算 | `lua/ContractDeck.lua` |
| 时代事件 | 每个时代结束触发，影响下一个时代规则 | `lua/EventDeck.lua` |
| 创新/科技 | 永久能力，部分有一次性威力 | `lua/TechDeck.lua` |
| 计分 | 即时VP + 终局多数派 + 资源换分 | `lua/Global.lua`+`data/scoring.json` |
| UI / HUD | 当前阶段、活跃玩家、各项倒计时 | `lua/Global.lua`（XML UI） |

## 快速上手

1. 把 `tts-save/Pittsburgh-CityOfSteel.json` 复制到 TTS 存档目录。
2. 按 `docs/tts-setup.md` 把 `assets/` 中所有图替换为云端 URL（Steam Cloud /
   imgur 直链都行）。
3. TTS 里 Load → Pittsburgh: City of Steel。
4. 主持人按红色"开始游戏"按钮，脚本会自动洗牌、发放起始资源、推进阶段。

详细规则：见 [`docs/rulebook.md`](docs/rulebook.md)。
