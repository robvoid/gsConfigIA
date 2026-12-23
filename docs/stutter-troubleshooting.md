# 卡顿 / 帧率排查笔记（2026-12-21）

> 状态：**静态核对 + 玩家反馈整理，未在本机进游戏做 A/B**。  
> **2026-12-21 晚更新**：AR0602 越玩越卡的根因已确认（c4efOBV 观察者鸟增殖），见文末 §6。  
> **2026-12-23 更新**：补 §7 InfinityUI 雷达 / PC 效果组件节流（u003_20261222）。
> 适用范围：Improved Anvil + EEex + InfinityUI + SadoEE 环境下的战斗掉帧 / AR0602 区域卡顿。  
> 关联文档：[ar0602-load-freeze.md](ar0602-load-freeze.md)。

---

## 1. EEex 两套速度不要混

| 设置 | 存储 / 作用 |
|---|---|
| **AI Speed** = `[Program Options] Maximum Frame Rate` | 逻辑 tick/秒，EEex 选项 onChange 直接写 `EEex_CChitin.TIMER_UPDATES_PER_SECOND`。原版默认 30 只是基准，**60 ≈ 2 倍逻辑速，是玩家常用值**；与渲染 FPS 无关。EEex Options 合法范围 1–90。 |
| **Uncap FPS** | 在 `Baldur.lua` 的 `[EEex]` 段（`EEex.ini` 只存模块 Enable，不存这些）。只解除渲染帧率上限、按显示器刷新率渲染；不改变战斗逻辑速度。 |

**引擎启动校验（`Baldur.exe` 2.6.6.0 / 2.7.3.0 一致，已反汇编确认）**：启动时读 `[Program Options] Maximum Frame Rate`，默认 30，只接受 **10–90**；范围外（`<10` 或 `>90`）回退 **30**。EEex UI 允许 1–9，但下次启动会被引擎改回 30；45、60 合法。引擎里没有“超过 60 就变 30”的逻辑。

**建议基线**：`Uncap FPS=1`、`VSync Enabled=1`、`Uncap FPS Limit Enabled=0`、`Uncap FPS Fullscreen VRR=0`（仅真实 G-Sync/FreeSync 才设 1）、`Uncap FPS Busy Wait Threshold=1`；低端 CPU 可设 `Uncap FPS Limit Enabled=1` + `Uncap FPS Limit=60`，降低每帧 Lua/GC/绘制开销。改 `Baldur.lua` 前先退游戏，否则退出时会被覆盖。

**看起来像被锁 30 的其他来源**：

- **cdtweaks 旧组件 Dynamic FPS Change**（v18 组件 #3470，上游已 deprecated）：战斗 / 过场强制 `TIMER_UPDATES_PER_SECOND=30`、非战斗强制 60。装了它，AI Speed 设 30/45/60 在战斗中都会是 30。查 `WeiDU.log` 是否有 `#3470`，或搜 `GT_LuaAction_DynamicFPSChange`。当前测试环境未安装。
- 外部限帧 / 显示器 30Hz / 驱动限制，或 CPU 战斗过载。若看的是画面帧率覆盖层，AI Speed 30/45/60 本来就不会改变渲染 FPS。

---

## 2. InfinityUI 的每帧热点（优先排查）

