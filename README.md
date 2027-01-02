# Vault Heist

[English](README.en.md) | [更新日志](CHANGELOG.md)

解除原版“必须等运钞车到达特定银行才能抢金库”的限制，让全图 **18 处实机验证金库**（17 家银行 + 1 家珠宝店）随时可切、可进、可拿原生带标记钞票。

## 前置要求（无剧透）

> [!IMPORTANT]
> 本 Mod 直接复用游戏原生的切割与装包机制，因此依赖正常主线流程解锁的对应功能，无需额外前置任务脚本，也不会修改原版任务。

- **运行环境**：需要已安装并正常运行 **VISE `v1.2.2+`**（已实测 `Suspect-Native v3.2.2` + `VISE v1.2.2`）。
- **主线解锁要求（无剧透）**：
  - **切割工具（Cut-Off Tool）**：默认使用游戏原生焊枪切割交互（`minigame.mode = "container_cut"`），需要当前存档已通过正常主线进度解锁切割工具。若在前期尚未解锁前靠近金库触发切割，游戏会直接显示原版灰色提示 **`REQUIRES CUT-OFF TOOL`**，无法进入切割小游戏（属游戏原生限制，并非 Mod 故障）。
  - **原生装包拿钱**：金库推车上刷出的均为 100% 游戏原生 `[F] 带标记的钞票`。将钞票装袋带走需满足游戏原版背袋/装包条件（随正常主线进度自然解锁）。
- **前期存档临时替代方案**：如果尚未推进到解锁切割工具的进度，但想先体验开金库，可将 `scripts/lib/config.luau` 中的 `minigame.mode` 改为 `"thermal_bar"`（按住备用键 `U` 进行简易切割）；解锁切割工具后再改回默认 `"container_cut"` 即可恢复原版焊枪体验。

## 核心特性

- **18 处全图真金库**：覆盖 17 家银行与 1 家珠宝店（`Jewelry Store (nm01b)`），靠近门洞自动弹出随游戏语言切换的 `[F] 切割金库` / `[F] CUT VAULT` 提示，门已开时自动隐藏。
- **原生焊枪切割与门锁防回弹**：默认直接唤出原版切割动画、火花与音效；切开后大门自动敞开并锁死，逃脱与碰撞均不会回弹关闭，同时自动避让原版运钞车控门流程。
- **动态钞票与游戏内 1 天渐进恢复**：
  - 原生自带钞票的银行（`sb31`、`ss29`、`sb47_2`）保留原版战利品，仅在拿空后补满；
  - 其余 14 家银行与珠宝店均自动刷出 100% 原生 `[F] 带标记的钞票`，默认按游戏内 4 个营业时段随机分档（极少 / 低 / 中 / 高，同金库避免连续重复堆叠形状）；
  - 抢劫后单金库按游戏内 1 天（48 分钟现实时间，睡觉跳时同步推进）逐步恢复库存，进度持久化保存。
- **随机延迟原生警报**：切开金库后 `10 ~ 30` 秒随机拉响真实原生银行警报与通缉。
- **纯净低开销**：无调试界面、无多余热键、默认零日志写入；远离金库时自动进入低频休眠，退出或热重载时自动清理临时实体。

## 快速上手

1. 前往任意一家可抢金库，走到金库门前按 **`[F] 切割金库`**（或备用键 `U`）。
2. 完成原版焊枪切割后金库门自动锁死敞开，利用 `10 ~ 30` 秒警报延迟窗口进入拿取银色推车上的 **`[F] 带标记的钞票`**。
3. 拿完撤离并摆脱通缉；如需中途取消切割或手动重置并关闭附近金库门，按 **`P`** 键（可在配置中修改或禁用）。

## 安装方式

不同 Runner 的 VISE 目录位置不同（**并非都位于 `native/` 下**）。下载 Release 压缩包后，将压缩包内的 `packages/` 文件夹直接解压到 **VISE 根目录**（即包含 `vise_core.dll`、`vise.ini`、`plugins/`、`scripts/` 的目录），最终路径应为：

