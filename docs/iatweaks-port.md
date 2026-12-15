# Improved Anvil Rebalance → gsConfigIA 移植方案

来源：`ImprovedAnvilRebalance/IATweaks` v1.1（**只读参考源**，不拷代码、不改它）。
目标是把它里面「任务线对任意主角开放」这部分重做进 gsConfigIA 的 **b 关卡**单元，并补上
IATweaks 没做到的部分。

本方案分**两层**，可以分别验收、分别上线：

| 层 | 内容 | 现状（IATweaks） | 风险 |
|---|---|---|---|
| **b1** | 任务线解禁：把「法师 / 游侠」这类**职业类**门槛拆掉（吉普赛、利马克、微光、善恶丑），并让任务奖励不再被没收 | 300/301 开任务线、302 开掉落、303 开部分锻造与对话，合计约九成；球体熔炉/学徒链对非法师仍是死的（见 1.5） | 低：只删判定，不加内容 |
| **b2** | kit 专属大线解禁：《The Old Ones》（死灵法）、《The Ancient Secret of Suldanesselar》（浪人） | **0**，源码注释明确写着「保持专属」 | 高：BCS + DLG + 物品三处一起改，牵动剧情分支 |

## 0. 上游实装核对（2026-12-15 结论）

参考组件：`Setup-IATweaks.tp2` 里 `GROUP @3`（bulian's tweaks）的四个组件——300 `@60`、301 `@61`
（任务线）、302 `@62`（非必需职业/宗派掉落）、303 `@63`（法师/游侠专属奖励与制作物品），
都带 `REQUIRE_PREDICATE (MOD_IS_INSTALLED ~ImprovedAnvil/Setup-ImprovedAnvil.tp2~ ~0~)`。
手法一律是 `COPY_EXISTING` + `DECOMPILE_AND_PATCH` + `REPLACE_TEXTUALLY`（303 另有两处
`REPLACE_BCS_BLOCK` 与一个 ITM 可用性位修改），不改剧情文本。

在 IA v7.0 的脚本上用 WeiDU 装 300+301、按反编译文本统计门槛数量（改前 → 改后）：

| 文件 | 门槛 | 数量 |
|---|---|---|
| `AR0300`（码头·利马克） | 法师 | 2 → 0 |
| `AR0411`（位面球） | 法师 | 21 → 17（只拆掉 4 个吉普赛块） |
| `AR0411` | 死灵法 kit | 5 → 5 |
| `AR1401`、`AR1106`、`S!rune1`、`AR0404` | 游侠 | 全部 → 0 |
| `AR1107`（游侠小屋） | 游侠 / 浪人 | 4 → 1 / 1 → 0 |
| `AR1100`（乌玛丘陵） | 游侠 / 浪人 | 9 → 1 / 7 → 0 |
| `AR0500`、`AR0511`、`AR0705`、`ARia18` | 游侠 / 浪人 | 全部 → 0 |
| `BALDUR`（全局脚本） | 游侠 | 4 → 3（正向删、**反向 `!Class` 特意保留**） |

`AR1100` 的 1 处与 `AR1107` 的 1 处在 302 里处理（见 1.3），303 再补锻造与物品侧。
由此得到三条对移植方案有直接影响的结论：

1. **300 只拆到「吉普赛」为止。** `AR0300` 的利马克两处法师判定虽然删了，但那两块还要
   `PartyHasItem("S!robe01")` + `Global("Iarobeforged","GLOBAL",1)`（死灵法法袍「学徒的记忆」），
   非死灵法实际仍触发不了。`AR0411` 剩下的 17 处法师门 = 4 处 Old Ones + 13 处
   ROTA 熔炉 / `Apprenti` 法袍 / 珠宝匣（IA 文档里的「扩展法师据点」，本来就只给单职业法师/术士）。
2. **301 只拆到第 2–3 章为止。** `AR2800`、`AR2806`（幽暗地域）、`AR4500`（苏丹尼塞拉）、
   `AR0310`、`AR1514`、`AR0334` 这些浪人门一个都没碰。
