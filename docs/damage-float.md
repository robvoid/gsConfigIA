# 伤害飘字（u013_20261231_damage_float）

> 依赖已安装 **gsCombatStats**（`override/M_GSCS.lua`）；未安装时 u013 自动跳过。
> 目前直接放在 gsConfigIA 的 gscs 副本里（`lua/gscs/M_GSCS.lua` + `lua/gscs/M_GSFLT.lua` + `menu/gsflt.menu`），
> 以后 gsCombatStats 做成组件 3 时再把同一套代码搬回 gsCombatStats。

## 它做什么

我方（队员本人及其召唤物）对**敌方 / 非我方目标**造成伤害时，在目标头顶飘出一个伤害数字：

- **数据来源**：gsCombatStats 已捕获的伤害事件（`OnDamageEffectStartingCalculations` / `OnDamageEffectDone`）。
  `M_GSCS.lua` 在出口的「我方造成 / 承受」分支调用监听器，数字取出口值 `effect.m_effectAmount`
  （与信息记录里显示的数字同源）。`amount == 0` 不显示；`amount < 0`（目标抗性 > 100% 的反向加血）
  按带负号的数字显示。
- **每条 effect 各自飘一个**：物理 + 火附魔等多段伤害各自显示自己的数字与颜色。
- **颜色**：按 `m_dWFlags` 高 16 位（gsCombatStats 的 `typeBits`）取引擎信息记录同款伤害颜色
  （IESDP opcode 12 注记；`ui.menu` `text color lua` 的格式是 `0xAABBGGRR`，高字节必须为 `0x00`，
  实测 `0x80` 以上会让文字不可见）：
  物理/眩晕 `0x00bed7d7`、毒 `0x0076e4c7`、火 `0x00002a9c`、冰 `0x00ffbf00`、
  电 `0x00fff97d`、酸 `0x0019bba8`、魔法 `0x0000d7ff`；多类型按 火 > 冰 > 电 > 酸 > 魔法 > 毒 > 物理 取色。
- **字号**：`clamp(BasePoint + PointPerDoubling * log2(|伤害|), MinPoint, MaxPoint)`；
  默认 12pt 起、每翻倍 +1pt、上限 19pt（约 120 点伤害封顶）。
- **飘动**：生命周期内 easeOutQuad 上飘，飘距 `min(MaxRise, BaseRise + RisePerSqrt * sqrt(|伤害|))`；
  最后 35% 用标签的 `opacity lua`（0..255）淡出；同一目标连续中招时左右交替偏移 `±LaneOffset`，
  再叠加每条的随机水平抖动 `±RandomOffset`，减少同时出现的数字重叠。
- **暴击 `!`**：`EEex_Sprite_AddAlterBaseWeaponDamageListener` 在 `hit.isCritical` 且基础武器伤害
  effect（`m_effectId == 12`）尚未有 `m_effectAmount5` 时写入标记 `0x474D4743`（已有值不动，
  同时识别 Radar 的 `0x52435254`）；出口事件带 `crit` 时数字后追加 `!`。
  **背刺暂不做**（EEex Lua 没有反馈 / 背刺监听接口，Radar 用的是原生 ASI 钩子）。
- **治疗飘字**：复用同一套文字池与字号 / 飘距 / 淡出规则，数字为**绿色**（`0x001acc1a`，
  即 #1ACC1A / RGB 26,204,26，取自 oUF_FloatingCombatFeedback 的 HEAL 色）。
  数据来自 gsCombatStats 的治疗钩子出口（`HealDone` 的 HP 差 `healed`），只在
  「对队员 / 队员召唤物实际回血（`healed > 0`）」且 `srcId > 0` 时显示；**再生类先忽略**
  （`effect.m_effectId == 98` 的周期回复不飘，无来源的 `srcId <= 0` 周期自愈本来就在钩子出口被排除）。
  开关 `FloatHeal`（默认 1）。

## 可调参数（Baldur.lua 的 `[gsCombatStats]` 节）

| 键 | 默认 | 说明 |
|---|---:|---|
| `FloatDamage` | 1 | 伤害数字飘字开关（1 开启 / 0 关闭，不影响治疗） |
| `FloatHeal` | 1 | 治疗数字飘字开关（1 开启 / 0 关闭，不影响伤害） |
| `FloatMinPoint` | 12 | 最小字号 |
| `FloatBasePoint` | 12 | 基础字号（伤害 = 1 时） |
| `FloatPointPerDoubling` | 1 | 伤害每翻一倍增加的字号 |
| `FloatMaxPoint` | 19 | 字号上限（约 120 点伤害时到顶） |
| `FloatLifetimeMs` | 900 | 飘字总时长（毫秒） |
| `FloatBaseRise` | 36 | 基础上飘距离（像素） |
| `FloatRisePerSqrt` | 4 | 每个 sqrt(伤害) 增加的飘距 |
| `FloatMaxRise` | 130 | 飘距上限（像素） |
| `FloatLaneOffset` | 14 | 连续中招左右错开的像素 |
| `FloatRandomOffset` | 24 | 每条数字的随机左右抖动幅度（±像素） |
| `FloatHeadExtra` | 25 | 头顶锚点额外上移像素（配合动画高度 `m_nHeightOffset` 校准） |