| 项 | 开关 / 位置 | 开销 |
|---|---|---|
| **EEex 启用PC效果**（最可疑） | `Game Options / RgRadarShowPcEffects`，默认 0 | =1 时 `WORLD_ACTIONBAR.onOpen` 挂 `RG_RADAR_PC`；菜单内零面积按钮每帧调 `rgRadarSearchSpritesPc()` → `my_screen_radar_Search_sprites()`：遍历 6 名队员 × `EEex_Sprite_GetAllOfTypeStringInRange(toon,"[ANYONE]",448,false)`，对附近每只去重生物调用 `Sprite_Items()` / `Sprite_Timed_Effects()`，再重建并排序 `my_radar_sprites`。战斗对象/效果越多、渲染 FPS 越高越重。 |
| **EEex 显示NPC栏** | `RgRadarKey` 非空 + `RgRadarShowAlwaysOn=1` | `RADAR` 菜单常驻，同一套每帧扫描（`my_screen_radar_Search_sprites`、`rgRadarInspectSprite`、`rgGetRadarEfectsArea`）；不要常开。默认 key 为空，不启用。 |
| 更快的全体队伍物品栏载入 | `RgInvPartyFastLoad=1` | 轻：`WORLD_ACTIONBAR` 里 `rgGetPcNames()` 每帧遍历 6 人取 portrait tooltip、建临时表/字符串。 |
| 图鉴 tick | `enabled "rgBestiaryTick()"` | 轻：每帧比 `combatLog` 行数、解析新增行。 |
| 静态加载物 | `override/M_RGBST1.lua`（约 424 KB 图鉴数据）、`override/UI.MENU`（1.64 MB） | 启动加载/内存与 GC 基线，不是每帧热点。 |

**定位顺序**：同存档同场战斗，先把「EEex 启用PC效果」关掉（`RgRadarShowPcEffects=0`）做 A/B；再关 NPC 栏常驻。

> `u003_20261222` 已对这两组每帧回调做节流（每 5 帧一次），见 §7。

---

## 3. SadoEE 与其它可疑项

- **SadoEE 本身不写 AI 速度/帧率**：`override/M_SQ*.lua` 与 `sadoee/` 源码无 `TIMER_UPDATES_PER_SECOND` / `Maximum Frame Rate` 写入；唯一改运行状态的是选项页 / 无面者重捏 / Withers 重训时的 `worldScreen:TogglePauseGame` 暂停恢复。可疑开销：
  - `M_SQFPS.lua`（组件 #5，FPS 计数器，默认环境未装）：测的是**渲染帧率**，不是 AI Speed；
  - `SQAttackMove_Tick`：每 250 ms，仅攻击移动指令存在时遍历可见区域并逐队员 `See()`；
  - `SQChest_Allowed`（`M_SQCHST.lua`，地面物品栏显示箱子）：`UpdateVisibleGroundItems` 对附近每个非 pile 容器回调 Lua + `CheckLOS`；AR0602 图书馆附近 448 px 内有 12 个容器，可单独关闭做 A/B；
  - `SQCont_Tick` 每 1000 ms 扫可见区域容器。
- **Attack Info（EEex 模块）**：`Open With Attack Cursor=1` 时鼠标停在敌人上每帧重算整队命中率并重排 UI；低端机可关自动打开或禁模块对照。
- **BuffBot `BfBotFst.lua`**：只在非战斗做临时 2x/4x 加速并恢复原 `TIMER_UPDATES_PER_SECOND`，不是 30 锁。
- **诊断工具**：单变量 A/B；外部抓帧 / 单核占用（CapFrameX / PresentMon / RTSS）；`EEex_StutterDetector` 默认关闭（`EEex_StutterDetector_Load=false`），只包 `EEex_*`/`B3*` 且自身有开销，仅作定位；最后再 mod 二分。

---

## 4. AR0602 专项

### 4.1 `AR0602.BCS` 结构（147 段）

原版约 13 段；IA 与随机器 / 门追踪扩展后，bgt 环境当前 **147 段、261 个 trigger、150 个 `Global()` trigger、161 个 `SetGlobal`**：

