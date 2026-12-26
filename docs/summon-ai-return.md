# 召唤物 / 盟友回返 AI（Iamoving）缓冲与遇敌中断

> 2026-12-25 实装进 `u007_20261225_summon_ai_return_buffer`。给 Improved Anvil 26 个玩家方
> 召唤 / 盟友脚本的 `Iamoving` 回返状态机加 12 秒无敌人缓冲，并让走回途中遇敌立刻停下交给
> 原攻击块接战。

## 1 背景

IA 的召唤 / 盟友脚本（`ImprovedAnvil/scripts/common|spiders|undead`）用 LOCALS 变量
`Iamoving` 管理「走回玩家身边」：

- 没敌人 → `SetGlobal("Iamoving","LOCALS",1)`；
- 返回块 → `MoveToObject(Player1)`（玩家不在本区则 `MoveToObject(LastSummonerOf(Myself))`）；
- 看到敌人 → 唤醒块把 `Iamoving` 清 0。

玩家方脚本共 26 个：
`S!skelsu`、`S!skelr2`、`S!spidsu`、`S!swansu`、`S!deva`、`S!devae`、`S!devag`、
`DEVAGOOD`、`S!planet`、`PLANGOOD`、`S!djinn`、`S!cerebu`、`S!berser`、`S!berseh`、
`S!clhun`、`S!clsha`、`S!allyc4`、`S!alsuc1`~`S!alsuc4`、`S!alsup1` / `3` / `4`、
`S!alsus1` / `3`。
同模板的 8 个 NPC / 遭遇 / 怪物脚本（`MORSWORD`、`S!elepri`、`CBEAR`、`ETTERCAP`、
`NYMPH`、`DJINNI01`、`EFREET01`、`S!trgua`）不改。

「要真走到玩家身边才听新指令」由三层叠加造成：

1. 攻击块都带 `ActionListEmpty()`，`MoveToObject` 跑完前一直为假；
2. `S!clhun` / `S!clsha` 连「看到敌人 → `Iamoving=0`」的唤醒块也带 `ActionListEmpty()`，
   走路期间根本不会触发；
3. 其它脚本唤醒后也没清动作列表，旧的 `MoveToObject` 还挂在队列里继续走。

## 2 改动（`u007_20261225_summon_ai_return_buffer`）

用 `COPY_EXISTING ~S!xxx.bcs~ ~override~ DECOMPILE_AND_PATCH` 逐脚本文本替换（WeiDU 的解压
BAF 在内存中用 LF，多行匹配要用 `%LNL%`；`%WNL%` 匹配不上 LF）：

1. **12 秒缓冲**：每条 `SetGlobal("Iamoving","LOCALS",1)` 启动块动作后追加
   `SetGlobalTimer("GSsumret","LOCALS",12)`（`ni` 反编译显示为 `TWO_ROUNDS`）；
   返回块（`Global("Iamoving","LOCALS",1)` 后紧跟 `!See` / `!Detect(NearestEnemyOf(Myself))`）
   条件里加 `!GlobalTimerNotExpired("GSsumret","LOCALS")`。
   12 秒内看到敌人，原唤醒块会把 `Iamoving` 清 0；敌人消失后重新走启动块并重置计时器，
   等价于「连续 12 秒看不到敌人」。
2. **走回途中遇敌立即中断**：只给**敌人检测**唤醒块（`SetGlobal("Iamoving","LOCALS",0)`）
   后追加 `ClearActions(Myself)`；清掉移动动作、`Iamoving` 归 0，下一 AI 周期由原攻击块按
   各自过滤条件（`SCRIPTINGSTATE6`、`immune2/3/4`、`RESIST*` 等）接战。
   `CombatCounter(0) + See([PC]) + Range(LastSeenBy(Myself),6/8)` 的「玩家靠近算归队」唤醒块
   **不**追加 `ClearActions`，以免改变原本「走到距玩家 6/8 格即停」的停靠距离。
3. **`S!clhun` / `S!clsha` 唤醒块去掉 `ActionListEmpty()`**：仅去掉「看到敌人」块上的那 1 处，
   保留「玩家靠近」块上的原样。
4. **自检**：每脚本 `COUNT_REGEXP_INSTANCES` 校验
   `SetGlobal Iamoving 1` = `SetGlobalTimer("GSsumret"` 数；
   `SetGlobal Iamoving 0` 块数 = `ClearActions` 数 + 1（1 个玩家靠近块）；
   返回块数 = `!GlobalTimerNotExpired("GSsumret","LOCALS")` 数；不符时 `PATCH_WARN`。
   未装 IA（找不到 `S!skelsu.bcs`）或单个脚本不存在时跳过；脚本已含 `GSsumret` 时跳过。

## 3 验证（WeiDU 25100 沙箱）

- 沙箱复制本机 `override` 的 26 个 BCS、`override/*.ids` 与 `data/Patch2.bif`（否则缺
  `SPLSTATE.IDS` 会让 WeiDU 报 `get_ids_map` 错误），u001–u006 标记齐全后装组件 6：
  `SUCCESSFULLY INSTALLED`，u007 无 `PATCH_WARN`。
- 26 个脚本反编译逐项检查：启动块与 `GSsumret` 数量一致（`S!deva` / `S!devae` / `S!planet`
  各 3，其余 2）、每脚本 1 个敌人唤醒块带 `ClearActions`、1 个玩家靠近块不带、所有返回块
  带 `!GlobalTimerNotExpired("GSsumret","LOCALS")`；`S!clhun` / `S!clsha` 敌人唤醒块已无
  `ActionListEmpty()`。
- WeiDU 反编译原版与改后脚本对比，差异只有新增的
  `SetGlobalTimer("GSsumret","LOCALS",TWO_ROUNDS)` / `!GlobalTimerNotExpired("GSsumret","LOCALS")` /
  `ClearActions(Myself)` 与删掉的 2 处 `ActionListEmpty()`；其余触发与动作不变。

## 4 注意与边界

- 旧档里已经处于 `Iamoving=1` 且没有 `GSsumret` 计时器的召唤物不会卡死：
  `!GlobalTimerNotExpired` 对从未设置过的 timer 返回 true，会按原样走完这一次；下次重新进入
  流程再享受 12 秒缓冲。
- `ClearActions(Myself)` 只在「走回途中敌人检测唤醒」时执行，会清掉当时队列里的动作（就是
  走回移动本身）。
- 玩家靠近（6/8 格）的旧唤醒块与 `Iamoving=2`（`Iaallychase` 60 秒到期）语义未改。

## 5 相关文件

- `gsConfigIA/components/upgrade/u007_20261225.tpa`（`u007_20261225_summon_ai_return_buffer`）
- `ImprovedAnvil/scripts/common/`、`spiders/`、`undead/`（上述 26 个 BAF 源）
- [update-notes.md](update-notes.md)、[architecture.md](architecture.md)、[modifications.md](modifications.md)
