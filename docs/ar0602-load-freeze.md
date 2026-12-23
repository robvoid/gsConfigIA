# AR0602 读档卡死（无界面 / 像过场模式）

> 记录日期：2026-12-21　状态：**已修**（升级单元 `upgrade/u002_20261221.tpa`，不改 base）
> 影响：v0.8.0 打包版（2026-12-16 加入 AR0602 三处补丁之后）新开的档

## 1. 现象

- 在序章地图 **AR0602** 里读档：没有操作界面、像进了过场模式、画面不动（全黑 / 无 HUD），只能强退。
- 出了序章之后的地图（AR0603 及以后）读档一切正常。
- 新开一局进序章本身能玩（能正常看过场、走出序章）。

## 2. 根因

`b_areas.tpa` 里三个针对 `AR0602.BCS` 的补丁用 `EXTEND_TOP` 挂块，**挂上去的块都没有 `Continue()`**，被排到了原版块的前面。原版 `AR0602.BCS` 的最前面是这样一块：

```
IF
  OnCreation()
  Global("NewGame","AR0602",0)
THEN
  RESPONSE #100
    StartCutSceneMode()
    HideGUI()
    FadeToColor([1.0],0)              // 全黑
    SetGlobal("NewGame","AR0602",1)
    Continue()
END
```

后面 `Global("TakeImportItems","AR0602",0)` 块的最后是 `StartCutScene("NewGame")`；该过场
（`NEWGAME.BCS`）结束时才 `UnhideGUI()` / `EndCutSceneMode()`。

关键语义（IESDP，BGEE 触发器 `0x0036 OnCreation()`）：**脚本在本局中第一次被处理时为真**
（区域脚本：进区域 / 读档重建后第一次处理）。

IE 脚本一轮评估里，某块条件成立并执行后，**没有 `Continue()` 就停止本轮的后续块评估**。
所以：

### 新开局

现在 `AR0602.BCS` 顶部的块顺序是（`ni decompile override/AR0602.BCS`，行号为反编译后行号）：

| 顺序 | 块 | 行 | 条件（新开局） | 有无 `Continue()` |
|---|---|---|---|---|
| 1 | `b_baldur_helm` 块 1 | 1–8 | `PartyHasItem("HELM07")` 假 → 不触发 | 无 |
| 2 | `b_baldur_helm` 块 2 | 10–18 | `!PartyHasItem("HELM07")` 真 → **触发** | **无** |
| 3 | `b_sod_import` 块 | 20–34 | `BD_HAVE_SOD=0` → 触发 | **无** |
| 4 | **原版 `OnCreation` 块** | 37–49 | — | 有 |
| 5 | 原版 `BG1Pantaloons`（已改 `True()`） | 51–58 | — | 有 |
| 6 | 原版 `BG1DrizztItem` | 60–70 | — | 有 |
| 7 | 原版 `TakeImportItems` → `StartCutScene("NewGame")` | 72–95 | — | — |

（`b_baldur_helm` 是最后调用的，两次 `EXTEND_TOP` 都插到最前面，所以 helm 两块排在最顶部。）

第 1 轮：块 2 触发 → 本轮到此结束；**`OnCreation()` 的「第一次」被这一轮用掉了**。
此后各轮 `OnCreation()` 永远为假 → 块 4 的 `StartCutSceneMode / HideGUI / 黑屏淡化 /
SetGlobal("NewGame","AR0602",1)` **从来没执行过**。

- 新开局还能玩：块 7 照常执行，`StartCutScene("NewGame")` 自己会把画面/界面演完并
  `UnhideGUI() / EndCutSceneMode()`，看起来只是开场少了黑屏淡入 / 没进 `StartCutSceneMode`。
- **副作用**：`Global("NewGame","AR0602")` 始终是 0（原版 `AR0602.ARE` 本身没有变量表，
  没有预设值，只能靠块 4 写）。
- 本版新开的档里，`TakeImportItems` 仍是 1（块 7 会正常执行并写入）。

### 读 AR0602 的存档

新会话里区域脚本第一次被处理，`OnCreation()` 再次为真；而存档里 `NewGame` 还是 0：

1. 块 1 / 2 的前置 `Global("TakeImportItems","AR0602",0)` 已是 1 → 跳过；
2. 块 3 的 `Global("BD_HAVE_SOD","GLOBAL",0)` 已是 1 → 跳过；
3. 块 4 条件 `OnCreation() && Global("NewGame","AR0602",0)` **成立** →
   `StartCutSceneMode()`、`HideGUI()`、`FadeToColor([1.0],0)` 全黑、内存里 `NewGame=1`、`Continue()`；