- **gsConfigIA 顶部块**（博德安之盔 2 块、SoD 导入标记、`OnCreation` 块）：都先设守卫全局 / 调一次性初始化，带 `Continue()`，首次评估后即假。`u002_20261221` 修复只给顶部 3 块补 `Continue()`、给原版 `OnCreation` 块加 `Global("TakeImportItems","AR0602",0)`；`u005_20261223` 把顶部博德安第二块的直接 `CreateItem` 改为登记 `GS_BALDUR_HELM_CHK` + 3 秒计时器，并在脚本末尾 `EXTEND_BOTTOM` 挂 2 个延迟检查块（`GS_BALDUR_HELM_DONE=1` 后即假，不会每轮触发）；**没有新增循环或 `Ia*` 变量**。`NewGame` 全局只有 `AR0602.BCS` 自己读。
- **IA 物品随机分配器**：40 个 `Ia*place` GLOBAL 变量名 + 约 105 个块，动作只是 `SetGlobal("Ia...","GLOBAL",1..4)`，**不直接刷装备/怪**；`Iarandomizer` 末尾显示一句提示，`IaContainers` 一次性往 Table 5 放袋子。初始化后这些块仍留在脚本里，每轮区域脚本会检查首个 `Global("Ia...","GLOBAL",0)`。
- **原版一次性块**（`TakeImportItems` / `IrenTeleport` / `bd_imoen_joined` 等）：先 `SetGlobal` 再 `Wait/SmallWait/StartCutScene/SaveGame`，只触发一次。
- **唯一会反复执行的块**：14 个门重开块（`OpenState("DoorXX",FALSE)` + `Global("DoorXXOpened","AR0602",1)` → `OpenDoor("DoorXX")`，含 `Ellsime`/`DOOR08`）。门关着且 `DoorXXOpened=1` 时每轮脚本调一次 `OpenDoor`；没有 `Continue()`，会挡住本轮后续块，但只是单条动作。`False()` 块永不触发；`Iamaskplace` 对游侠主角没有非 0 兜底，只是两个块每轮空判。
- AR0602 共 **60 个 GLOBAL 变量名 + 23 个 AR0602 区域变量名**；区域 `AR0602.ARE` 有 34 actor / 42 容器 / 30 animation / 25 ambient / 21 door / 153 item。对比 AR0603.BCS 仅约 9 KB 脚本。

### 4.2 全局变量哈希表（`CVariableHash`）

- **引擎机制**（`Baldur.exe` 2.7.3 反汇编）：`CInfGame::m_variables`（GLOBAL 表）与 `CGameArea::m_variables`（区域表）构造都是 **512 槽**；`CVariableHash::AddKey` 只在**线性探测绕回起点（表 100% 满）**时才 ×2 扩容并重插，没有 75/80% 负载因子扩容。`FindKey` 线性探测且每次探测构造/比较 `CString`；表接近满（如 450+/512、950+/1024）时每次 `Global()` 查找明显变贵。EEex v1.3.1 的 `InfinityLoader.db` 只登记 `CVariableHash::AddKey/FindKey` 标签，未改扩容策略。**扩容动作本身是一次性的；持续性卡顿来自表长期停在接近满。**
- **与 AR0602 的关系**：AR0602 的 150 个 `Global()` trigger 在近满表上会被放大，而 AR0603 脚本小得多；这是“只 AR0602 卡、换层恢复”的一个可能机制。但 `BALDUR.BCS` 有 530 段 / 727 个 `Global()` trigger，每张图都在跑；若无测量就下结论不可靠，且本次未实机 A/B。
- **确认方法**：
  1. 看该存档 `BALDUR.GAM` 头 `0x3c` 的 `# global variables` 计数，反推容量（≤512 → 512 槽，≤1024 → 1024 槽…）；只有 >90% 占用才可疑，例如 450+/512、950+/1024。
  2. 在卡住的 AR0602 里用 EEex 新建 20–50 个占位全局变量（如 `EEex_GameState_SetGlobalInt("zzdiag"..i,1)`）顶过下一次扩容阈值：帧率立刻恢复才确认是哈希表；无变化则排除。
- 若确认是此问题，处理方向是减少该图常驻的 `Global()` 检查块（或开局垫占位全局变量强制扩容），而不是改 `AR0602` 顶部 `Continue()` 修复。