3. **任务与奖励分在四个组件里，上游只放开了一部分。** 302 管掉落（`AR3017` 金腰带、`AR1514`
   卷轴、`AR0410` 球体卷轴、`BALDUR` 计数器、`AR1100` 精灵、`AR1107` 药水台），
   303 管制作（`AR0310`、`AR1514` 斗篷 + ITM 位、`pirmur01` 甲、`AR3014`、球体熔炉两块、
   `BOTSMITH`/`WSMITH01` 的 `clck29` 与死灵法护符分支、以及清空 `BALDUR`/`BALDUR25` 销毁
   `S!robe01` 的块）。但 `BALDUR` 里「非游侠就没收 `S!axe02`/`S!axe03`/`S!leat05`」的 `OR(…)`
   分支 301 特意保住、303 也没动，所以**非游侠做完善恶丑，这三件仍会被收走销毁**——这是
   b1 唯一真正需要补的奖励侧缺口。

## 1. 第 1 层 b1：任务线解禁（职业泛化）

### 1.1 目标

- 任何主角都能推进：吉普赛线 + 利马克遭遇战；微光的秘密；善恶丑（第 2–3 章）。
- 任务物品不再因为「不是游侠」被没收。
- 不改变任何剧情文本、不新增遭遇、不动敌人数值。

### 1.2 范围与改法

| 文件 | 门槛 | 处理 |
|---|---|---|
| `AR0300.bcs` | `Class(Player1,MAGE_ALL)` ×2 | 删（与 IATweaks 相同） |
| `AR0411.bcs` | 吉普赛 4 个块：`Class(MAGE_ALL)` + `!FIGHTER/!THIEF/!CLERIC` | 整块删 |
| `AR0411.bcs` | Old Ones 4 块（带 `Kit(NECROMANCER)`） | **b1 不动**，留给 b2 |
| `AR0411.bcs` | ROTA 熔炉 9 块 + 学徒进度 4 块 | **b1 不动**，见 1.5（据点单元） |
| `AR1401.bcs`、`AR1106.bcs`、`S!rune1.bcs`、`AR0404.bcs` | `Class(Player1,RANGER_ALL)` | 删全部正向判定（这几个文件里没有否定式） |
| `AR1107.bcs` | `Class(RANGER_ALL)` ×4、`Kit(VAGRANT)` ×1 | 删（含药水台那处，上游 302 也是这么做的） |
| `AR1100.bcs` | `Class(RANGER_ALL)` ×9、`Kit(VAGRANT)` ×7 | 删（含 `S!dryad` 那处，上游 302 也删了） |
| `AR0500.bcs`、`AR0511.bcs`、`AR0705.bcs`、`ARia18.bcs` | `Kit(VAGRANT)` / `Class(RANGER_ALL)` | 删；`AR0705` 是 `OR(2) GlobalLT(...) !Kit(VAGRANT)`，**只去掉 `!Kit` 与 OR 外壳、保留 `GlobalLT`** |
| `BALDUR.bcs`、`BALDUR25.bcs` | 正向 `Class(RANGER_ALL)` 与反向 `!Class(RANGER_ALL)` 混杂 | 正向删；反向 `!Class` 这一批要**逐块判断**，见 1.3 |

### 1.3 奖励侧：上游四个组件怎么分工，b1 补哪一块

先更正一个容易看漏的点：IATweaks 的奖励侧不在 301 里，而在 302 / 303 两个组件里。

| 组件 | 覆盖 | 备注 |
|---|---|---|
| 302 `@62` 非必需职业/宗派掉落 | `AR3017` 金腰带、`AR1514` 卷轴、`AR0410` 球体卷轴（四条 class 全删）、`BALDUR` 卷轴计数器、`AR1100` 的 `S!dryad`、`AR1107` 药水台 | 实测装后 `AR0410` 已无任何 class 门 |
| 303 `@63` 法师/游侠专属奖励与制作 | `AR0310` 红珊瑚、`AR1514` 斗篷 + `s!clck03.itm` 的 `0x2b/0x2d` 位、`pirmur01` 甲、`AR3014` 石榴石、`AR0411` 球体熔炉（两块）、`BOTSMITH`/`WSMITH01` 的 `clck29` 与死灵法护符分支、清空 `BALDUR`/`BALDUR25` 销毁 `S!robe01` 的块 | 球体熔炉那块**没完全生效**，见 1.5 |

所以 b1 真正要补的只剩一处：

- `BALDUR.bcs` / `BALDUR25.bcs`：`OR(...) !Class(Player1,RANGER_ALL) ...` + `PartyHasItem("S!axe02"/"S!axe03"/"S!leat05")`
  → `TakePartyItem` + `DestroyItem`。301 用 placeholder 三段替换**特意保住了这个否定式**，303 只清了
  `S!robe01` 那一块，所以非游侠做完善恶丑，这三件仍会被收走销毁。b1 要把这几个 `OR` 里的
  `!Class(Player1,RANGER_ALL)` 一并去掉，否则「放行任务但没收奖励」。

