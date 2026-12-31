# 更新日志（Changelog）

[English](CHANGELOG.en.md)

## [1.1.0] - 2026-12-31

### 新增
- **原生焊枪切割金库门小游戏**：默认小游戏模式升级为 `mode = "container_cut"`，触发 `[F] DRILL VAULT` 时自动生成经缩放（`0.40x`）且全透明隐形（`alpha = 0`）的集装箱实体，直接唤出原版焊枪切割动画、火花与音效。
- **全图 18 个金库门精确对齐与左右开自动适配**：基于 MLO Portal 精确入室法线使隐形切割面严格平行紧贴金库门；按门洞真实型号自动区分左开门（`door_side = "l"`，偏移 `-0.25m`，`sn36` 独立 `-0.30m`）与右开门（`door_side = "r"`，偏移 `+0.30m`，`tw5_07` 独立深度 `1.25m`）。
- **跨房间 MLO 绑定**：通过 `INTERIOR::FORCE_ROOM_FOR_ENTITY` 将隐形实体强制绑定至玩家所在大厅 Room，消除关闭金库门引起的 Portal 遮挡剔除。
- **配置切换支持**：在 `scripts/lib/config.luau` 中新增 `minigame.mode`，支持在 `"container_cut"`、`"native_tug"`（原版 `0xC52AEB1E` 连按小游戏）与 `"thermal_bar"` 之间切换。

### 优化与修复
- **零杂物空状态**：强制设置 `OBJECT::_FORCE_PROP_STATE(ent, 0xBBD57BED)`（0 槽位空状态），彻底避免集装箱切开后在金库内生成木条、水泥袋、独轮车等随机杂物。
- **无碰撞手感**：通过 `ENTITY::SET_ENTITY_NO_COLLISION_ENTITY` 双向取消玩家与隐形实体之间的物理碰撞，同时保留交互射线命中。
- **跳过开集装箱门动画**：以 `50ms` 轮询 `ENTITY::_IS_ENTITY_FULLY_LOOTED`，切完锁瞬间立即下沉清除隐形实体并调用 `TASK::CLEAR_PED_TASKS_IMMEDIATELY("h,b,b->", ped, false, true)` 跳过拉空气门动作，无缝甩开并锁死金库门。

### 移除
- 移除全部调试 UI（调试 HUD 与 `F4` 调试菜单）。
- 移除遗留的 `O` 快捷键（`key_set_pickup`）及全部皮包生成、拾取与挂载代码。

## [1.0.0] - 2026-12-31

- 首次正式发布 **Vault Heist**（VISE 单目录包）。
- 开放全图 **18 个实机验证可进可抢金库**（17 家银行 + `Jewelry Store (nm01b)`），免前置直接按 `[F] DRILL VAULT` 开钻。
- 接入原版 `mtype=6` 连按小游戏（`0xC52AEB1E`）、金库门防回弹锁死敞开、10 ~ 30 秒随机延迟原生银行警报与 100% 原生银色推车 `[F] 带标记的钞票`。