### 4.3 与 2026-12-21 修复的关系

`u002_20261221` 只改 `AR0602.BCS` 四处：3 个 `Continue()` + 1 个 `TakeImportItems=0` 条件；raw BCS 逐行 diff 无其他差异。它们没有新增重复块 / 循环，也没有新增 `Ia*` 随机变量。修复前 AR0602 读档会卡在黑屏过场，修复后旧档不再进入黑屏、新开局按原版流程走一次 `OnCreation`。因此“修后 AR0602 卡”更可能是修复让进入 AR0602 后的正常脚本/区域内容得以运行，暴露出上面两类区域级开销；需要用 A/B 和哈希表计数确认。

---

## 5. 待实测清单

1. AR0602 新开局存档：读 `BALDUR.GAM` 头 `0x3c` 的 GLOBAL 变量数，记录容量与占用率。
2. 同上存档：灌 20–50 个占位全局变量做扩容 A/B，记录帧率是否立刻恢复。
3. 同存档：`RgRadarShowPcEffects=0`、SadoEE「地面物品栏中显示箱子」关/开、Attack Move 关/开分别对照。
4. 若仅 AR0602 且新开局/旧档均有：检查门重开块是否有 `DoorXXOpened=1` 而门保持关闭不动的异常（正常情况下只应触发一次）。
5. 若低端机战斗中掉到 30 以下：优先按 §2 的 InfinityUI PC 效果 + §1 的渲染 Limit=60 做 A/B。
---

## 6. 根因确认（2026-12-21 晚：c4efOBV 观察者鸟增殖）

**现象**：读旧档进 AR0602 后卡、关 `RgRadarShowPcEffects` 就不卡；换图后（进一张刚重新加载的干净区域）恢复。

**每张图都会增殖，不是 AR0602 专属**。生成块在 `baldur.bcs` / `baldur25.bcs`（玩家全局脚本）里，与区域脚本无关，同一张图里待得越久越多。`BALDUR.SAV` 保存的是**所有到访过的区域**（多个 `ARxxxx.are` 条目，每项是该区域离开时的快照，含 actor 表）；逐个 ARE 解出来的鸟数：

| 存档（时间 / 队伍所在区） | 该档存的区域 | 该区 actor 数 | c4efOBV 鸟数 |
|---|---|---:|---:|
| `001-Quick-Save-3`（12-20 16:50 / AR0603） | AR0602 | 398 | **335** |
| | AR0603 | 65 | **26** |
| | AR0601 | 9 | 0 |
| `001-Quick-Save`（12-20 17:12 / AR0311） | AR0602 | 398 | **335** |
| | AR0603 | 175 | **163** |
| | AR0700 | 113 | **56** |
| | AR0311 | 12 | **11** |
| | AR0400 | 98 | 0 |
| | AR0601 / AR0069 / SQCAMP | 9 / 8 / 3 | 0 / 0 / 0 |
| 12-13 ToB 老档 | AR4000 | 264–328 | **89–239** |
| `debug_lag1`（12-21 21:19） | AR0602 | 345 | **282** |

- 读法提醒：**`BALDUR.SAV` 的第一项 ARE 不一定是队伍当前所在区域**（当前区以 `BALDUR.GAM` 头 `0x58` 的 current area 为准；例：`001-Quick-Save-3` 第一项是 AR0601，人其实在 AR0603）。早先只读第一项得出的「AR0601/AR0069 是 0 只、只有 AR0602 有」结论是错的。
- `AR0601` / `AR0069` / `SQCAMP` 这类只路过的过渡小图是 0；大图待久了就是几十上百只。`AR0603.are` 本体（静态文件）只有 39 个 actor，同批存档里它已经涨到 26 → 163。
- **为什么换图就恢复**：换图时进的是游戏目录 ARE 重新加载的干净区域（不带鸟）；旧图的鸟留在存档里该区的 ARE 快照中，回到旧图时还在（但不会再涨，见下）。
- 序章 `debug_lag1`：AR0602 的 345 个 actor 里 282 只是 `c4efOBV1..6`（c4EternalForce 的观察者鸟，正常每槽 1 只 = 6 只）；同批序章存档一路涨 4 → 90 → 262 → 282。

