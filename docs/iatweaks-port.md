# Improved Anvil Rebalance → gsConfigIA 移植方案

来源：`ImprovedAnvilRebalance/IATweaks` v1.1（**只读参考源**，不拷代码、不改它）。
目标是把它里面「任务线对任意主角开放」这部分重做进 gsConfigIA 的 **b 关卡**单元，并补上
IATweaks 没做到的部分。

本方案分**两层**，可以分别验收、分别上线：

| 层 | 内容 | 现状（IATweaks） | 风险 |
|---|---|---|---|
| **b1** | 任务线解禁：把「法师 / 游侠」这类**职业类**门槛拆掉（吉普赛、利马克、微光、善恶丑），并让任务奖励不再被没收 | 300/301 开任务线、302 开掉落、303 开部分锻造与对话，合计约九成；球体熔炉/学徒链对非法师仍是死的（见 1.5），利马克因此实际也开不了（见 1.6） | 低：只删判定，不加内容 |
| **b1.5** | 306 审判日 + 307 德鲁伊《埋藏的野心》：同一批「对任意主角开放」的剩余组件 | 上游把两个组件都做全了；原方案漏看（`GROUP @3` 实际 8 个组件），2026-12-16 补上 | 低：纯删门 + 一处 XP 门槛 |
| **b2** | kit 专属大线解禁：《The Old Ones》（死灵法）、《The Ancient Secret of Suldanesselar》（浪人） | **0**，源码注释明确写着「保持专属」 | 高：BCS + DLG + 物品三处一起改，牵动剧情分支 |

## 0. 上游实装核对（2026-12-15 结论）

参考组件：`Setup-IATweaks.tp2` 里 `GROUP @3`（bulian's tweaks）的四个组件——300 `@60`、301 `@61`
（任务线）、302 `@62`（非必需职业/宗派掉落）、303 `@63`（法师/游侠专属奖励与制作物品），
都带 `REQUIRE_PREDICATE (MOD_IS_INSTALLED ~ImprovedAnvil/Setup-ImprovedAnvil.tp2~ ~0~)`。
手法一律是 `COPY_EXISTING` + `DECOMPILE_AND_PATCH` + `REPLACE_TEXTUALLY`（303 另有两处
`REPLACE_BCS_BLOCK` 与一个 ITM 可用性位修改），不改剧情文本。

> 2026-12-16 补正：`GROUP @3` 实际有 **8 个**组件。304 `@64` 是「ch2-3 最难版本战斗」、
> 305 `@65` 是「初始地牢加属性书」，属内容改动、不在本方案的移植口径里；
> **306 `@67` 审判日**与 **307 `@68` 德鲁伊**同样是「任务线对任意主角开放」，
> 本文最初只核了 300–303，把它们漏了——现已实装，见 §2A。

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
   `PartyHasItem("S!robe01")` + `Global("Iarobeforged","GLOBAL",1)`（法师法袍「学徒的记忆」，**不要求死灵法 kit**）
   + `Chapter>5`，非法师实际仍触发不了——`S!robe01` 只能由 `cespy.d`/`crom.d` 的 robe 分支产出（要
   `Iaclck29made=1` + 材料 + 75000 金），而 `Iaclck29made` 全库只有 `AR0411.baf` 里带 `Class(Player1,MAGE_ALL)`
   的那一块会置 1，`Iarotaforge` 也全在职业分档的 9 块网格里。详见 §1.6。`AR0411` 剩下的 17 处法师门 = 4 处 Old Ones + 13 处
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

- 任何主角都能推进：吉普赛线；微光的秘密；善恶丑（第 2–3 章）。利马克遭遇战**只有拆门不够**，
  他的入口挂在球体据点的学徒链上，见 §1.6。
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
| `AR0411` 学徒进度 | 4 | `Iarotaforge=1` 之后推进 `Apprenti` 13→20（法袍 `clck29`、`DropRobeApprenti`） |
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

**2026-12-16 落地：base 的 `b_mage_stronghold`**

实际采用「保留原代码 + 出口覆盖」而不是拆 13 块：

- 文件：`components/base/b_areas.tpa` 的 `b_mage_stronghold` + `baf/b_mage_stronghold.baf`，
  由 `b_areas` 末尾 `LAF` 调用（和 b1 / b1.5 一样属于基础修改）。