### 1.4 不做的

- 不动 kit 专属大线（留 b2）。
- 「扩展法师据点」单独立项，见 1.5。

### 1.5 扩展法师/术士据点：能全职业通用吗

**IA 的实现方式决定了答案是「技术上可以，但不是删掉 class 行就完事」。**

先看 IA 改了什么：原版 `AR0411` 里 **一个 `Class()` 判定都没有**，原版据点流程靠
`MageStrongHoldDone`、`GettingApprentices`、`Graduation*`、`ApprenticeWorkshop` 这些全局变量 +
对话推进；IA 把这块整段替换成自己的状态机，用 `Class(Player1,MAGE_ALL)` +
`!FIGHTER/!THIEF/!CLERIC/BARD`（有的块还带 `Class(SORCERER)`、`Kit(NECROMANCER)`）来分档。
**关键在于：这些门只看「职业」，从不看「你是否拥有这个据点」**（IA 的脚本里没有
`MageStrongHoldDone` / 归属判定）。

具体门槛：

| 位置 | 块数 | 内容 |
|---|---|---|
| `AR0411` 熔炉成功率网格 | 9 | `Iarotaforge` 0→1 的九种分支：纯法师 `WIS>17`、非死灵法、WIS<18、非人类牧师、术士、人类兼职…… |
| `AR0411` 学徒进度 | 4 | `Iarotaforge=1` 之后推进 `Apprenti` 13→20（法袍 `S!clck29`、`DropRobeApprenti`） |
| `AR0410` 导航室卷轴 | 2 | 每 7 天往 `Container 1` 塞 4~8 张 6–9 级卷轴（`LavokOutside>0` + `IaMageScrollsActive`） |
| `BOTSMITH`/`WSMITH01` | 各 2 | 用 `clck29` 打造 Apprenti 法袍 / 维康尼亚法袍 |

上游 302 / 303 的实际效果（在装了 300+301+302+303 的测试环境里量的）：

- `AR0410`：4 条 class 门全删 → **卷轴收益对所有主角生效**。
- `AR0411`：原本 21 处 `Class(MAGE_ALL)`（4 吉普赛 + 4 Old Ones + 13 熔炉/学徒）→ 剩 **15 处**；
  13 块熔炉/学徒里只删掉 2 块。原因有两个，都是模式写法问题：
  - 303 的第一块用 `Kit(LastSeenBy(Myself),MAGESCHOOL_NECROMANCER)` 匹配，而实际脚本是
    `Kit(Player1,MAGESCHOOL_NECROMANCER)`，**9 块网格一条都没匹配上**；
  - 303 的第二块要求 `Class(MAGE_ALL)` 紧接 `Global("Iarotaforge","AR0411",1)`，但其中两块
    中间隔着 `Global("Apprenti",...)`，所以只删掉 2 块、留下 2 块。

**所以现状是**：装了 IATweaks 全套，非法师主角能拿球体卷轴、能在克伦威尔/凯斯皮纳那里打造
法袍，但 **`Iarotaforge` 永远不会置 1 → 学徒/熔炉链整条是死的**（包括 `S!robe01` 法袍的来源）。
这也解释了为什么 303 的标题写着「对所有主角开放」而实际只做到一半。

**要真正做成全职业通用，需要**：

1. 把 `AR0411` 剩下的 13 块（9 网格 + 4 学徒）全部拆掉；
2. 重排成功率语义——现网格是按「纯法师 / 术士 / 人类兼职 / 其他兼职」四档给的成功率，
   拆掉 class 行后只剩 `CheckStat(WIS)` + `RandomNum`，战士 WIS 18 会落到「1/8 成功」那一档、
   WIS<18 落到「3/4 成功」那一档，反而**比纯法师更容易**，必须显式重写；
3. 锻造对话（`BOTSMITH`/`WSMITH01` 的 `clck29` 分支）与 `S!robe01` 的清理块要跟着开——
   303 已经做了这两处，可以直接照抄做法；
4. 决定 `AR0410` 的卷轴收益要不要**加归属检查**：现在它是「谁进导航室谁领」，13 张高级卷轴
   每 7 天一次，等于把据点特权变成路过的白给。

**和「全部据点」类 mod 的关系**：

