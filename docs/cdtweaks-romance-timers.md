# cdtweaks #3176 罗曼史对话计时器还原

> 记录日期：2026-12-23
> 相关组件：`~CDTWEAKS\SETUP-CDTWEAKS.TP2~ #9 #3176 // 延长/缩短罗曼史对话触发间隔: v18`
> 实装位置：`gsConfigIA/components/upgrade/u005_20261223.tpa` 的
> `u005_20261223_romance_timer_restore`

## 1. cdtweaks #3176 做了什么

源码在 `cdtweaks/lib/comp_3176.tpa` + `comp_3176_prompts.tpa`：

1. 安装时询问一个 **20–500** 的整数百分比（`romance_speed_factor`，可写在
   `cdtweaks.txt` 配置里或用 batch 文件跳过提问），交互安装时输入值会落在
   `weidu_external/cdtweaks/backup/3176/READLN.3176.TEXT`（本机 bgt 是 `~~~~~20~~~~~`，
   即 20%）。
2. 对 8 名罗曼史 NPC 的 **SoA + ToB** 脚本和对话（bcs / 主对话 / 闲聊对话 / 入队对话）
   逐个 `COPY_EXISTING ... DECOMPILE_AND_PATCH`，用正则把
   `RealSetGlobalTimer("变量","作用域",时间)` 与 `SetGlobalTimer(...)` 的第三个参数替换为：

   ```
   时间 = floor((原时间 * 百分比) / 100)
   ```

   （原时间如果是 `ONE_DAY`、`TWELVE_HOURS` 这类 `GTIMES.IDS` 符号，先转成数字再乘，
   替换后写成数字；WEIDU 重新编译/反编译时又会把能匹配的数字显示回符号）。
3. 变量与文件表格（`cd_romances_timers`）：
   - SoA：`aerie`→`aerieromance`、`anomen`→`anomenromance`、
     `dorn`→`dornlovetalkstimer`、`hexxat`→`hexxatlovetalkstimer`、
     `jaheira`→`jaheiraromance`、`neera`→`neeralovetalkstimer`、
     `rasaad`→`rasaadlovetalkstimer`、`viconia`→`viconiaromance`
   - ToB：`aeri25`→`aerieromance`、`anom25`→`anomenromance`、
     `dorn25`→`dorntoblovetalkstimer`、`hexxa25`→`hexxattoblovetalkstimer`、
     `jahe25`→`jaheiraromance`、`neer25`→`neeratoblovetalkstimer`、
     `rasa25`→`rasaadtoblovetalkstimer`、`vico25`→`expviconiaromance`
   - 每个 NPC 4 个文件：`<bcs>`、`<主对话>`、`b<主对话>`、`<入队对话>`
     （如 Aerie：`aerie.bcs` / `aerie.dlg` / `baerie.dlg` / `aeriej.dlg`）。

本机 bgt 实测（cdtweaks 20%）：受影响数值举例：

| 原值 | 改后 | 说明 |
|---:|---:|---|
| 2500 | 500 | Aerie / Anomen 等主计时器 |
| 3200 | 640 | Aerie |
| 10 (`TWO_MINUTES`) | 2 | 各 NPC 短计时 |
| 30 (`FIVE_ROUNDS`) | 6 | 各 NPC 短计时 |
| 7200 (`ONE_DAY`) | 1440 | Aerie / Anomen / Viconia 对话 |
| 5400 (`EIGHTEEN_HOURS`) | 1080 | Dorn / Hexxat / Neera / Rasaad 对话与 ToB 脚本 |
| 3600 (`TWELVE_HOURS`) | 720 | Anomen / Jaheira / Rasaad 等 |
| 36000 (`FIVE_DAYS`) | 7200 | Jaheira |
| 1 | 0 | Jaheira 三处，被 `floor(1*20/100)=0` 截断 |

共命中 **28 个文件、258 处**计时器调用（其中 `jaheira.bcs` 14 处、`neeraj.dlg` 50 处、
`dornj.dlg` 48 处、`hexxatj.dlg` 36 处、`rasaadj.dlg` 34 处等）。

## 2. 能不能用 patch 恢复？结论与注意点

**可行**，而且比卸载 cdtweaks 组件安全：WeiDU 卸载 #3176 会把这些文件整份回滚到它安装前的
备份，从而连带丢掉之后其它 mod（SadoEE、gsConfigIA 的 NPC 定制等）对同一文件的修改。
Patch 方式只改回这些计时器的第三个参数，不动其它内容。

注意点：