- **出口改 1**：把 `AR0411` 学徒链兜底块里的 `SetGlobal("Iarotaforge","AR0411",2)` 改成 `1`。
  9 块职业/属性/随机网格与 4 块 `Iarotaforge=2` 失败路径块**原样保留**，但任何分支最终都落入
  `Iarotaforge=1` 的成功分支（4 块失败路径块在新档不再被触发）。
- **无职业镜像块 + 旧档迁移块**：`EXTEND_TOP` 往 `AR0411.BCS` 开头挂 5 个块（条件都含
  `!Class(Player1,MAGE_ALL)`）：4 个镜像块逐字对应原 3 块 `Class(MAGE_ALL)` 的 Apprenti
  成功路径块（`Apprenti` 13/15/16、`DropRobeApprenti=1`）与 `Iaclck29made` 块；另有 1 个
  迁移块处理旧档——`Global("Iarotaforge","AR0411",2)` → 改回 1（原兜底块会把非法师旧档
  永久写成 2，单靠出口改赋值为 1 不会回溯；改回后镜像块把 `Apprenti` 17–20 换算到成功路径）。
  原 4 个带 `Class(MAGE_ALL)` 的块一行不动，法师继续走原块。以后删掉本单元即可复原。
- 后续链路原样：`DropRobeApprenti=1` → 原版 `AR0411` 底部给 `mgappr02` `CreateItem("clck29")`；
  `MGAPPR02.DLG` 在 `Apprenti` 13–16 时 `GiveItem clck29`（该对话无职业门）；`b1` 已去掉
  `cespy/crom` 问学徒法袍的 `Class(MAGE_ALL)` 门与 `BALDUR`/`BALDUR25` 销毁 `S!robe01` 的块。
- **不包含**：原版 `LAVOK.DLG` 的球体认领门（`Class(Player1,MAGE_ALL)` + `PlayerHasStronghold=0`），
  按约定交给成熟的「全职业据点」类 mod——没有那类 mod 时非法师仍拿不到球体，也就没有学徒链。
  死灵法《The Old Ones》入口的 `HasItemEquiped("S!robe01",Player1)` 与 4 块死灵法门也不在范围内（b2 另做）。
- 沙箱验证（WeiDU 25100，用 IA v7.0 的 `AR0411.BCS` 副本装单元）：`SetGlobal(...,Iarotaforge,2)`
  0 处、`SetGlobal(...,Iarotaforge,1)` 11 处（原 9 格 + 兜底 + 旧档迁移）、
  `!Class(Player1,MAGE_ALL)` 5 处（4 镜像 + 1 迁移）、`Iaclck29made=1` 2 处（原块 + 镜像），
  安装期自检无警告。非法师旧档里 `Iarotaforge=2` 会被迁移块带回成功路径；法师旧档若已是 2
  保持原样（本函数只迁移非法师）。

### 1.6 利马克：拆了门 ≠ 解锁（2026-12-15 核对）

b1 删掉 `AR0300` 那两处 `Class(Player1,MAGE_ALL)` 后，利马克对非法师**仍然不会出现**。整条链是：

| 步骤 | 位置 | 条件 |
|---|---|---|
| 触发 | `AR0300.bcs` 两块 | `PartyHasItem("S!robe01")` + `Iarobeforged=1` + `Ialimak=0` + `Iarobetimer=0` → 3 天计时器、`Ialimak=1` |
| 出现 | `AR0300.bcs` | `Ialimak=1` + 计时器到期 + `InMyArea` + `Chapter>5` → `CreateCreatureObjectDoor("S!limak",…)` |
| 后续 | `ialimak.d` | 抢走并 `DestroyItem("S!robe01")`、`Ianomemory=1`、传送离场 |
| 法袍产出 | `cespy.d:797` / `crom.d:811` | 无职业判定，但要 `Iaclck29made=1` + `wa2robe` + 2×`clck01` + `clck29` + 3×`S!misc01` + `scrl5k` + `S!misc02` + 75000 金 → `GiveItemCreate("S!robe01")` + `Iarobeforged=1` |
| 标志来源 | `AR0411.baf:918–927` | `Class(Player1,MAGE_ALL)` + `Iarotaforge=1` + `Apprenti` 13–16 → `Iaclck29made=1`（全库唯一写入点） |
| 上游标志 | `AR0411.baf:700–840` | `Iarotaforge=1` 只在那 9 块成功率网格里写，全部带职业分档 |