- 那类 mod 改的是**认领**（据点对话、`MageStrongHoldDone` 一类全局变量），不会去动 IA 的
  区域脚本。所以「非法师 + 全部据点」拿到的是一间**空壳球体**：能进、能认领，但 IA 的熔炉/
  学徒/卷轴照样被 `Class(MAGE_ALL)` 挡住（除非另有 302 把 `AR0410` 打开）。
- 反过来，如果我们按上面把 class 门全拆了，**就不需要「全部据点」**——因为 IA 这套内容本来
  就不检查归属，任何走进球体的队伍都会触发。想保留「据点主人专属」的话，反而要**自己加**
  一个归属判定。
- 两者要一起用才有「非法师认领球体 + 完整学徒剧情」的效果：全部据点负责认领与剧情入口，
  我们负责拆 IA 的门。少一个都只有一半。
- 兼容性风险：IA 删掉了原版 `MageStrongHoldDone` 那套流程，只保留 `mgapfix.d` 等少数引用；
  第三方据点 mod 若依赖这些原版全局变量，可能与 IA 的球体剧情冲突。这一条只能实机验。

## 2. 第 2 层 b2：kit 专属大线解禁

### 2.1 The Old Ones（死灵法）

今天 IA 的入口条件叠了五层：`Class(MAGE_ALL)` + `!FIGHTER/!CLERIC/!THIEF` +
`Alignment(MASK_GOOD)` + `Kit(MAGESCHOOL_NECROMANCER)` + `Reputation(Player1,20)`，
后面还要 `HasItemEquiped("S!robe01")` + `Global("Iarobeforged","GLOBAL",1)` + `Chapter>5`。

| 位置 | 数量 | 说明 |
|---|---|---|
| `AR0411.bcs` | 4 | 出生（`Iaoldonespawn` 0/1/2）+ `Iaoldonejob=5` 的 `S!morid2` |
| `AR0809.bcs` | 1 | 章节后期的死灵法专属内容 |
| `AR2802.bcs` | 3 | `Container 4` 上锁 / 解锁 / 放 `S!misc50` |
| `AR2811.bcs` | 1 | 同上系列 |
| `AR3014.bcs` | 1 | `Container 1` 放 `S!book01` |
| `AR0602.bcs`、`AR0711.bcs` | 各 1 | **反向判定** `!Kit(NECROMANCER)`，删了会改掉「非死灵法」的替代分支，要逐条看上下文 |
| `cespy.d` / `crom.d` | 4 / 2 | 锻造对话：`S!clck04`/`S!amul05`/`S!amul06` 分支要求法师 + 死灵法 kit |
| `iaorcus.d` | 2 | `!Kit(NECROMANCER)` / `Kit(NECROMANCER)` 的分支选择 |

`iaoldonejob` 的判定还牵动 `iaspy4.d` 等对话里的演出分支（纯 flavor，不必改）。

### 2.2 The Ancient Secret of Suldanesselar（浪人）

| 位置 | 数量 | 说明 |
|---|---|---|
| `AR4500.baf` | 1 | `Class(RANGER_ALL)` + `!Class(CLERIC_ALL)` + `Kit(VAGRANT)` + `Iammirrorjob=6` → 生成 `S!wetlan` |
| `AR2800.baf` | 2 | 解锁 `Door07`（要 `S!misc53`）、定时生成 `S!spy6` |
| `AR2806.baf` | 5 | 容器放 `S!misc57`、`S!misc58` 过场、后续触发 |
| `AR0334.baf`、`AR4500.baf` | 各 1 | `Global("Iamvagrant","GLOBAL",2)` 分支 |
| `cespy.d` / `crom.d` | 2 / 2 | 珊瑚甲锻造：`Class(RANGER_ALL)` + `Kit(VAGRANT)` + 三件任务物品 |
| `AR0310.baf`、`AR1514.baf` | 各 1 | 职业限定掉落池（`S!misc34`、`S!clck03`） |
| `BALDUR.bcs` / `BALDUR25.bcs` | 若干 | 同一批「没收」分支（`S!leat05` 等） |

### 2.3 b2 的实施纪律

1. **三处必须一起改**：BCS 门 + DLG 分支 + 物品可用性。只删 BCS 门会让任务在对话处卡死
   （锻造分支永远是「你不是死灵法/浪人」那一条）。
2. **反向判定单独评审**：`AR0602` / `AR0711` / `iaorcus.d` 的 `!Kit(...)` 是「给非该 kit 的另一套
   演出」，删掉等于让所有人走 kit 分支，需要逐条确认不会引用不存在的物品/变量。