**机制**（`EternalForce/c4EternalForce/lib/_functions.tpa` 的 `create_observer`）：
- `baldur.bcs` / `baldur25.bcs` 的生成块条件是 `InPartyAllowDead(PlayerN)` + `True()` + `!GlobalTimerNotExpired("c4efOBVn_Exists_Timer","Global")` —— 源码里原本的 `!Exists("c4efOBVn")` 守卫被注释掉了；
- 鸟自己的 `c4efOBVn.bcs` 头两块：`!TimerNotExpired("c4efOBVn_Exists_Timer")` → `SetGlobalTimer(...,3)` 在前，`!TimerNotExpired(...)` → `DestroySelf()` 在后；前块没有 `Continue()`，所以自毁块永不执行；
- 每 3 秒计时器到期那一刻，生成块与续期块竞态，生成块先跑就在原区域再生成一只 → 同区域无限增殖。

**为什么和雷达选项挂钩**：InfinityUI 的 `RG_RADAR_PC` 菜单（`RgRadarShowPcEffects=1` 才 `Infinity_PushMenu`）里零面积按钮的 `text lua` 每帧调 `rgRadarSearchSpritesPc()` → `my_screen_radar_Search_sprites()`；后者对**每个队员**调 `EEex_Sprite_GetAllOfTypeStringInRange(toon,"[ANYONE]",448,false)`（按区域 actor 表逐只判类型/距离），并对命中 sprite 调 `Sprite_Items()` 与 `Sprite_Timed_Effects()`（资源 Demand + 字符串取值，每个 sprite 都算，哪怕不进显示表）。区域 actor 40 → 345，每帧扫描量 ×9；6 人队又比新开局 1–2 人再多几倍调用。关掉该选项 = 不再跑这段每帧扫描。

**修法**（已实装：`components/upgrade/u002_20261221.tpa` 的 `u002_20261221_c4ef_observer_fix`，不动 c4EternalForce 本体、不用重装它）：

1. `baldur*.bcs` 的 6 个生成块补 `Global("c4efOBV_purge","GLOBAL",0)` 与 `!Exists("c4efOBVn")`（该槽的鸟还在就不再生成）；
2. `c4efOBV1..6.bcs` 顶部各挂 `Global("c4efOBV_purge","GLOBAL",1)` → `DestroySelf()`（`baf/u002_c4ef_obv_purge.baf`）；
3. `baldur*.bcs` 顶部挂清理控制块（`baf/u002_c4ef_obv_purge_ctl.baf`）：进入区域后第一次评估置 `c4efOBV_purge=1` 并起 2 秒计时器清掉旧鸟，到期置回 0，由 1) 的生成块按槽各补回一只；`c4efOBV_purge_done` 是 **MYAREA 区域变量**，**每个区域各清一次**（鸟每张图都会涨、旧档 `BALDUR.SAV` 里存着多个到访区域的 ARE；用 GLOBAL 只能清当前图，所以按区域记）。

**c4Monk 同源增殖**（`components/upgrade/u003_20261222.tpa` 的 `u003_20261222_c4monk_observer_fix`）：`c4MonkP1..6` 的生成块同样缺 `!Exists` 守卫，按上面同一套方式修（生成块补 `!Exists("c4MonkP<n>")` 与 `c4MonkP_purge=0`；鸟脚本 `c4MonkP1..6.bcs` 顶部挂 purge 自毁块 `baf/u003_c4monk_obv_purge.baf`；`baldur*.bcs` 顶部挂 `baf/u003_c4monk_obv_purge_ctl.baf`，`c4MonkP_purge_done` 为 MYAREA 变量每区清一次）。