`S!robe01` 全库只有 cespy/crom 那一处 `GiveItemCreate`，没有第二条来源；`AR0300` 也没有别的利马克入口
（其余都是 `IaLimakMet`/`IaLimakHostile` 的重复刷怪）。所以非法师缺的是**法袍本身**，不是那两行职业判定。

b1 在 `BOTSMITH.DLG`/`WSMITH01.DLG` 开的 `clck29` 分支也救不了：那条是**消耗** `clck29` 的配方，
不产 `S!robe01`、也不置 `Iaclck29made`。

结论：利马克属于「扩展法师据点」的验收项。b1 那两处删除保留（幂等、无害）；2026-12-16 的
base 的 `b_mage_stronghold` 已补齐学徒法袍出口（配合「全职业据点」类 mod 认领球体后，任何主角都能拿到
`clck29`、造 `S!robe01` 并触发利马克），文档与发布说明在未搭配该 mod 前仍不能写「任何主角都能打利马克」。

## 2. 第 2 层 b2：kit 专属大线解禁

两条线的完整条件清单（任务门 / 奖励门 / 噪音分类、行号、依赖图、断点）单独整理在
[b2-kit-quests.md](b2-kit-quests.md)；本节只保留结论性摘要。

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

## 2A. 306 审判日 / 307 德鲁伊（2026-12-16 落地）

`GROUP @3` 的另外两个组件，实装进 base 的 `components/base/b_areas.tpa`
（函数 `b_iatweaks_jd_druid`，由 `b_areas` 末尾 `LAF` 调用；改 base 后重装「基础修改」即生效）：

| 组件 | 内容 | 落点 |
|---|---|---|
| 306 `all_protagonists_JD_quest` | 观察者堡垒恶魔领主、古龙 / Torgal 的 JD 精元、JD 锻造 | `AR3000`、`S!FSDRAG`、`AR3024`、`S!TORGAL`、`BOTSMITH`/`WSMITH01` |
| 307 `all_protagonists_druid_quests` | 大德鲁伊挑战的 XP 门槛、三张狼人笔记、狼人窝、德鲁伊林地、EDE | `CECHALLE`、`TRCUT07`、`UHRANG01`、`AR1202`、`AR1403`、`AR1901`、`AR4500` |

与上游的差异：

1. 306 上游用 `REPLACE_BCS_BLOCK` 整块对掉，这里改成逐条 `REPLACE_TEXTUALLY`：图案从
   `!Class(Player1,THIEF_ALL)` 一路吃到 `Alignment(Player1,MASK_GOOD)`（7 条触发器），
   本机四个 BCS 里各只出现 1 次。`S!FSDRAG` / `S!TORGAL` 另外去掉
   `!GlobalGT("Iap1notgood","GLOBAL",0)`（阵营历史记录）。
2. 307 的 `OR(2) Class(Player1,DRUID_ALL) Class(Player1,SHAMAN)` 一律换成 `True()`、不直接删：
   WeiDU 反编译 BAF 时会给带物品名的触发器加 `// ~名字~` 注释，图案若连带吞掉上一行换行，
   会把注释和 `THEN` 连成一行（b1 在 `BALDUR` 踩过同类坑）。`True()` 语义等价。
3. `CECHALLE` 的「现在没有人可以挑战」那条 `OR(2) XPLT / !DRUID` 换 `False()`；挑战分支只去掉
   `XPGT(2499999)`，**保留 `Class(Player1,DRUID_ALL)`**——上游也是这么留的，即「任务线对所有人开放，
   但大德鲁伊头衔仍归德鲁伊」。
4. `TRCUT07` 两条回话换成 `False()` / `True()`，于是所有人都能拿到 `S!misc74`。
5. `UHRANG01` 的 `OR(2)` 直接删空（「非德鲁伊看到」的那条已先换 `False()`），留下
   `IF ~  NumTimesTalkedTo(0)\n~` 这种空触发器列表——WeiDU 能编译，回读 roundtrip 无差异。

**顺带查清的一个坑**：本机 `CLASS.IDS` 里 `202` 同时是 `LONG_BOW` 与 `MAGE_ALL`（原版就这样），
`ni decompile` 显示前者、WeiDU 显示后者。读反编译文本时两种写法都要认，图案里统一写
`\(MAGE_ALL\|LONG_BOW\)`。