- **截断不可逆**：`floor(原值 * 百分比 / 100)` 丢失余数；按 `ceil(当前值 * 100 / 百分比)`
  反推取最小原值（本机 20% 时原值除 Jaheira 的 1 外都是 5 的倍数，反推精确）。当前值为 0
  且百分比 < 100 时按 1 处理（对应 Jaheira 的 1 秒被截成 0）。
- **百分比来源**：读 `weidu_external/cdtweaks/backup/3176/READLN.3176.TEXT`（在文件里找
  20–500 之间与内容匹配的数字）。若 cdtweaks 是通过 `cdtweaks.txt` 配置或 batch 静默安装的，
  这个记录文件可能不存在，此时跳过并打印提示（可后续手工扩展为读配置）。
- 只处理 **SoA / ToB** 的 8 名 BG2 罗曼史 NPC；BGEE/EET 的 BG1 罗曼史（Dorn/Neera/Rasaad
  在 BG1 的 `%eet_var%` 文件）不在本次范围。
- 百分比为 100 时无需恢复，跳过。
- 重复安装 gsConfigIA 升级组件时，WeiDU 会先回滚上一次安装（还原到安装前状态）再重跑，
  因此不会二次叠加。

## 3. 实装：`u005_20261223_romance_timer_restore`

1. 若 `weidu_external/cdtweaks/backup/3176/READLN.3176.TEXT` 存在，循环 20–500 用
   `FILE_CONTAINS_EVALUATED`（`[^0-9]<i>[^0-9]`）读出百分比；没有则打印「未装 cdtweaks #3176
   或非交互安装，跳过」。
2. 百分比有效且 ≠100 时，对表里 28 个文件逐一：

   ```
   COPY_EXISTING ~<file>~ ~override~
     DECOMPILE_AND_PATCH BEGIN
       REPLACE_EVALUATE CASE_INSENSITIVE
         ~\(RealSetGlobalTimer\|SetGlobalTimer\)("\(<变量>\)","\([^"]+\)",\([^)]+\))~ BEGIN
           // 时间可能是数字或 GTIMES 符号，统一取数字
           SET gs_u005_rom_t = ...（IS_AN_INT 判断 / IDS_OF_SYMBOL ~GTIMES~）
           SET gs_u005_rom_t = ((gs_u005_rom_t * 100) + (factor - 1)) / factor   // ceil 反推
           PATCH_IF (gs_u005_rom_t = 0) AND (factor < 100) BEGIN SET gs_u005_rom_t = 1 END
           SET gs_u005_rom_cnt = gs_u005_rom_cnt + 1
         END ~%MATCH1%("%MATCH2%","%MATCH3%",%gs_u005_rom_t%)~
       PATCH_IF (gs_u005_rom_cnt > 0) BEGIN PATCH_PRINT ... END
     END
   BUT_ONLY_IF_IT_CHANGES
   ```
3. 文件清单（28 个，均带 `FILE_EXISTS_IN_GAME` 守卫）：
   `aeri25.bcs`、`aerie.bcs`、`aerie.dlg`、`baerie.dlg`、
   `anom25.bcs`、`anomen.bcs`、`anomen.dlg`、
   `dorn.bcs`、`dorn25.bcs`、`dorn25j.dlg`、`dornj.dlg`、
   `hexxa25.bcs`、`hexxa25j.dlg`、`hexxat.bcs`、`hexxatj.dlg`、
   `jahe25.bcs`、`jaheira.bcs`、
   `neer25.bcs`、`neera.bcs`、`neera25j.dlg`、`neeraj.dlg`、
   `rasa25.bcs`、`rasaa25j.dlg`、`rasaad.bcs`、`rasaadj.dlg`、
   `vico25.bcs`、`viconi.dlg`、`viconia.bcs`。

## 4. 验证（2026-12-23，WeiDU 25100 沙箱安装级，未进游戏）

- 在沙箱（`.qwen/tmp/weidu_u005/game`）拷入 bgt override 的 28 个已缩放文件与
  `READLN.3176.TEXT`（20），重装组件 4：日志打印「按 cdtweaks 3176 的百分比 20 反向换算」，
  28 个文件分别恢复 1–50 处，合计 258 处；组件安装成功、无 PATCH_WARN。
- `ni` 逐文件对比：25 个有 cdtweaks 备份的文件，恢复后的计时器数值多重集与备份原值完全一致
  （含 `jaheira.bcs` 的 `1`）；没有备份的 `hexxatj.dlg` / `neera25j.dlg` / `rasa25.bcs`
  恢复为 `EIGHTEEN_HOURS`（5400）。
- 再重装组件 4 一遍，`ni` 复核 28 个文件仍为同一组还原值（WeiDU 回滚后再跑，无二次叠加）。
