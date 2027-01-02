# Vault Heist（VISE Luau）

[English](README.en.md) | [更新日志](CHANGELOG.md)

解除原版“必须等运钞车到达特定银行才能抢金库”的限制，开放全图 **18 个实机验证可进可抢的真金库**（17 家银行 + 1 家 `Jewelry Store (nm01b)` 珠宝店）。

## 核心特性

- **全图金库直接触发**：靠近任意金库门自动在门洞正中弹出原生 `[F] 切割金库` / `[F] CUT VAULT` 提示，门已开时自动隐藏。
- **原生焊枪切割小游戏**：触发切割时自动在金库门洞精准对齐一个全隐形缩放集装箱（`0.40x` 缩放 + 动态 MLO 房间绑定 + 4 秒超时换位重试），直接唤出原版切割动画、火花与音效；切完瞬间自动清理隐形实体并打开金库门。
  - 默认 `"container_cut"` 模式使用原版集装箱切割交互，需主线已解锁切割工具（Cut-Off Tool）；未解锁时会显示原版灰色 `REQUIRES CUT-OFF TOOL` 提示。若使用未解锁工具的早期存档，可在 `config.luau` 将 `minigame.mode` 手动改为 `"native_tug"`（原版连按 `R` 小游戏，无需工具）。
- **金库门全程锁死防回弹**：钻开后门自动甩开并锁死在全开状态，逃脱与推撞均不会自己关上。
- **10 ~ 30 秒随机延迟原生警报**：全图非原生银行均通过真实原生抢劫点接口拉响银行警报与通缉星。
- **100% 原生 `[F] 带标记的钞票`（支持随机 / 按游戏时间变化）**：
  - 原生银行（`sb31`、`ss29`、`sb47_2`）保留原版战利品，仅在已拿空时补满；
  - 其余 14 家银行通过引擎原生 Prop State 自动在金库银色推车上刷出零穿模原生 `[F]` 钞票，默认按游戏内时间（4 个营业时段）加权随机分档（`sparse` 原生极少 / `low` 43~46 捆 / `medium` 49~57 捆 / `high` 64~67 捆，同金库防连续重复堆叠形状），且支持**抢劫后游戏内 1 天逐渐恢复**（空车 → 原生极少 → 低档 → 中档 → 满血）；
  - `Jewelry Store (nm01b)` 在金库西南角动态刷出银色推车并填充原生 `[F]` 钞票。
- **纯净原生画面**：已完全移除调试 UI 与多余热键干扰；所有地图钉住实体与临时实体均自动清理释放防崩溃。

## 已测试环境

- **Runner**：`Suspect-Native v3.2.2`
- **VISE**：`v1.2.2`（Native Profile `1.0.2.1`）

## 安装方式

不同 Runner 的 VISE 安装目录并不相同（**并非都位于 `native/` 下**）。下载 Release 压缩包后，直接将里面的 `packages/` 文件夹解压到 **VISE 根目录**（即包含 `vise_core.dll`、`vise.ini`、`plugins/`、`scripts/` 的目录）即可，最终路径为：

```text
<VISE目录>/packages/open_all_vaults/
```