```text
<VISE根目录>/packages/open_all_vaults/vise.mod.json
```

常见 Runner 的 VISE 目录参考（完整列表见 [VISE 官方安装说明](https://github.com/letilav0/VISE#install-30-seconds)）：

| Runner 类型 | 最终安装路径 |
| :--- | :--- |
| **Suspect-Native** | `<runner>/native/native/packages/open_all_vaults/` |
| **VODKA / Tequila / ReVIctory / VIctory / Vesper / LARPSLOP 等** | `<runner可执行文件同级>/packages/open_all_vaults/` |
| **Aura / LarpCity / CNF-Larp / DILIH / Jaxe / Sousa / MiniXS** | `<runner>/engine/packages/open_all_vaults/` 或 `<runner>/bin/packages/open_all_vaults/` |
| **Kelvaroq / Coroq** | `<VISE-Kelvaroq目录>/packages/open_all_vaults/` |

## 18 处可抢金库清单

<details>
<summary>点击展开全部 18 个实机验证金库区域与坐标</summary>

| 编号 | 所在区域 | 点位名称 | 类型 | 坐标 `(X, Y, Z)` |
| :---: | :--- | :--- | :---: | :--- |
| 1 | Capri | Bank (`tw4_19`) | 银行 | `(-6939.86, 288.93, 13.39)` |
| 2 | Watson Bay | ShoreFront Bank (`tw7_12`) | 银行 | `(-5053.02, -3284.07, 2.24)` |
| 3 | Belville | Bank (`tw5_07`) | 银行 | `(-1398.57, 2783.85, 9.82)` |
| 4 | Decor District | Jewelry Store (`nm01b`) | 珠宝店 | `(-285.57, 2213.08, 2.11)` |
| 5 | Stockyard / Bayside | Lombank (`int_bnk1b`) #1 | 银行 | `(-368.02, 1614.50, 1.94)` |
| 6 | Rockridge | ShoreFront Bank (`sn36`) | 银行 | `(-1365.47, 812.05, 3.66)` |
| 7 | Downtown 北 | Fleeca Bank (`dn20`) | 银行 | `(-725.89, -157.01, 2.00)` |
| 8 | Downtown 南 | Lombank (`dn27`) | 银行 | `(-606.77, -292.64, 2.44)` |
| 9 | VCIA 东侧 / Salton | Fleeca Bank (`ss29`) | 银行 | `(-1741.39, -496.84, 3.71)` |
| 10 | Tequesta | Fleeca Bank (`ds09`) | 银行 | `(-947.81, -1089.32, 1.64)` |
| 11 | Peacock Bay 北 | Fleeca Bank (`ds22`) | 银行 | `(-1289.75, -1685.41, 2.98)` |
| 12 | Peacock Bay 南 | Lombank (`ds26`) | 银行 | `(-1321.35, -1792.78, 3.01)` |
| 13 | Oldby Island / Washington Beach | Fleeca Bank (`nb23`) | 银行 | `(1516.80, 1830.79, 4.92)` |
| 14 | Vice Beach 中北 | Lombank (`sb47_1`) | 银行 | `(1758.33, 1310.55, 2.85)` |
| 15 | Vice Beach 中 | ShoreFront Bank (`sb47_2`) | 银行 | `(1786.94, 1166.87, 3.09)` |
| 16 | Ocean Beach 西 | Lombank (`int_bnk1b`) #2 | 银行 | `(1397.19, 371.36, 2.71)` |
| 17 | Ocean Beach 南西 | Lombank (`sb31`) | 银行 | `(1626.92, 40.11, 2.16)` |
| 18 | Ocean Beach 南东 | Fleeca Bank (`sb32`) | 银行 | `(1704.05, 61.78, 2.36)` |

</details>

## 按键与自定义配置（`scripts/lib/config.luau`）

| 配置项 / 按键 | 默认值 | 说明 |
| :--- | :---: | :--- |
| `[F]`（原生提示）/ `key_interact` | `F` / `"U"` | 触发切割金库、拿取原生带标记钞票 |
| `key_abort` | `"P"` | 取消当前切割，或重置状态并关闭附近金库门（可改为任意键，设为 `nil` 禁用） |
| `minigame.mode` | `"container_cut"` | 切割模式：`"container_cut"`（原生焊枪切割，需主线解锁切割工具）/ `"thermal_bar"`（按住 `U` 简易切割） |
| `prompt_language` | `"auto"` | 提示语言：`"auto"`（自动跟随游戏语言）/ `"zh"` / `"en"`，文案可在 `prompts` 中自定义 |
| `cooldown_seconds` | `5` | 单个金库触发冷却时间（秒） |
| `hooks.alarm_delay_min_sec` / `max_sec` | `10.0` / `30.0` | 切开后警报随机延迟范围（秒） |
| `models.loot_variation.mode` | `"time_based"` | 钞票数量模式：`"time_based"`（按游戏内营业时段加权随机）/ `"random"`（纯随机）/ `"fixed"`（固定档位 `fixed_tier`） |
| `models.loot_variation.recovery` | `enabled = true`（`2880s`） | 单金库渐进补货：抢劫后按游戏内 1 天（48 分钟现实时间，睡觉每跳 1 小时 `+120s`）从 `0%` 恢复至 `100%` |
| `models.loot_variation.allow_empty` / `allow_double_trolley` | `false` / `false` | 是否允许刷出空推车（0 捆）或实验性双推车（默认关闭） |
| `debug_logging` | `false` | 诊断日志开关：默认关闭保持零日志输出；仅排查故障时设为 `true` |

## 常见问题排查

- **找不到 `packages/` 文件夹 / 自己新建后无效**：`packages/` 属于 **VISE（`v1.2+`）**，不是游戏本体目录。请先确认已安装并正常运行 **VISE `v1.2.2+`**，再把压缩包内的 `packages/` 解压到包含 `vise_core.dll` 和 `vise.ini` 的 VISE 根目录，并检查不要多套一层 `packages/packages/`。
- **按 `[F] 切割金库` 后显示灰色 `REQUIRES CUT-OFF TOOL`**：当前存档尚未通过主线解锁切割工具。请继续推进主线解锁后再用默认模式，或先在 `scripts/lib/config.luau` 将 `minigame.mode` 改为 `"thermal_bar"` 临时体验。
- **提示 `切割启动失败（请查日志）` / `CUT FAILED (CHECK VISE.LOG)`**：请确认 VISE 版本为 `v1.2.2+`，并查看 `vise.log` 中带 `[open_all_vaults] ERROR:` 的具体报错信息。

## 目录结构

```text
open_all_vaults/
├── vise.mod.json                 # VISE 包清单 (v1.2.2)
├── LICENSE                       # MIT 开源协议
├── README.md                     # 中文文档
├── README.en.md                  # English documentation
├── CHANGELOG.md                  # 中文更新日志
├── CHANGELOG.en.md               # English changelog
└── scripts/
    ├── main.luau                 # 主状态机、原生切割、延时警报与动态推车刷钱
    └── lib/
        ├── config.luau           # 键位、模式、冷却、警报与补货配置
        ├── vault_catalog.luau    # 18 处实机验证金库坐标清单
        └── prompt_helpers.luau   # 原生世界交互提示封装
```

## 开源协议与致谢

- 本项目基于 [MIT License](LICENSE) 开源。
- **[VISE](https://github.com/letilav0/VISE)**（MIT License）：提供 Luau 脚本扩展运行时、原生桥接 API 与共享世界提示封装 `scripts/lib/prompt_helpers.luau`。
- **SixNG**：用于离线地图门洞法线、室内实例与脚本索引分析。
