# 任务硬限时放宽（u008_20261227）

> 记录日期：2026-12-27
> 实装位置：`gsConfigIA/components/upgrade/u008_20261227.tpa` 的
> `u008_20261227_timer_npc_personal` / `u008_20261227_timer_buried_ambitions` /
> `u008_20261227_timer_sibel_leather` / `u008_20261227_timer_nalia_keep`。

## 1. 口径

- `SetGlobalTimer` 第三参是游戏秒，按 `gtimes.ids` 换算：**7200 = 1 天**。
- 本次只放宽**超时会失败或离队的硬限时**；任务起始触发（`JanJoined`、`SpawnDannoTimer`）、
  任务阶段触发（`AnomenKnight`、`DegardanSpawn`）、据点后续等待（`Cltiva01Return`、
  `DruidQuest2Begin`）、催促对话（Dorn `OHD_CRASH_WEDDING`）与 7 天据点循环都不改。
- 审判日之剑 `Iajdstime`（7 天）保留不动：全游戏最顶级装备，保留高难度。
- 恋爱计时全部排除。

## 2. 纳入的计时器

| 来源 | 资源 | 计时器 | 原值 | 新值 | 到期后果 |
|---|---|---|---:|---:|---|
| Mazzy 个人任务（救 Pala） | `MAZZYJ.DLG` | `PalaDead` | `200000`（≈27.78 天） | `400000`（≈55.56 天，2 倍） | 无解药则 Pala 死亡、`MazzyNoCure=1`，任务失败；相关脚本另有 Mazzy `LeaveParty()` / `Enemy()` 分支 |
| Jan 个人任务（救 Jaella） | `GERHAR.DLG` | `JaellaDead` | `TEN_DAYS` / `72000`（10 天） | `TWENTY_DAYS` / `144000`（20 天，2 倍） | `JANP.DLG` 到点出现「你来晚了。洁拉已经死了」失败分支；原资源里同一条动作文本有 **4 份**，需一并替换 |
| 《埋藏的野心》 | `IADRUME2.DLG` | `IADruidMeetVerthanTimer` | `SEVEN_DAYS` / `50400`（7 天） | `151200`（21 天；`gtimes.ids` 无 21 天符号） | `BALDUR.bcs` 到点未去见 Verthan → `IADruidFailed=1`，清空任务日志并写失败条目 @5530 |
| 《埋藏的野心》 | `CECHALLE.DLG` | `IADruidMeetDramTimer` | `THREE_DAYS` / `21600`（3 天） | `FOURTEEN_DAYS` / `100800`（14 天） | 未按时前往 → 进入 `IADruidFailed` 失败分支 |
| 《埋藏的野心》 | `AR1700.BCS` | `IaHelterStepsTimer` | `TWO_DAYS` / `14400`（2 天） | `FOURTEEN_DAYS` / `100800`（14 天） | `BALDUR.bcs` 到点不在目标区域 → 进入失败分支 |
| Sibel 任务线 | `S!SIBELB.DLG` | `IaSLeatherTimer`（首次） | `FOUR_DAYS` / `28800`（4 天） | `FOURTEEN_DAYS` / `100800`（14 天） | 首次到期 Sibel 催促；选择再宽限进入第二条计时 |
| Sibel 任务线 | `S!SIBELB.DLG` | `IaSLeatherTimer`（宽限） | `TWO_DAYS` / `14400`（2 天） | `SEVEN_DAYS` / `50400`（7 天） | 再次到期 `B8LeaveForGood`：`LeaveParty()`、带走 `S!sitems`、`EscapeArea()`，离队并中断任务线 |
| Nalia 城堡（德阿尼斯堡） | `KPRUNN01.DLG` | `KeepImportant2`、`KeepImportant3` | `SEVEN_DAYS` / `50400`（7 天） | `FOURTEEN_DAYS` / `100800`（14 天） | `AR1300.BCS` / `AR1304.BCS` 到点未处理 → `RoenalControl=1`、生成 `KPGATE02`，日志 @3039 被锁在城堡外（听任堡垒失守） |

说明：

- Nalia 城堡只改 `KeepImportant2` / `KeepImportant3`；`KeepImportant`（错过与罗诺尔会谈的 7 天计时）
  按用户要求保持原样，不随本次放宽。
- Sibel 同一个 `IaSLeatherTimer` 在 `leat1.d`、`S!sibel.baf` 还有 **6 秒**的正常遇敌计时用法，
  本次只改 `S!SIBELB.DLG` 里的 4 天 / 2 天两条，6 秒用法完全不动。
