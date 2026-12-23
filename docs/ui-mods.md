# UI 类 mod 修改记录

> 记录 gsConfigIA 对 UI 类 mod 的修改 / 优化。按 mod 分节，每条注明来源升级单元。
> 未安装对应 mod 时相关安装步骤自动跳过。

## 索引

| mod | 修改概要 | 来源单元 | 详情 |
|---|---|---|---|
| **Bubb's Spell Menu Extended（BSME）** | 法术格 F1–F11 快捷键与游戏内绑定、快捷键标签点击修复、文本宽度计算缓存、选项齿轮按钮定位、法术列表按队员缓存 | `u003_20261222`、`u004_20261223`、`u005_20261223` | 本文件 §1 |
| **InfinityUI** | 雷达 / PC 效果组件每帧回调节流（每 5 帧一次） | `u003_20261222` | [stutter-troubleshooting.md](stutter-troubleshooting.md) §7 |

---

## 1. Bubb's Spell Menu Extended（BSME）

**涉及文件**：覆盖 `override/M_B3Spel.lua` 与 `override/B3SpelEx.lua`；安装期补丁修改 `B3SplWei.lua` 与 `B3Spell.menu`（`B3SpelEx.lua` 存在才处理）。

### 1.1 法术格快捷键（`u003_20261222_bsme_slot_hotkeys`）

- 法术菜单前 **11 个可见法术格**可绑定快捷键（默认 **F1–F11**）：按行优先计数，跳过等级表头 / 箭头 / Abilities 行；次数为 0 的禁用格仍占位。
- 按下快捷键走 BSME 已有的 `B3Spell_KeyPressedListener`，经 `B3Spell_CastSpellData` 施放。
- Options 面板新增：
  - **Slot Hotkeys** 总开关；
  - **Show Slot Hotkeys** 标签显示开关；
  - **设置格子快捷键** 按钮：进入绑定模式（鼠标悬停在法术格上按新键绑定、右键格子清除、`Esc` 退出），顶部显示提示。
- 键位保存在 `Baldur.lua` 的 `[Bubbs Spell Menu Extended]` 段：`Slot Hotkey 1..11`（默认 `F1`..`F11`，`None` = 未绑）。
- 安装补丁：
  - 覆盖上面两个 Lua 文件；
  - 给 `B3SplWei.lua` 插入 4 个提示字符串常量（`B3Spell_Tooltip_Slot_Hotkeys` 等，已有则跳过）；
  - 给 `B3Spell.menu` 追加 `B3Spell_Menu_TEMPLATE_Hint` 模板（中文提示用 `normal` 样式、不用 `MODESTOM`；已有则跳过）；
  - 自检：`B3SplWei.lua` 提示字符串计数 1、`B3Spell.menu` Hint 模板计数 3（`name` 行 + 文本/颜色函数名）。

### 1.2 鼠标点击修复与标签性能优化（`u004_20261223_bsme_click_fix`）

**问题**：u003 新增的快捷键标签压在法术按钮上时，鼠标点击没有反应——`B3Spell.menu` 的 Text / Hint 标签模板缺少 `ignoreEvents`，标签接管了鼠标事件。

**修复**：

- `B3Spell.menu` 的 `B3Spell_Menu_TEMPLATE_Text` 与 `B3Spell_Menu_TEMPLATE_Hint` 两个 label 模板补 `ignoreEvents`（只匹配 `text useFontZoom 0` 后紧跟 `}` 的旧写法；已有 `ignoreEvents` 时不重复插入，幂等；LF / CRLF 均支持；自检计数 2）。
- `M_B3Spel.lua` 里格子快捷键标签改在 Action 按钮**之前**创建（原先是先建按钮再在按钮实例上挂标签）。
- 原版快捷键绑定名（`data.spellKeyBindingName`）为非空时才创建标签，避免空串也走一遍排版。

**性能优化（`M_B3Spel.lua`）**：

- `B3Spell_GetTextWidthHeight()` 增加按 `font / pointSize / screenHeight / text` 的缓存，同一文本不再每次都逐宽度调引擎 `Infinity_GetContentHeight()` 试换行。
- 新增 `B3Spell_GetSlotLabelMetrics()`（按 `slot size / screenHeight / text` 缓存），快捷键标签与格子标签共用，不再每次创建标签都重复二分试字号（`MODESTOM` 循环）。

**安装**：已装过 `u003_20261222` 的机器无需删 marker——新追加组件内部会跳过 u003、只跑 u004，覆盖 `M_B3Spel.lua` 并给 `B3Spell.menu` 补 `ignoreEvents`。

### 1.3 选项齿轮按钮定位（`u005_20261223_bsme_gear_cache`）

- **问题**：InfinityUI 环境下（`RgUISkin`）且 `Always Open = 1` 时，原版 BSME 不在 `B3Spell_Menu` 里创建自己的选项齿轮，而是依赖 InfinityUI `UI.MENU` 提供的按钮；该按钮可能不显示或被常驻的 `B3Spell_Menu` 遮挡，齿轮就消失了。
- **修法（方案 A）**：
  - `Always Open = 1` 时也由 BSME 自己在 `B3Spell_Menu` 里创建齿轮按钮，不再依赖 InfinityUI 的 UI.MENU 按钮。
  - 所有模式下的齿轮位置统一贴近 BSME 实际绘制的法术格：**Y = `slotsRenderYOffset`**（法术格首行顶部，含垂直对齐与 `GetMinY()` 偏移），**X = `slotsRenderXOffset + slotsRenderWidth + 4`**（`slotsRenderWidth = longestSlotCount * (SlotSize + SlotsGapX) - SlotsGapX`），并限制在槽位区右边界内（`slotsAreaRight - buttonWidth`），不会靠到屏幕最右侧与队员 / 侧栏重叠。
- **涉及文件**：`M_B3Spel.lua`。

### 1.4 法术列表缓存（阶段一，`u005_20261223_bsme_gear_cache`）

- **背景**：每次打开 / 切模式 / 刷新都会走 `B3Spell_FillFromMemorized`，对每个法术调用 `Infinity_FetchString` 取名字，并 `EEex_Resource_Demand(resref, "SPL")` 取法术头。
- **缓存键**：`sprite.m_id + B3Spell_Mode + CheatMode`，按队员、按模式隔离；来回切换队员时各自直接命中，不重建缓存。
- **缓存内容**：`B3Spell_SpellListInfo`、`B3Spell_SpellResrefToData`、`B3Spell_KeyToSpellData`。
- **命中条件**：
  - 快捷栏指纹一致：逐项比较 `quickButtonType、actualModeType、resref、abilityNum、count、disabled、name、icon` 及顺序；Innate / Monolithic 额外包含职业与 `B3Spell_IsThievingDisabled()`；
  - 距上次构建未超过 TTL **60 秒**（兜底按键绑定名等未进指纹的变化）。
- **容量与清理**：最多保存 **64** 条缓存，超出按最久未用淘汰；`B3Spell_OnGameDestroyed()` 时清空全部缓存。
- 命中时恢复缓存的表并清掉旧的 `iconData` 引用，跳过逐法术引擎读取。
- **未做（阶段二）**：`B3Spell_InitializeSlots()` 的槽位模板实例销毁 / 重建缓存暂未实现。