改完重启游戏生效；游戏内 EEex 控制台可执行 `GSFLT.Reload()` 立即重读参数。

`Baldur.lua`（`Documents\Baldur's Gate II - Enhanced Edition\Baldur.lua`）示例开关行：

```lua
SetPrivateProfileString('gsCombatStats','FloatDamage','1') -- 伤害数字飘字：1 开 / 0 关
SetPrivateProfileString('gsCombatStats','FloatHeal','1')   -- 治疗数字飘字：1 开 / 0 关
```

不写这两行时默认都是 1（开启）；两项互相独立。

## 实现位置

- `gsConfigIA/lua/gscs/M_GSCS.lua`（本地追加）：`gsCombatStats.CRIT_MARK`、
  `gsCombatStats_AddDamageDisplayListener(fn)`、`gsCombatStats_AddHealDisplayListener(fn)`；
  `onDamageStart` 记录 `rec.crit`；`onDamageDone` 在我方事件分支调用监听器（事件字段：`effect /
  source / target / amount / taken / typeBits / mode / srcType / res / fromParty / toParty / crit /
  tick`）；治疗入口 `HealStart` 记录 `rec.effId = effect.m_effectId`，出口 `HealDone` 在
  `srcId > 0` 且对队员 / 队员召唤物 `healed > 0` 时调用治疗监听器（事件字段：`target / amount /
  healed / res / srcType / srcId / effectId / tick`）。
- `gsConfigIA/lua/gscs/M_GSFLT.lua`：过滤、队列、24 槽文字池、颜色 / 字号 / 飘距 / 淡出、
  菜单加载与生命周期（照 SadoEE `SQFPS` 的常驻 tick 菜单模式）。
- `gsConfigIA/menu/gsflt.menu`：菜单 `GSFLT_TICK`，一个 tick 标签 + 24 个 `GSFLT_L<1..24>`
  文字标签（`ignoreEvents`、`text shadow 1`、`text point 14`、`opacity lua "gsFlt_Opacity(i)"`，
  字号由 `EEex_Menu_AddBeforeUIItemRenderListener` 每帧按槽位动态写入）。
  属性顺序按 `ui.menu` 惯例：`text lua` → `text style` → `text align` → `text shadow` →
  `text color lua` → `opacity lua` → `text point`（`text color lua` 写在 `text style` 之前会被样式覆盖回白色）。

> 踩过的坑（2026-12-31）：**不要在 `EEex_Menu_AddAfterMainFileLoadedListener` 回调里
> `Infinity_PushMenu`**——菜单文件已注册成功（`EEex_Menu_LoadFile` 返回 true），但此时 UI 主文件
> 加载还没结束，push 会直接原生崩溃（启动停在 gscs「已挂 WORLD_ACTIONBAR.onClose」之后）。
> 回调里只做 `EEex_Menu_LoadFile` / 监听注册；push 交给 `EEex_Sprite_AddLoadedListener` /
> `EEex_GameState_AddInitializedListener` / `EEex_Menu_AddAfterMainFileReloadedListener`
> （与 SadoEE `SQFPS` 一致）。

## 进游戏后待实测 / 可能微调

1. 淡出：已改用标签 `opacity lua`（0..255，调试菜单实测有效），进游戏确认末段渐隐观感。
2. 头顶锚点：`sprite.m_pos.y - m_animation.m_animation.m_nHeightOffset - FloatHeadExtra(25)` 是否
   贴近原版头顶位置；可调 `FloatHeadExtra`，若动画高度字段读不到则只用 `FloatHeadExtra`。
3. 每帧对 24 个标签内活跃者调用 `Infinity_SetArea` 的帧率开销；过高就减少活跃池 / 改按 30Hz 更新。
4. 浮层菜单与其它菜单（SadoEE tick、InfinityUI、对话 / 物品栏）的叠加、鼠标穿透（`ignoreEvents`）
   和 ESC 行为。
5. 引擎原生是否已在头顶显示伤害数字；若两套叠加，需决定隐藏原生或只保留一套。
6. 字号动态写入是否随样式生效（`normal` 字体 + `item.text.point`），以及颜色与伤害类型的
   实际对应（尤其 `pure` / 混合 typeBits 的取色优先级）。