**验证**（沙箱：`--game` 指向真实目录、把 `~override~` 换成 `~out~`，输出落沙箱，不碰游戏）：
13 个文件全部 `DECOMPILE_AND_PATCH` 成功并重新编译；改完复核 `MASK_GOOD=0`（5 个文件）、
`Iap1notgood=0`（2 个）、`Class(Player1,DRUID_ALL)=0`（6 个）、`CECHALLE` 剩 `DRUID=1`（挑战分支）、
`XPLT`/`XPGT=0`；5 个 DLG 过 `ni validate` roundtrip 一致，BCS 逐个反编译看过块结构
（`ni validate` 对本机这些 BCS 本身就报 parser 异常，原文件同样报，不是补丁引起的）。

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

## 6. b1 落地记录（2026-12-15 已实现）

b1 已按本文写进 `components/base/b_areas.tpa` 的 `b_iatweaks_quests`（`b_areas` 末尾 `LAF` 调用），
整段以 `FILE_EXISTS_IN_GAME ~AR0411.bcs~` 为门，单文件缺失只跳过并 `PRINT`。实现时与本文的差异：

| 项 | 本文写法 | 实际做法 | 原因 |
|---|---|---|---|
| 浪人宗派符号 | `Kit(Player1,VAGRANT)` | `\(Kit(Player1,VAGRANT)\|Kit(Player1,c4JediA)\)` | 本机 IA 脚本里两种写法都有，见下方「顺带发现」 |
| `BALDUR`/`BALDUR25` 没收块 | 只提「要补」 | 把那条 `!Class(Player1,RANGER_ALL)` 换成 `True()` | 该判定在 `OR(5)`/`OR(7)` 里，`OR(n)` 要求 n 条同时成立；直接删一行会让整块永远为假，连「没做完就没收」一起失效 |
| `S!robe01` 销毁块 | `REPLACE_BCS_BLOCK` | 同（`baf/b1_no_mota.baf` → `baf/b1_empty.baf`） | 与上游一致 |
| `AR0411` 熔炉/学徒 | 303 的两条图案 | **不做** | 上游两条图案本身写错（`LastSeenBy(Myself)`、要求 Global 紧邻），要整段重排成功率，见 §1.5 |
| 死灵法护符锻造 | 303 把「法师 + 死灵法 kit」整段删 | 照抄（`S!amul05`/`S!amul06` 两条分支只剩 `PartyHasItem`/`Global`） | 上游图案的匹配串里带着 `Kit(Player1,MAGESCHOOL_NECROMANCER)`，删门就一起去掉了；**这是 b1 里唯一被拆掉的死灵法条件**，任务线本身仍锁着，要不要恢复见 §7 |
| 自检 | §4.4 建议 | 每文件装完 `COUNT_REGEXP_INSTANCES` + `PATCH_WARN` | 把「图案没匹配上却显示安装成功」变成可见 |

实测（在 `bak` 游戏副本里，把 IA 的 22 个目标脚本拷进去、用真 `$mod_root` 路径装 `b_iatweaks_quests`，
装完再反编译数门槛）：

- `AR0300` 法师门 2→0（**但这不等于利马克解锁**，见 §1.6）；`AR0411` 法师门 21→17（只拆掉吉普赛 4 块，Old Ones 4 + 熔炉学徒 13 保留）。
- 游侠门全清：`AR1401`/`AR1106`/`S!rune1` 各 1→0，`AR0404` 2→0，`AR1107` 4→0，`AR1100` 9→0，
  `AR0500`/`AR0511`/`AR0705`/`ARia18` 各 1→0，`BALDUR` 4→0、`BALDUR25` 3→0。
- 浪人门全清：`AR1100` 7→0、`AR1107` 1→0、`AR0500`/`AR0511`/`AR0705`/`ARia18`/`AR0310`/`AR1514` 各 1→0，
  `BOTSMITH`/`WSMITH01` 各 2→0（这两个 `.dlg` 重编译后 `VAGRANT` 仍正常，没被写成 0）。
- `BALDUR`/`BALDUR25` 的 `S!robe01` 销毁块整块消失；三处没收块换成 `True()`（`True()` 计数 +3）。
- `AR1514` 两块共用 `Iaitem` 的判定拆成 `Iaitem1`（斗篷）/`Iaitem2`（卷轴），两块都能各发一次。
- `s!clck03.itm`：`0x2b` 0xfe→0xfc（去掉驯兽师）、`0x2d` 0xff→0x7f（去掉浪人）。
- 每个文件补丁后结构自检（空 `IF`、`OR(n)` 子项不足）全部通过。