4. 之后各块全为假（`BG1Pantaloons=1`、`TakeImportItems=1`，`BG1DrizztItem` 的 OR 条件不满足）→
   **没有任何动作再调 `UnhideGUI()` / `EndCutSceneMode()`**。

于是停在「过场模式 + 界面隐藏 + 全黑」——与现象一致。别的区域没有这块，所以只有 AR0602 读档中招；
任何 `NewGame=0` 的档以后若再次进入 AR0602，同样会中招（正常流程不会回去）。

### 证据（静态核对，未进游戏复测）

- 反编译 `override/AR0602.BCS` 的块顺序与行号如上；`NewGame` 的 `SetGlobal` 全文件只在块 4 里
  （第 46 行），`OnCreation()` 全文件只在第 39 行。
- 原始 `override/AR0602.ARE`（48192 字节）没有变量段，`NEWGAME` 不是预设变量。
- 本机 2026-11-30 的旧序章自动存档 `000000000-Auto-Save` 里的 `AR0602.are`（解 `BALDUR.SAV`）：
  变量表 `NEWGAME=1`、`TAKEIMPORTITEMS=1`、`MOVESCREEN=1`，区域脚本字段为 `AR0602`
  —— 说明旧版（还没加这三块时）原版流程正常把 `NewGame` 写成了 1，这是加块之后的回归。

## 3. 已排除

- **gsCombatStats 读档路径**：销毁回调只清 Lua 内存；初始化回调只在自家 `gscsui` 面板在菜单栈上时
  `Infinity_PopMenu`；GAM 数据惰性补读（全在 `pcall` 里）。不碰过场 / 界面 / 区域脚本，
  不随地图区分；`gsCombatStats.log`（2026-12-20 23:06 那次）启动与 `会话数据 schema=4` 读回都正常。
- `AR0602.BCS` 里其它改动（`b_bg1_pantaloons` 的 `True()`、IATweaks 306 容器块、IA 的底部扩展）
  都只做 `SetGlobal` / `ActionOverride ... CreateItem`，没有任何 `StartCutScene*` / `HideGUI`。

## 4. 修复方案（已实装为 `upgrade/u002_20261221`）

### 4.1 根治（新开的档不再坏）

给挂在 `OnCreation` 块前面的块都补 `Continue()`，让第一轮评估能走到原版 `OnCreation` 块：

- `gsConfigIA/baf/b_baldur_helm.baf`：两个 `IF ... END` 的 `RESPONSE #100` 末尾各加 `Continue()`；
- `gsConfigIA/baf/b_sod_import.baf`：唯一的 `RESPONSE #100` 末尾加 `Continue()`。

注意：**不能改 `EXTEND_BOTTOM`**。`b_baldur_helm` 的条件是 `Global("TakeImportItems","AR0602",0)`，
原版 `TakeImportItems` 块一执行就把它置 1，放到底部就永远不触发。

`b_areas.tpa` 里已有两处 `COUNT_REGEXP_INSTANCES` 自检计数（`SetGlobal("BD_SOD_IMPORT_` 11 处、
`CreateItem("HELM07"` 1 处）不受影响；可顺手加一条检查：`OnCreation()` 块之前的块都要带 `Continue()`，
或至少确认 `OnCreation()` 仍只在原版块出现一次。

### 4.2 旧档兼容（已经产生的 `NewGame=0` 存档）

4.1 只保证**以后新开的档** `NewGame` 正常写成 1；本版已经生成的序章存档 `NewGame` 仍是 0，
只改块顺序的话读它进 AR0602 还是会掉进 4 号块的黑屏过场。

在 `b_areas.tpa` 的 AR0602 部分给原版 `OnCreation` 块的条件补一条
（`REPLACE_TEXTUALLY`，或挂块时一并改）：

```
Global("TakeImportItems","AR0602",0)
```

即只有真正的新开局（`TakeImportItems=0`）才会走到 `StartCutSceneMode/HideGUI/黑屏`；
`TakeImportItems=1` 的旧档读档时该块直接不成立。`NewGame` 对这类旧档保持 0 也无副作用。

（备选：在顶部加一个不带 `Continue()` 的迁移块
`IF Global("NewGame","AR0602",0) Global("TakeImportItems","AR0602",1) THEN SetGlobal("NewGame","AR0602",1) END`，
首轮就把 `NewGame` 改成 1 并结束本轮。两种二选一即可。）

