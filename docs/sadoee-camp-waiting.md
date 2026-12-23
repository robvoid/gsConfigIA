# SadoEE 营地等候（#13）与 Imoen 抓捕：屏蔽 AR0602/AR0603 送营

> 记录日期：2026-12-23
> 相关组件：`~SADOEE\SADOEE.TP2~ #12 #13 // 营地等候：离队的成员可以在休息营地的篝火旁等你: v1.0.20`
> 实装位置：`gsConfigIA/components/upgrade/u005_20261223.tpa` 的
> `u005_20261223_sadoee_imoen_camp_block`

## 1. SadoEE #13 的实现方式

组件安装内容（`SadoEE.tp2` L1517–1537，`LABEL ~SADOEE-CAMP-WAITING~`）：

- `override/M_SQWAIT.lua`（运行期逻辑）
- `override/M_SQOPT.lua` + `SQOPT.menu` + 图标（选项页总开关）
- `override/SQWAIT.menu`（`SQWAIT_TICK` 无界面菜单，label 每帧跑 `SQWait_Tick()`）
- `override/SQKICK.DLG`（由 `SadoEE/camp/dlg/SQKICK.d` 编译）

**不修改任何 NPC 的对话或脚本。** 对话完全由 EEex/Lua 驱动：

- `SQKICK.d` 只有两个状态：
  - `sq_ask`：触发 `EEex_LuaTrigger("return(SQWait_Asking())")`，问「要不要在营地等你」；
    两个回答分别执行 `SQWait_ToCamp()` / `SQWait_Stay()`。
  - `sq_back`：触发 `True()`，自建角色的「重新入队」状态，执行 `SQWait_Join()`。
- `M_SQWAIT.lua` 注册 `EEex_Menu_LoadFile('SQWAIT')` 后每 300 ms 跑 `SQWait_Tick()`
  （`tick()`，约 L316）：
  1. `partyIds()` 通过头像栏 `EEex_Sprite_GetInPortrait` 取当前队伍，与 `T.last` 对比；
     发现某成员已不在队伍且活着 → `T.pending[id] = now`（约 L327）。
  2. 等 0.8 秒、不在对话中、离队者空闲且在队长 600 px 内 →
     `EEex_Action_QueueResponseStringOnAIBase('StartDialogOverride("SQKICK",Player1)', sp)`（约 L374）。
  3. 选「去营地」→ `SQWait_ToCamp()`（约 L196）：设本地变量 `SQWAITCAMP=1`、
     `SQWAITSLOT`，`MoveGlobal("SQCAMP",Myself,[x.y])` 传送去 `SQCAMP`，并临时清空其
     `DPLAYER` 默认脚本（`quietScript`）。
- 因此该功能对**任何离队成员**生效，包括开局就入队的 Imoen（她有 `IMOEN.DLG`，
  不会被 `keepDialog` 换成 `SQKICK`，但同样会被问、被送去营地）。

## 2. 开局把 Imoen 送去营地为什么出问题

- AR0603 的出口触发 `Waukeen Door` 挂 `TELE0700.BCS`：
  `StartCutScene("cut01")`。
- `CUT01.BCS` 先把队伍传送到 AR0700，然后：
  ```
  ActionOverride("Imoen",SetDialog(""))
  ActionOverride("Imoen",LeaveParty())
  ActionOverride("Imoen",GivePartyAllEquipment())
  ActionOverride("Imoen",DestroySelf())
  CreateCreature("CSIMOEN",[2732.831],SW)
  ```
- `ActionOverride("Imoen", ...)` 只作用于当前区域（AR0700）。Imoen 已被 SadoEE 传到
  `SQCAMP`，找不到她 → 四个动作全部失效。剧情照常播放（日志写「Imoen 被抓」），
  但**真正的 `IMOEN.CRE` 留在营地**（带 `SQWAITCAMP=1`），还有原装备与 `IMOEN.DLG`，
  并被 `respace` 一直排在篝火旁；之后与后续剧情的 Imoen 并存，出现重复/冲突。

## 3. 处理方式：只屏蔽 AR0602/AR0603 里的 Imoen

在 `override/M_SQWAIT.lua` 上做文本补丁（SadoEE v1.0.20 的代码用 marker 校验，
匹配不到时打印警告并跳过）：

1. 插入 `sqwait_blocked(sp)`：`sp.m_resref:get()` 为 `IMOEN`（`CGameSprite.m_resref`）
   且 `EEex_Area_GetVisible().m_resref:get()` 为 `AR0602` 或 `AR0603` 时返回 true。
2. `tick()` 登记 `T.pending[id] = now` 前检查：`if alive(sp) and not sqwait_blocked(sp) then`
   —— 在这两个区域里连「要不要去营地」都不问。
3. `tick()` 处理 pending、真正询问前的条件追加 `or sqwait_blocked(sp)`（边界兜底）。
4. `SQWait_ToCamp()` 开头加 `if sqwait_blocked(sp) then ... return end`，绝不 `MoveGlobal`。

效果：

- 在 AR0602/AR0603 踢掉 Imoen：不会弹营地等候，她留在原地；其它队友、其它区域不受影响；
  之后章节（含救回 Imoen 后）仍可正常用营地等候。
- 只认 `IMOEN` 这个 CRE resref，玩家自建同名角色不受影响。
- 不做旧存档兜底（D 方案）：已经送去营地的旧存档不会被自动清理。

安装顺序：SadoEE 先装、gsConfigIA 后装；若之后重装/升级 SadoEE 覆盖了
`M_SQWAIT.lua`，重装 gsConfigIA 该组件即可重新打上。

## 4. 验证（2026-12-23，WeiDU 25100 沙箱，未进游戏）

- 沙箱（`.qwen/tmp/weidu_u005/game`）override 放入 SadoEE v1.0.20 原始 `M_SQWAIT.lua`，
  重装组件 4：日志打印「屏蔽 AR0602/AR0603 中的 Imoen 去营地」，`sqwait_blocked` 出现 4 处
  （定义 + 三处拦截），无警告；`luac52 -p` 语法检查通过（Lua 5.2）。
- 再重装一次：结果相同（WeiDU 卸载回滚后再打补丁，不叠加）。
- 没有 SadoEE 的 `M_SQWAIT.lua` 时走「找不到，跳过」分支，不影响安装。
- 未进游戏实测（需进 AR0602 踢 Imoen 确认不弹营地询问）。