3. **数值与能力不做补偿**：非死灵法主角没有死灵法的法术位与 kit 加成，任务本身按「能进、
   能推进」为准，不调整敌人强度（IA 的平衡本来假定玩家有对应 kit）。
4. **奖励是否也放开**要单独决定：`S!robe01`（法袍）现在同时是 Old Ones 的**入场券**和奖励，
   放开任务就必须先解决「谁给你法袍」——建议做法是保留物品存在、把「装备法袍」改为
   `PartyHasItem` 而不是 `HasItemEquiped`，避免非法师主角无法装备而卡住。

## 3. 落到 gsConfigIA 的哪一层

- **b1 走 `components/base/b_areas.tpa`**：b 还是占位，语义就是「关卡/遭遇/奖励」，正好匹配。
- **b2 视发布节奏二选一**：
  - 若 b1、b2 同版发布 → 一起写进 `b_areas.tpa`。
  - 若 b1 先发布（`base.mrk` 已产生）→ b2 必须做成 `components/upgrade/uNNN_iatweaks_quests.tpa`，
    因为基础部分发布后冻结。
- 两层都放在**同一个开关下**（IA 未装整段跳过），但 b2 建议单独一个开关
  （`gs_iatweaks_deep = 0/1`），便于玩家只接受 b1。

## 4. 实现约定

1. **守卫**：`ACTION_IF MOD_IS_INSTALLED ~ImprovedAnvil/Setup-ImprovedAnvil.tp2~ 0 AND FILE_EXISTS_IN_GAME ~AR0411.bcs~`，
   否则 `PRINT` 一行后整段跳过。单个文件缺（例如别人改了名）时只跳过该文件并
   `PRINT` 警告，不 FATAL。
2. **不整文件替换**：一律 `COPY_EXISTING … DECOMPILE_AND_PATCH … REPLACE_TEXTUALLY`。
3. **模式写法**：`REPLACE_TEXTUALLY` 对空白**严格敏感**——WeiDU 反编译的 BAF 是每行 2 空格缩进，
   匹配失败**不报错**、安装照样显示成功（IATweaks 就是靠手打 2 个空格才匹配上）。
   统一规矩：
   - 单行能定位的，只用单行（`~Class(Player1,RANGER_ALL)~`）。
   - 需要跨行时，用 `[ %TAB%%LNL%%MNL%%WNL%]+` 拼，不写字面换行。
   - 需要整块删时，宁可多写几条单行替换，不要用一个大字符串赌格式。
4. **安装后自检**：每处理一个文件，安装期 `READ_2DA`/`COUNT_REGEXP` 统计关键判定剩余条数
   （例如 `AR1100` 的 `Class(Player1,RANGER_ALL)` 期望 0、`AR0411` 的吉普赛块期望 0），
   与预期不符时 `PRINT` 明确警告——把 IATweaks 那种「静默失效」变成可见问题。
5. **与 IATweaks 并存**：如果玩家也装了 IATweaks 的 300/301/302/303，两边的替换是幂等的
   （第二次匹配不到）。但 gsConfigIA 应排在 IATweaks **之后**，并且文档里建议玩家
   **不必重复装这四个组件**。

## 5. 验证方式

- 本机可做（沙箱，不碰游戏目录）：用真实 `chitin.key` + `lang/` + 目标 BCS 搭一个临时目录，
  WeiDU 装完再用 `ni decompile` 数门槛，与本文第 0 节的基线表比对；逐文件 `--parse-check` 过语法。
- 不能做：进游戏跑任务线、验证对话分支与奖励发放——那些只能在实机上验。

## 6. 待定项

- b1 与 b2 是否作为两个可选子组件（玩家可能只想要 b1）。
- b2 的奖励策略：`S!robe01` 改为 `PartyHasItem`，还是干脆给非死灵法补一件可装备的等价物品。
- 「扩展法师据点」（1.5）要不要做成独立单元、默认关：
  - 只放 `AR0410` 卷轴（等于上游 302）——风险最低，但把据点特权变成路过的白给；
  - 放熔炉/学徒（13 块全拆 + 重排成功率 + 开锻造对话）——玩家能玩到整条线，但需要实机验；
  - 是否给这些内容**加一个归属判定**（`Global("MageStrongHoldDone","AR0411",2)` 或自建变量），
    让它只对据点主人生效，而不是对所有访客。
- 「全部据点」类 mod 与 IA 球体剧情的兼容性：IA 删了原版 `MageStrongHoldDone`/`Graduation*`
  那套流程，第三方据点 mod 若依赖它们可能冲突——这条只能实机验。