### 4.3 验证

1. 重装后 `ni decompile override/AR0602.BCS`：顶部 helm 两块与 sod 块的动作末尾应有 `Continue()`；
   `OnCreation` 块条件含 `Global("TakeImportItems","AR0602",0)`。
2. 新开局进序章后，控制台 `C:GetGlobal("NewGame","AR0602")` 应为 **1**（或看序章存档的
   `AR0602.are` 变量表 `NEWGAME=1`）。
3. 在 AR0602 存档 → 读档：正常回到游戏，界面与画面正常。
4. 用本版旧的序章存档（`NEWGAME=0`）读档进 AR0602：不再黑屏卡住。

### 4.4 实装记录（2026-12-21）

base 已发布，**不改** `b_areas.tpa`、`baf/b_baldur_helm.baf`、`baf/b_sod_import.baf`，而是新增
升级单元 `gsConfigIA/components/upgrade/u002_20261221.tpa`（子函数 `u002_20261221_ar0602_fix`，
由主函数 `u002_20261221` 调用；登记在 `components/upgrade.tpa` 清单中）。

- 对 base 生成的 `AR0602.BCS` 做 `COPY_EXISTING ... DECOMPILE_AND_PATCH`：
  - 按各块唯一末动作匹配，给顶部三块（helm 两块 + SoD 一块）的 `RESPONSE` 末尾补 `Continue()`；
  - 给原版 `OnCreation() + Global("NewGame","AR0602",0)` 块补
    `Global("TakeImportItems","AR0602",0)` 条件（4.2 的旧档兼容方案）。
- 每处改完用 `COUNT_REGEXP_INSTANCES` 自检（预期 1 处），不匹配时 `PATCH_WARN` 让安装日志可见。
- 静态验证（2026-12-21，bgt 游戏目录，安装级、未进游戏）：安装升级组件后
  `ni decompile AR0602.BCS` 确认顶部三块动作末尾各有 `Continue()`、原版 `OnCreation` 块条件含
  `Global("TakeImportItems","AR0602",0)`；再次安装升级组件（先卸载回滚再由 u002 重打）结果一致；
  `upgrade.u002_20261221.mrk` 生成且安装日志无 `PATCH_WARN`。
- 仍需进游戏确认：新开局序章存档的 `NewGame` 变为 1；AR0602 新档/旧档（`NewGame=0`）读档都不再黑屏卡死。

## 5. 相关文件

| 文件 | 内容 |
|---|---|
| `gsConfigIA/components/base/b_areas.tpa` | `b_sod_import_flags`（≈ L634）、`b_bg1_pantaloons`（≈ L664）、`b_baldur_helm`（≈ L687）；`b_areas` 里的调用顺序 ≈ L738–L744（`b_sod_import_flags` → `b_bg1_pantaloons` → `b_baldur_helm`） |
| `gsConfigIA/baf/b_sod_import.baf` | 置 `BD_HAVE_SOD` 与 `BD_SOD_IMPORT_01..11` 的块（无 `Continue()`） |
| `gsConfigIA/baf/b_baldur_helm.baf` | 两个往 `Shelf1` 放 `HELM07` 的块（无 `Continue()`） |
| `override/AR0602.BCS`（游戏目录） | 反编译后块 4 即原版 `OnCreation + NewGame=0` 块（第 37–49 行） |

## 6. 后续性能反馈

2026-12-21 有反馈：修复后 AR0602 新开局全图卡顿、换层后恢复。已核对 u002 只改上述 4 处（3 个
`Continue()` + 1 个 `TakeImportItems=0` 条件），无新增循环或 `Ia*` 变量；相关排查（AR0602.BCS
的 150 个 `Global()` trigger、IA 随机器、`CVariableHash` 只在 100% 满时扩容、InfinityUI/SadoEE
热点与 A/B 方法）见 [stutter-troubleshooting.md](stutter-troubleshooting.md)。

**2026-12-21 晚追记**：卡顿根因已确认——c4EternalForce 的 `c4efOBV1..6` 观察者鸟在同一区域无限增殖（旧档 AR0602 的 345 个 actor 里 282 只是鸟；**每张图都会增殖，不是 AR0602 专属**，旧档里到过的 AR0603/AR0700 等也各有几十上百只），与本项 AR0602 修复无关；已在同批 u002 追加 `u002_20261221_c4ef_observer_fix`（生成块 `!Exists` 守卫 + 按区域的旧鸟清理），细节见 [stutter-troubleshooting.md](stutter-troubleshooting.md) §6。