**顺带发现：IA 的浪人门在本机解析成 `c4JediA`（kit 0x402f = 16431），不是 `VAGRANT`（0x402a = 16426）。**

`Kit(O:Object*,I:Kit*)` 比的是数字：编译时 `KIT.IDS` 把符号换成编号，之后改了 `KIT.IDS` 也不会回头改已编好的
BCS。IA 走的是 `EXTEND_TOP ~AR1100.BCS~ ~ImprovedAnvil/scripts/areas/AR1100.BAF~`（源码里 7 处
`Kit(Player1,VAGRANT)`），所以编号在**那一轮安装的时刻**定型；c4EF 也是用 `ADD_KIT` 追加 7 个 kit，
两份 mod 的编号取决于安装顺序与重装历史。

现状（本机现有的 IA 产物，未装 IATweaks）：`AR1100`(7)、`AR0500`、`AR0511`、`AR0705`、`ARia18`、`AR0310`、`AR1107`、`AR1514`
里的浪人判定是 16431，而 `BALDUR`、`BALDUR25`、`S!rune1`、`BOTSMITH`、`WSMITH01` 里是 16426——同一份
install 两种编号，说明编号漂过。**是哪一次安装挪的，磁盘上只剩 `KIT.IDS` 最新状态，查不出来**；能确认的
只有「源码写 `VAGRANT`、产物是 16431」这两端。

**后果**：真浪人（16426）过不了 16431 那些门，`c4JediA` 角色反而能过（IA 的善恶丑 / 微光的秘密 浪人分支）。
b1 把这些门整条删掉后不再有影响；要单独修 IA 浪人线，两条路——把脚本里的 16431 改回 16426，或写成两个都认
（后者会让绝地角色继续能开这些分支），见 §7。

另外踩到反过来的坑：在**没装 IA** 的副本（`bak`）里反编译/重编译含 `Kit(Player1,VAGRANT)` 的 `.dlg`，
会把那条写成 `Kit(Player1,0)`——那份 `KIT.IDS` 里没有 `VAGRANT`。所以正式代码里一律写
`\(Kit(Player1,VAGRANT)\|Kit(Player1,c4JediA)\)`，并把「重编译后还剩几处」写进自检。

## 7. 待定项

- **306/307 已于 2026-12-16 落地**（base 的 `b_areas.tpa` → `b_iatweaks_jd_druid`，见 §2A），
  下面几条只关乎 300–303 与据点线。

- **死灵法护符的锻造**（`S!amul05`/`S!amul06`，凯斯皮纳与克伦威尔各一份）：上游 303 的图案把
  `Class(MAGE_ALL)` 和 `Kit(MAGESCHOOL_NECROMANCER)` 一起删了，b1 照抄，所以现在只看材料、不看 kit。
  两个选项：保持现状（与上游一致），或改图案只删法师职业、保留 `Kit(NECROMANCER)`。
- **IA 浪人门编号修复**要不要做（见 §6「顺带发现」）：把这批脚本里的 16431 改回 16426，
  让浪人分支对真浪人成立。前提是先扫一遍还有哪些 `S!*` 脚本带 16431。
- b1 与 b2 是否作为两个可选子组件（玩家可能只想要 b1）。
- **利马克不放宽入口条件**（2026-12-15 定）：他在 `AR0300` 的两处法师门已由 b1 删除、代码保留，
  但「持有 `S!robe01`」是剧情前提（他就是来抢袍子的），不为了让他提前出现去改。验收归属
  「扩展法师据点」单元，见 §1.6。
- b2 的奖励策略：`S!robe01` 改为 `PartyHasItem`，还是干脆给非死灵法补一件可装备的等价物品。
- **「扩展法师据点」学徒法袍已落地（2026-12-16）**：`components/base/b_areas.tpa` 的
  `b_mage_stronghold` 按「出口改 1 + 4 个无职业镜像块 + 1 个旧档迁移块」处理 `AR0411` 的学徒链（见 §1.5），
  原 IA 块保留；球体认领不在范围内，由「全职业据点」类 mod 负责。仍待定：`AR0410` 导航室卷轴
  继承 b1/302 现状（任何访客可领），要不要加归属检查；以及是否把这段做成可选（默认关）。
- 「全部据点」类 mod 与 IA 球体剧情的兼容性：IA 删了原版 `MageStrongHoldDone`/`Graduation*`
  那套流程，第三方据点 mod 若依赖它们可能冲突——这条只能实机验。