- 目标文件由其它 mod 提供（`IADRUME2.DLG`、`CECHALLE.DLG`、`AR1700.BCS` 来自 ImprovedAnvil；
  `S!SIBELB.DLG` 来自 SibelNPC）；未安装对应 mod 或找不到目标计时器时跳过并打印提示。

## 3. 实装方式

- 每条计时器都用 `COPY_EXISTING ... DECOMPILE_AND_PATCH`，用正则同时兼容 `gtimes.ids` 符号与
  等价数字（例如 `\(TEN_DAYS\|72000\)`）；替换成目标值（能匹配符号时仍写成数字，WeiDU 编译后
  再由 `ni` 显示为符号，如 `TWENTY_DAYS` / `FOURTEEN_DAYS`）。
- 每个资源独立统计替换前后计数，不符时 `PATCH_WARN`：
  - `PalaDead`：新 1、旧 0
  - `JaellaDead`：新 4、旧 0（原资源 4 份重复动作文本）
  - `IADruidMeetVerthanTimer` / `IADruidMeetDramTimer` / `IaHelterStepsTimer`：各新 1、旧 0
  - `IaSLeatherTimer`：首次新 1、宽限新 1，旧首次 0、旧宽限 0
  - `KeepImportant2/3`：各新 1、旧 0；另确认未改的 `KeepImportant` 仍为 `SEVEN_DAYS` 1 处
- 重复安装时 WeiDU 先回滚组件再重跑，所有计数仍通过。

## 4. 验证（2026-12-27，WeiDU 25100 沙箱，未进游戏实测）

- 沙箱 `.qwen/tmp/u008_sandbox` 放入真实 `override` 的 `UI.MENU`、`MAZZYJ.DLG`、
  `IADRUME2.DLG`、`CECHALLE.DLG`、`AR1700.BCS`、`S!SIBELB.DLG`，并从游戏 BIF 取出
  `GERHAR.DLG`、`KPRUNN01.DLG`；装组件 7（u008）两次，均 `SUCCESSFULLY INSTALLED`、无 `PATCH_WARN`。
- `ni` 核对沙箱输出：
  - `MAZZYJ.DLG`：`PalaDead` = `400000`
  - `GERHAR.DLG`：4 处 `JaellaDead` 全部 `TWENTY_DAYS`
  - `IADRUME2.DLG`：`IADruidMeetVerthanTimer` = `151200`
  - `CECHALLE.DLG`：`IADruidMeetDramTimer` = `FOURTEEN_DAYS`
  - `AR1700.BCS`：`IaHelterStepsTimer` = `FOURTEEN_DAYS`
  - `S!SIBELB.DLG`：`IaSLeatherTimer` 首次 = `FOURTEEN_DAYS`、宽限 = `SEVEN_DAYS`
  - `KPRUNN01.DLG`：`KeepImportant` = `SEVEN_DAYS`（未改）、`KeepImportant2/3` = `FOURTEEN_DAYS`

## 5. 追记（u013_20261231）：游侠据点「食人魔攻城」

| 来源 | 资源 | 计时器 | 原值 | 新值 | 到期后果 |
|---|---|---|---:|---:|---|
| 麦琳第一步任务奖励 | `MAIRYN.DLG` | `OgronAssault`（初期待机） | `FOUR_DAYS` / `28800`（4 天） | `SEVEN_DAYS` / `50400`（7 天） | 到期时 `BALDUR.BCS` 在户外生成戴伦并置 `OgronAttack=1`，由戴伦警告开启真正的截止期限 |
| 戴伦食人魔警告 | `DELON.DLG` | `OgronAssault`（警告后期限，4 处） | `THREE_DAYS` / `21600`（3 天） | `SEVEN_DAYS` / `50400`（7 天） | 到点未在 AR1100 杀满 6 个 `rogron` → `OgronAttack=5`、`RangerProtector=6`，失去据点 |

同时修复原版误判：`AR1100.BCS` 的失败块追加 `Global("GSRngDelonSpoke","GLOBAL",1)`，
`DELON.DLG` 上述 4 处动作在改 `SEVEN_DAYS` 的同时写入该变量；只有戴伦真正说出警告后才允许判超时，
避免 4 天计时在乌玛丘陵（AR1100）到期时被同 tick 误判为「超时失败」。对白 / 日志文本未改。
实装位置：`u013_20261231_ranger_stronghold_fix` + `dlg/u013_ranger_stronghold.d`。