## 7. 后续：博德安之盔重复（u005_20261223 修复）

### 7.1 现象与根因

新开局后图书馆书架 `Shelf1` 里会出现 **2 顶博德安之盔（HELM07）**。不是 u002 的 `Continue()` 或执行顺序导致的，而是 base 的 `b_baldur_helm` 对 `TakeItemListPartyNum` 行为的前提假设错了：

- `IMPORT03.2DA` 的表头默认值是 **`HELM07`**（行 1–4：`HELM07` / `MISC72` / `MISC73` / `RING25`）；
- 原版 `AR0602.BCS` 的 `TakeImportItems` 块调用 `ActionOverride("Shelf1",TakeItemListPartyNum("IMPORT03",1))`；
  该动作先把队伍里匹配列表的物品逐件搬给执行对象（`Shelf1`），**如果队伍里一件都没找到（`count` 仍为 1），
  会把 2DA 的默认值创建到执行对象身上**。旁证：`IMPORT02.2DA` 默认 `SW2H99`（诅咒狂暴剑+3，新开局地牢桌上
  那把剑）、`IMPORT01.2DA` 默认 `CHAN03`。
- 所以**新开局原版自己就会往 `Shelf1` 放一顶 `HELM07`**；基地第二块（`!PartyHasItem("HELM07")` →
  `ActionOverride("Shelf1",CreateItem("HELM07",0,0,0))`）又补了一顶，变成 2 顶。
  （导入档带着 `HELM07` 时走顶部块 1，只设守卫不创建，原版把队里的搬进 `Shelf1`，只有 1 顶。）

### 7.2 修复（`components/upgrade/u005_20261223.tpa` 的 `u005_20261223_ar0602_helm_fix`）

1. `COPY_EXISTING ~AR0602.bcs~ DECOMPILE_AND_PATCH`：把顶部第二块里的
   `ActionOverride("Shelf1",CreateItem("HELM07",0,0,0))` 换成
   `SetGlobal("GS_BALDUR_HELM_CHK","GLOBAL",1)` + `SetGlobalTimer("GS_HELM_CHK","GLOBAL",3)`
   （只登记待检查、起 3 秒计时器；顶部块 1 不变）。
2. `EXTEND_BOTTOM` 挂 `baf/u005_ar0602_helm_chk.baf` 到 `AR0602.BCS` 末尾（已含 `GS_BALDUR_HELM_DONE`
   则跳过）。底部两块在 `TakeImportItems=1`、`GS_BALDUR_HELM_CHK=1`、`GS_BALDUR_HELM_DONE=0` 且
   计时器到期后评估：
   - 若 `!HasItem("HELM07","Shelf1")` 且 `!PartyHasItem("HELM07")` → 补一顶到 `Shelf1`（覆盖导入档只带
     `MISC72/73/RING25`、把原版回退名额用掉的边角情况）；
   - 无论哪种情况都把 `GS_BALDUR_HELM_DONE` 置 1 结案，之后两块永久为假。
   之所以要计时器：`TakeImportItems=1` 只是原版块的第一句，`TakeItemListPartyNum` 是排到 `Shelf1`
   动作队列异步执行的，排到原版块之后只保证评估顺序、不保证动作已落地；3 秒后（且开场 `NEWGAME`
   过场期间区域脚本已切成 `cutskip2`）原版动作早已执行完。
3. 用全局 `GS_BALDUR_HELM_CHK` 只在 `TakeImportItems=0` 的回合登记，旧存档（`TakeImportItems=1` 且没有
   登记）不会在书架缺盔时凭空补盔。

### 7.3 验证

WeiDU 25100 沙箱安装（组件 5 / `--force-install-list 4`，base+u002 产物上重跑 u001–u005）：
`ni decompile AR0602.BCS` 顶部第二块为 `SetGlobal("GS_BALDUR_HELM_CHK",...1)` +
`SetGlobalTimer("GS_HELM_CHK",...,3)`、全脚本仅剩 1 处 `CreateItem("HELM07"`（底部块）、1 处
`HasItem("HELM07","Shelf1")`、2 处 `SetGlobal("GS_BALDUR_HELM_DONE",...,1)`；重装一遍结果一致、无
`PATCH_WARN`。未进游戏实测。