常见 Runner 的 VISE 根目录位置参考（完整列表见 [VISE 官方安装说明](https://github.com/letilav0/VISE#install-30-seconds)）：
- **Suspect-Native**：`<runner>/native/native/packages/open_all_vaults/`
- **VODKA / Tequila / ReVIctory / VIctory / Vesper / LARPSLOP 等**：runner 可执行文件同级目录下的 `packages/open_all_vaults/`
- **Aura / LarpCity / CNF-Larp / DILIH / Jaxe / Sousa / MiniXS**：`engine/` 或 `bin/`（runner 可执行文件同级）下的 `packages/open_all_vaults/`
- **Kelvaroq / Coroq**：独立解压的 `VISE-Kelvaroq` 目录下的 `packages/open_all_vaults/`

## 常见问题排查

- **找不到 `packages/` 文件夹 / 自己新建后无效果**：`packages/` 属于 **VISE（`v1.2+`）**，不是游戏本体目录。请先确认已安装并正常运行 **VISE `v1.2.2+`**，再把压缩包内的 `packages/` 解压到包含 `vise_core.dll`、`vise.ini` 与 `scripts/` 的 **VISE 根目录**，确保最终路径为 `<VISE目录>/packages/open_all_vaults/vise.mod.json`（避免多套一层 `packages/packages/`）。
- **按 `[F] 切割金库` 后提示 `REQUIRES CUT-OFF TOOL`**：说明当前存档尚未解锁原版切割工具（需推进主线解锁）。想在无工具存档中抢金库，可在 `scripts/lib/config.luau` 将 `mode = "container_cut"` 改为 `mode = "native_tug"`。
- **提示 `切割启动失败（请查日志）` / `CUT FAILED (CHECK VISE.LOG)`**：请确认 VISE 版本为 `v1.2.2+`，并查看 `vise.log` 中带 `[open_all_vaults] ERROR:` 的具体报错。

## 目录结构

```text
open_all_vaults/
├── vise.mod.json                 # VISE 单目录包清单 (v1.2.1)
├── LICENSE                       # MIT 开源协议
├── README.md                     # 中文文档
├── README.en.md                  # English documentation
├── CHANGELOG.md                  # 中文更新日志
├── CHANGELOG.en.md               # English changelog
└── scripts/
    ├── main.luau                 # 主状态机、原生小游戏、延时警报与原生推车刷钱
    └── lib/
        ├── config.luau           # 键位自定义、冷却、警报延迟与模型配置
        ├── vault_catalog.luau    # 18 个实机验证金库精确门坐标
        └── prompt_helpers.luau   # 原生世界交互提示封装
```

## 按键与自定义配置（`scripts/lib/config.luau`）

| 配置项 / 按键 | 默认值 | 说明 |
| :--- | :---: | :--- |
| `[F]`（原生提示）/ `key_interact` | `F` / `"U"` | 触发钻门、拿取原生带标记钞票 |
| `minigame.mode` | `"container_cut"` | 小游戏模式：`"container_cut"`（原生隐形焊枪切割）/ `"native_tug"`（原版连按 `R`）/ `"thermal_bar"`（简易进度条） |
| `prompt_language` | `"auto"` | 世界按键提示语言：`"auto"`（每次加载/读档时自动检测游戏语言）/ `"zh"`（中文）/ `"en"`（英文），文案可在 `prompts` 中自定义 |
| `debug_logging` | `false` | 诊断日志开关：默认关闭，避免向 `vise.log` 写入多余调试日志；仅排查问题时设为 `true` |
| **`key_abort`（可自定义重置键）** | `"P"` | 取消当前钻门，或重置状态并关闭附近金库门（可改成任意按键如 `"K"` / `"F9"`，设为 `nil` 可禁用） |
| `cooldown_seconds` | `5` | 单个金库冷却时间（秒） |
| `hooks.alarm_delay_min_sec` / `max_sec` | `10.0` / `30.0` | 钻开后警报随机延迟范围（秒） |
| `models.loot_variation.mode` | `"time_based"` | 钞票数量变化模式：`"time_based"`（按游戏内时间段加权随机，无时钟接口时自动回退纯随机）/ `"random"`（纯随机）/ `"fixed"`（固定 `fixed_tier`） |
| `models.loot_variation.allow_empty` / `allow_double_trolley` | `false` / `false` | 是否允许刷出空推车（0 捆）与实验性双推车（默认均关闭）；4 个营业时段权重可在 `time_schedule` 自定义 |
| `models.loot_variation.recovery` | `enabled = true`（`2880s`） | 抢劫后单金库恢复系统：被抢后按时间从 `0%` 逐步恢复至 `100%`（默认游戏内 1 天 = 48 分钟现实时间；睡觉跳过游戏时间按每小时 `+120s` 同步推进，进度持久化保存） |

## 开源协议与引用项目

- 本项目基于 [MIT License](LICENSE) 开源。
- **[VISE](https://github.com/letilav0/VISE)**（MIT License）：提供 Luau 脚本扩展运行时、原生桥接 API，以及本 Mod 引用的共享世界交互提示模块 `scripts/lib/prompt_helpers.luau`。
- **SixNG**：用于离线地图门洞法线、室内实例与脚本索引分析。