**验证**（WeiDU 25100 沙箱，拷主目录 override 的 `BALDUR.BCS` / `BALDUR25.BCS` / `c4efOBV1..6.bcs`）：装完 `ni decompile` 确认 6 个生成块均带 `Global("c4efOBV_purge","GLOBAL",0)` + `!Exists("c4efOBVn")`、顶部有控制块两段（`Global("c4efOBV_purge_done","MYAREA",0)`）、`c4efOBV1.bcs` 顶端有 purge 自毁块；卸载后文件与原版逐字节一致；同一函数连跑两次结果一致（幂等）。**未进游戏实测**（读旧档清鸟后 AR0602 actor 数应回落到 60 左右、关/开雷达都不卡；再走到旧档里污染过的 AR0603/AR0700，各再清一次）。

> 前面 §1–§5 的排查（AI Speed、InfinityUI 热点、哈希表等）保留作参考；本案中 `CVariableHash` 假说已被离线数据排除（`debug_lag1` GLOBAL 350/512 = 68%，且 12-20 的旧档同为 343 条、`GSDMG_*` 253 条，与本次卡顿无时间一致的相关性）。

---

## 7. InfinityUI 雷达 / PC 效果组件节流（u003_20261222）

**改动**：`components/upgrade/u003_20261222.tpa` 的 `u003_20261222_infinityui_radar_throttle`（不重装 InfinityUI，只改 override 层）：

1. 放入 `lua/M_GSRDR.lua`（安装到 `override/M_GSRDR.lua`）：提供 `gsRadarPcFrameTick()` / `gsRadarFrameTick()` 两个节流入口与 `gsRadarNoop()`；默认每 **5** 帧才真正执行一次原始回调（显示延迟最多 5 帧），帧计数到了才按原顺序调用该菜单的全部原始回调。
2. 把 `UI.MENU` 里两组菜单的每帧 `text lua` 触发合并：

| 菜单 | 保留的入口（改为节流函数） | 改为 `gsRadarNoop()` 的每帧按钮 |
|---|---|---|
| `RG_RADAR_PC`（PC 效果，`RgRadarShowPcEffects=1` 时挂载） | `rgRadarUpdateHotkeySlotPosition(0)` → `gsRadarPcFrameTick()`（内部再调 `rgGetRadarPcOrder()` / `rgRadarSearchSpritesPc()`） | `rgGetRadarPcOrder()`、`rgRadarSearchSpritesPc()` |
| `RADAR`（雷达 / NPC 栏） | `my_screen_radar_Search_sprites()` → `gsRadarFrameTick()`（内部再调 `rgRadarInspectSprite()` / `rgGetRadarEfectsArea()`） | `rgRadarInspectSprite()`、`rgGetRadarEfectsArea()` |

- 匹配带行首 `^` + 缩进分组，不碰 `RADAR` 菜单里被注释掉的同名按钮行。
- 未装 InfinityUI（找不到 `my__RDR.lua`）时跳过；`UI.MENU` 已含 `gsRadarPcFrameTick` 时跳过替换。
- 自检：`UI.MENU` 中 `gsRadarPcFrameTick()` = 1、`gsRadarFrameTick()` = 1、`gsRadarNoop()` = 4。

**玩家可调**：`Baldur.lua` 加一行（改完重启游戏生效）：

```lua
SetPrivateProfileString('Game Options','RgRadarThrottleFrames','5')
```

`1` = 每帧执行（等同 InfinityUI 原版）；数值越大越省，画面更新越慢。

**配套说明**：这层节流只降低扫描频率，不解决区域 actor 表的异常膨胀；观察者鸟增殖仍由 §6 的 u002 / u003 修复（清鸟 + `!Exists` 守卫）处理。
