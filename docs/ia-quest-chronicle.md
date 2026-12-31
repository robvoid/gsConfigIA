# 营地编年史：IA 浪人线 / 死灵法线的数据口径

给「营地新增 NPC 显示 IA 新增任务」用的数据说明。IA v7 里除《埋藏的野心》外
所有新增任务（浪人线、死灵法线、吉普赛/玛维拉线、审判日、松鼠、安玛莉尔、凡雅…）
**都没有任何 journal 写入**（源码里搜遍 `UNSOLVED_JOURNAL` / `SOLVED_JOURNAL` /
`AddJournalEntry` 都不涉及它们），因此引擎 `quests` 表与 `looseEntries` 都看不到它们，
只能在运行期用 **GLOBAL 变量**重组进度。本文给出每个任务的阶段变量、阶段文案与
判定条件，可直接做成静态 Lua 表（SadoEE 的 `PSQ_DATA` 那种，用条件代替日志文本）。

依据：`ni_test/BG2EE_IA_grilledFish/improvedanvil` 源码（IA v7.0）；行号为源文件行号。

> 顺带更正 `docs/b2-kit-quests.md` §2.1 的一处标注：`Iaswanmejob` 不是《微光的秘密》，
> 而是《善恶丑》（天鹅女被盗圣物线，见 `resources/dlg/iaswanme.d`、`ialooker.d`、
> `ialooke2.d`、`iamalbar.d`）。《微光的秘密》的进度变量是 `Iarangerjob`（所有游侠，
> 见 `AR1401.baf`、`idelon*.d` 等），本文 §2.0 说明。

## 0. 数据模型约定

- 每个任务一个**主进度 GLOBAL**（单调递增的整数），阶段 = `主进度 >= N`。
  进度读到后，取满足条件的最大阶段作为「已到达阶段」；最高阶段 = 完成（`done`）。
- 有失败/拒绝分支的用单独的失败 GLOBAL（《老人党的故事》的 `Iaoldonefailed`）。
- 读 GLOBAL：EEex 自带 `EEex_GameState_GetGlobalInt("变量名")`（`EEex.md:2211`，
  未定义返回 0）。区域作用域变量（`AR0411` / `AR2810` 等）不在这个 API 里，
  但本数据设计**只依赖 GLOBAL**，不读区域变量。
- 分支细节（老人党是否阵亡、是否收 Morid）若要做成不同文本，用 EEex 触发器求值：
  `EEex_Trigger_ParseConditionalString('Dead("S!oldon2")')` +
  `EEex_Trigger_EvalScriptFileConditionalAsAIBase(...)`；不做也能显示通用版本。
- 玩家资格：三条线都带 `Class(RANGER_ALL)/Kit(VAGRANT)` 或
  `Kit(MAGESCHOOL_NECROMANCER)` 的门。建议未开始（主进度=0）且玩家不具备对应
  kit 时隐藏该行，或标成「不适用」；只要已开始或主角具备该 kit 就显示。

变量速查：

| 任务 | 主进度 GLOBAL | 失败/分支 GLOBAL | 完成值 |
|---|---|---|---|
| 死灵法《老人党的故事》 | `Iaoldonejob` (0..5) | `Iaoldonefailed`=1；`Iamoridjob`=1（收学徒） | 5 |
| 浪人《微光的秘密》 | `Iarangerjob` (0..12) | 无 | 12 |
| 浪人《善恶丑》 | `Iaswanmejob` (1..9) + `Iaoldsquijob` (1..4) | `Iamalbardead`（只改文本） | 9 且 4 |
| 浪人《苏丹尼斯拉的远古秘密》 | `Iammirrorjob` (1..6) | 无 | 6 |
| 玛维拉/吉普赛线 | `GypsyJob` (1..14) | 分支 10（开战）在 v7 无后续写入口 | 14 |
| 审判日 | `Iajdplot` 0→1→2 + `Iajdstalk` 0→1→2 | `Iajdfled`（ToB 逃跑反作弊）；超时失去剑 | 2 + 2 |
| 松鼠（Squirreled Away） | `Iasquirjob` (1..9) | 无 | 9 |
| 安玛莉尔（第三色之谜） | `Iaamarieljob` (1,2,3,6) | `Iaammarname`=1（问过名字） | 6 |
| 凡雅（Post-Firkraag） | `VanyaJob` (0..6) | 无 | 6 |
| 拉沃克事后请求 | `Ialavokjob` (1..5) | 无 | 5 |
| 诸强之争（WK 3 层） | 无进度计数；`Iasupgowdead` / `Iadraggrdead` | 二选一 | — |

---

## 1. 死灵法《老人党的故事》Story of The Old Ones

| 项 | 内容 |
|---|---|
| 类别 | 死灵法专属（主角纯法师 + `Kit(MAGESCHOOL_NECROMANCER)` + 善良 + 声望 20 + GypsyJob=14 + 第 6 章后） |
| 入口 | `AR0411.baf:131-168`：条件满足后 `Iaoldonespawn(AR0411)=1` + 计时 3 天；休息过、装备 `S!robe01` 且 `Iarobeforged=1` 后生成 `S!oldone`；对话接受 → `Iaoldonejob=1`（拒绝 → `Iaoldonefailed=1`、声望 -4、3 天后 `S!grlch8` 找上门） |
| 主进度 | `Iaoldonejob` |
| 关联文件 | `resources/dlg/iaoldone.d`、`iaoldon2.d`、`iagrlch6.d`、`iamorid1.d`、`iamorid2.d`；`scripts/areas/AR0411.baf`、`ARia20.baf` |

阶段表（文案可原样作为「编年史条目」逐条解锁显示）：

| 阶段 | 条件 | 文案 |
|---|---|---|
| 1 | `Iaoldonejob >= 1` | 老人党最后的成员来到法师据点求助：四百年前，三位纯法师与五位魔武兼修的法师因力量之争结仇，后者化为墓穴巫妖，追杀老人党至今。你答应与他一同讨伐。 |
| 2 | `Iaoldonejob >= 2` | 你们闯入墓穴巫妖的藏身地。巫妖头目把老人党的领袖认了出来，并把你看作他的新学徒。 |
| 3 | `Iaoldonejob >= 3` | 三名守护巫妖全部伏诛，老人党最后的成员仍站立着，要与你说话。 |
| 4 | `Iaoldonejob >= 4` | 战斗结束。老人党最后的成员把『老人党的斗篷』（S!clck06）和 50000 经验赠予你作谢礼与纪念，随后离开。（若他阵亡：`Dead("S!oldon2")` 时改为「他在战斗中阵亡；你独自为这场持续四百年、双方八人无一幸免的恩怨画上句号。」） |
| 5 | `Iaoldonejob >= 5` 且 `Iamoridjob = 1` | 你找到了老人党的学徒莫伊德。他遵师命成为你的新学徒，会在法师据点等你（可提供定制配方与新法术）。 |
| 5b | `Iaoldonejob >= 5` 且 `Iamoridjob != 1` | 你找到了老人党的学徒莫伊德，但你觉得自己无暇顾及研究，婉拒了他收他做学徒的提议。 |
| 失败 | `Iaoldonefailed = 1` | 你拒绝了老人党的求助（声望 -4）。三天后，墓穴巫妖的刺客找上门来。 |

完成判定：`Iaoldonejob >= 5`。额外可选内容（不进主进度）：`S!clck06 + S!clck04 + S!clck02 + 60000 金`
→ 在塞斯潘纳/克伦威尔处合成『奥术不朽之斗篷』（S!clck07）；莫伊德（S!morid2，第 6 章后出现在
AR0411）的 7 种定制配方（`iamorid2.d`）。

---

## 2. 浪人线

### 2.0 前置：《微光的秘密》The mystery of the Shimmering Light（所有游侠）

| 项 | 内容 |
|---|---|
| 主进度 | `Iarangerjob`（0..12，单调） |
| 作用 | 完成后（`Iarangerjob > 11`）且主角是 `RANGER_ALL` + `Kit(VAGRANT)` + 声望 > 15，`AR1107` 才会生成天鹅女 `S!swanme`（`AR1107.baf:29-35`），开启《善恶丑》 |
| 备注 | 这条不是 kit 专属（所有游侠可做），本次「浪人线」先不把它列为条目；但如果玩家没做完它，《善恶丑》不会出现，建议在《善恶丑》的入口条件/提示里注明「需完成《微光的秘密》」 |

### 2.1 《善恶丑》The Good, the Bad and the Ugly

| 项 | 内容 |
|---|---|
| 主进度 | `Iaswanmejob`（1..9） |
| 入口 | `AR1107.baf:29`（声望>15 + 浪人 + `Iarangerjob>11`）生成 `S!swanme`；`iaswanme.d:57` 接取 → `1` |
| 关联文件 | `resources/dlg/iaswanme.d`、`ialooker.d`、`ialooke2.d`、`iaaurie2.d`、`iaaurie3.d`、`iamalbar.d`；`scripts/areas/AR0511.baf`、`AR0500.baf`、`AR0705.baf`、`AR1100.BAF`；`scripts/encounters/umar_hills/S!aurie3.baf` |

阶段表：

| 阶段 | 条件 | 文案 |
|---|---|---|
| 1 | `Iaswanmejob >= 1` | 天鹅女的圣物『沼泽地的圣物』（S!misc39）被一个相貌丑陋的男贼偷走。你答应替她们找回。 |
| 2 | `Iaswanmejob >= 2` | 五壶酒店的占卜师不收钱，只收一件强大的魔法物品作寻人报酬，让你一小时后再来。 |
| 3 | `Iaswanmejob >= 3` | 至热之心首席检察官奥莉尔出现，揭穿占卜师本人就是职业骗子：她今天见过那个丑脸男人，他在神殿区出现后躲进了下水道。 |
| 4 | `Iaswanmejob >= 4` | 你循线追踪丑脸男人马尔巴，找到了他的下落。 |
| 5 | `Iaswanmejob >= 5` | 马尔巴交出一块『难看的石头』（S!misc38），说圣物早已交给了指使他的人；随后他逃走或坠楼自尽。 |
| 6 | `Iaswanmejob >= 6` | 魔室（ARia18）里，骗子占卜师露出真面目——他是预言与阴谋之神。他把奥莉尔引到乌玛丘陵山洞，派了四名杀手等她；还在你身上下了指使术：奥莉尔若死，你也会死。 |
| 7 | `Iaswanmejob >= 7` | 你赶到乌玛丘陵山洞，击杀四名伏击者，救下奥莉尔。 |
| 8 | `Iaswanmejob >= 8` | 奥莉尔向你道谢后离开（+45500 经验）。 |
| 9 | `Iaswanmejob >= 9` | 你把圣物交还天鹅女；她们赠你『湖岸行者之斧+4』（S!axe02）、125000 金币与每人 45000 经验。 |

完成判定：`Iaswanmejob >= 9`。

### 2.2 《苏丹尼斯拉的远古秘密》The Ancient Secret of Suldanesselar

| 项 | 内容 |
|---|---|
| 主进度 | `Iammirrorjob`（1..6） |
| 入口 | `scripts/transitions/Trania28.baf:1-33`：点击入口（10 码内）+ 浪人 + 第 6 章后 + `Iaswanmejob>8` + `Iaoldsquijob>3` + 持有 `S!misc45`（诸神的红宝石，入场消耗）→ 传送 `ARia23`（树下密室），`Iammirrorjob=1` |
| 关联文件 | `Trania28.baf`、`resources/dlg/iaswanfa.d`、`iarngspi.d`、`iamircre.d`、`iaponcre.d`；`scripts/areas/ARia23.baf`、`AR2806.baf`、`AR2810.baf`、`ARia27.baf`、`AR4500.BAF`；`scripts/encounters/vagrant_quests/S!mirror.baf`、`S!wetlan.baf`、`S!mom.BAF` |

阶段表：

| 阶段 | 条件 | 文案 |
|---|---|---|
| 1 | `Iammirrorjob >= 1` | 你带着诸神的红宝石找到湖岸行者之镜的入口，被传送到生命之树下的密室（ARia23）；受难天鹅女（S!swanfa）在此现身。 |
| 2 | `Iammirrorjob >= 2` | 受难天鹅女把守护了千年的『湖岸行者之镜』（S!misc53）交给你：它会解封你祖先在索丹尼斯拉的故居。她的使命完成，安然逝去。 |
| 3 | `Iammirrorjob >= 3` | 在封印之屋（AR2810）见到游侠维特兰德领主的灵魂：镜子大师每千年降临主物质界一次，而你是这一代的天选游侠，必须完成他千年前未竟的战斗。 |
| 4 | `Iammirrorjob >= 4` | 你修复了湖岸行者之镜：在生命之树（AR2806）用薄荷油（S!misc58，向商人摩尔克雷格购买；需先用『幸运的坚果』S!misc57 向密室松鼠换情报）引出毒蛇群并击杀蛇王，然后在封印之屋的魔法池边依次击败三只守卫（骷髅/风/蜘蛛），镜面修复（+15000 经验）。 |
| 5 | `Iammirrorjob >= 5` | 三面镜子——燃烧的镜子、染血的镜子、木质镜子（S!misc54/55/56）集齐，镜子大师（S!mom）即将现身。 |
| 6 | `Iammirrorjob >= 6` | 你击败了镜子大师，兑现了千年前的天选游侠预言。 |

完成判定：`Iammirrorjob >= 6`。
收尾（可选、没有独立变量）：`Iammirrorjob=6` 后，带 `S!misc53` + `S!misc45` 去池边的池塘之灵
（`iaponcre.d`）交还，+25500 经验；若曾得到 `S!axe02`，换得『湖岸行者之斧+5』（S!axe03），
否则得药水 `potn33`。`AR4500`（口袋位面）的 `Iawetlander=1` 会在终战召唤维特兰德领主助战。

---

## 3. 运行时读取（Lua 草案）

```lua
local function G(name)
    if not EEex_GameState_GetGlobalInt then return 0 end
    local ok, v = pcall(EEex_GameState_GetGlobalInt, name)
    return (ok and tonumber(v)) or 0
end

-- 每个条目按阶段表列出；取满足条件的最大阶段
local function stageOf(def, g)
    local reached = 0
    for i, st in ipairs(def.stages) do
        if st.when(g) then reached = i end
    end
    return reached
end

-- 《老人党的故事》
local Q_OLDONES = {
    title = "老人党的故事",
    kit = "MAGESCHOOL_NECROMANCER",
    stages = {
        { when = function(g) return g.oldonejob >= 1 end, text = "……" },
        -- ...
    },
}
```

（真正的 NPC/页面还没开始做，所以本节只定数据形状：`stages[i].when(g)` 里只查
`EEex_GameState_GetGlobalInt` 的几个整数，`text` 是静态中文文案；不需要日志文本、
不需要建表脚本、不需要安装期扫描。`title` / 阶段文案在写入后就是「编年史」的
全部内容，hints/solution 可以以后再加。）

## 4. 需要注意的实现边界

- **只读进度，不改游戏**：本表只消费变量的「当前值」，不写任何 global/item。
- **多周目/新档**：GLOBAL 变量进存档，天然按存档隔离。
- **未开始与 kit 不适用**：主进度=0 时不要显示为「进行中」；玩家不具备对应 kit 且
  主进度=0 时建议隐藏（否则会剧透 kit 专属内容）。
- **《老人党的故事》的分支**：`Dead("S!oldon2")`（老人党幸存者是否阵亡）与
  `Iamoridjob`（是否收 Morid 为学徒）决定阶段 4/5 的两种文本；`Iamoridjob` 可以直接
  用 `EEex_GameState_GetGlobalInt`，`Dead("S!oldon2")` 需要触发器求值（可选）。
- **与 SadoEE #16 共存**：若玩家也装了 SadoEE 的编年史，别改它的 `PSXQ_*` 全局/文件；
  新增 NPC 用自己的 prefix 与数据表（见后续 NPC 设计）。

---

## 5. 《微光的秘密》The mystery of the Shimmering Light（所有游侠）

| 项 | 内容 |
|---|---|
| 主进度 | `Iarangerjob`（0..12，单调递增） |
| 入口 | `AR1401.baf:88-95`：`Class(Player1,RANGER_ALL)` + `UmarPlotStarted(AR1401)>0` + `Dead("rumar01")` → `Iarangerjob=1` |
| 关联文件 | `resources/dlg/iadelon1.d`、`iadelon3.d`、`iadelon4.d`、`iaknight.d`、`iaknigh2.d`、`iaauriel.d`、`iadopple.d`；`scripts/areas/AR1100.BAF`、`AR0404.BAF`、`AR1700.BAF`；`scripts/common/BALDUR.baf:1467` |

| 阶段 | 条件 | 文案 |
|---|---|---|
| 1 | `Iarangerjob >= 1` | 击败乌玛女巫（`rumar01`，`UmarPlotStarted>0`）后，你的游侠据点里开始有人遇到怪事。 |
| 2 | `Iarangerjob >= 2` | 迪伦 (`S!delon1`) 深夜来找你：他在山上的亮光处看到一个巨大的阴影在吃人（手和小孩的头）。你答应去查看那闪烁的亮光。（`iadelon1.d:49`） |
| 3 | `Iarangerjob >= 3` | 之后夜里迪伦数次看到山顶的亮光（`S!delon2` 首次目击，`iadelon2.d`；约再两天并需声望 20，`S!delon3` 再次目击，`iadelon3.d:16`）；他给你指出亮光所在，你决定独自上山查看。 |
| 4 | `Iarangerjob >= 4` | 至热之心骑士团的骑士以谋杀罪逮捕了罗山 (`S!roshan`) 和他女儿；你以游侠信誉担保，换来宽限——骑士把人押往至热之心，并说首席检察官奥莉尔两三天内会到伊涅维尔村协助你。（`iaknight.d:37`） |
| 5 | `Iarangerjob >= 5` | 奥莉尔到齐：她想查附魔师与幻术师两条线索（`Iarenchanter` / `Iarillusion`）。两处都查完并回报后，她说迪伦有事要告诉你，让你回屋去。（`iaauriel.d:61`） |
| 6 | `Iarangerjob >= 6` | 迪伦说昨晚亮光不在山上，而在山洞附近。你前去调查山洞。（`iadelon4.d:27`） |
| 7 | `Iarangerjob >= 7` | 在山洞里找到「罗山」——真正的凶手是精英变形怪 (`S!dopple`) 冒充的；开战。（`iadopple.d:11 / :16`） |
| 8 | `Iarangerjob >= 8` | 你从变形怪身上拿到雇佣信 `S!misc22` 交给奥莉尔，证明罗山无辜；她让你去至热之心骑士团释放罗山，自己先离开。（`iaauriel.d:72`） |
| 9 | `Iarangerjob >= 9` | 在至热之心骑士团洗清罗山嫌疑；骑士感谢你，并托你追查「纠缠符记刺客会老爹」，给出半张密码字条 `S!misc24` 与 100000 经验。（`iaknigh2.d:42`） |
| 10 | `Iarangerjob >= 10` | 集齐两张半张密码字条（另一张 `S!misc23` 在费尔克拉格巢穴的符文刺客身上，`S!rune1.baf:51`）→ 拼成完整密件 `S!misc25`。（`BALDUR.baf:1467-1477`） |
| 11 | `Iarangerjob >= 11` | 在铜冠酒店下水道（AR0404）的桌子上找到刺客会最高领袖留下的密信 `S!misc26`。（`AR0404.BAF:17-20`） |
| 12 | `Iarangerjob >= 12` | 在小牙关（AR1700）击杀纠缠符记刺客会老爹 `S!runef`；若主角是堕落游侠，同时恢复游侠身份。（`AR1700.BAF:15-18 / :38-45`） |

完成判定：`Iarangerjob >= 12`（注意 `AR1107.baf:29` 开《善恶丑》用的是 `>11`，即 12）。

## 6. 《善恶丑》补充：`Iaoldsquijob`（古董石→海之母化身→诸神的红宝石）

《善恶丑》由两段进度组成：`Iaswanmejob`（1..9，天鹅女线）和 `Iaoldsquijob`（1..4，
旧世遗物线）。后者同时是《苏丹尼斯拉的远古秘密》入口条件（`Iaoldsquijob>3`）。

| 阶段 | 条件 | 文案 |
|---|---|---|
| 1 | `Iaoldsquijob >= 1` | 第 6 章后，老松鼠 (`S!squi04`，需 `Iasquirjob>4`) 把珍藏一生的「古董石」(`S!misc47`) 送给你，希望你找到它的用途。（`iasqui04.d:32`） |
| 2 | `Iaoldsquijob >= 2` | 第 6 章后，用古董石点击某处（`S!pull.baf:10`，10 码内）→ 海之母的化身 (`S!avatar`) 现身。（`iaavatar.d` 之前的状态见 `S!pull.baf`） |
| 3 | `Iaoldsquijob >= 3` | 化身说「那是献给海洋母亲的，不许你拿走」后消失。（`iaavatar.d:5` / `AR2402.baf:61`） |
| 4 | `Iaoldsquijob >= 4` | 在太阳宝石台座处（第 6 章后）用「魔法牵引器」`S!misc46` 拉出「诸神的红宝石」`S!misc45`，+25500 经验。（`SHCRYSTA.baf:29-34`） |

## 7. 玛维拉/吉普赛线 `GypsyJob`（扩展法师据点，1..14）

| 项 | 内容 |
|---|---|
| 主进度 | `GypsyJob`（0..14） |
| 前置 | 单一职业法师/术士的扩展法师据点内容（`S!gypsy` 在 AR0411 出现需 `LavokOutside>0` 且计时器到期；`GypsyJob==9` 触发 `S!pasha` 时要求 `Class(Player1,MAGE_ALL)` 且非战士/盗贼/牧师）。**`GypsyJob=14` 同时是死灵法《老人党的故事》的前置**（`AR0411.baf:131`）。 |
| 关联文件 | `resources/dlg/iagypsy.d`、`iabeggar.d`、`iaorder.d`、`ialady1.d`、`iapasha.d`、`iaggod.d`；`scripts/patches/FURNACE1.baf`、`scripts/areas/AR0412.BAF`、`AR0511.baf`、`AR0411.baf`、`AR2000.baf`、`scripts/demons/S!lady1.BAF`、`scripts/encounters/planar_sphere/S!pasha.baf` |

| 阶段 | 条件 | 文案 |
|---|---|---|
| 1 | `GypsyJob >= 1` | 法师据点里的吉普赛占卜师玛维拉 (`S!gypsy`) 给你第一个预言：球体里有个魔法柜子每周会给你新的宝物（开启 `IaMageScrollsActive=1` 的每周卷轴），还提醒你「你在某个熔炉里放过什么东西」。（`iagypsy.d:16`） |
| 2 | `GypsyJob >= 2` | 查看据点的熔炉（`FURNACE1.baf`）：熔炉里蹦出一只愤怒的元素王子 (`S!elemmu`)。（`FURNACE1.baf:6-9`） |
| 3 | `GypsyJob >= 3` | 回去找玛维拉：第二个预言——「一个可怜的乞丐会送给你一个无价的珠宝盒」，他在一个帐篷旁边。（`iagypsy.d:59`） |
| 4 | `GypsyJob >= 4` | 在崔米镇（AR2000）帐篷旁找到乞丐，花 1000 金币买下珠宝盒 `S!misc19`。（`iabeggar.d:46`） |
| 5 | `GypsyJob >= 5` | 五壶酒店二楼（AR0511）遇到托姆圣武士费尔迪南德·阿尔巴特罗斯爵士 (`S!order`)：他说盒子是封印恶魔的异次元监狱，交到「女主人」手里会放出恶魔。你选择不相信/赶走他（或攻击他）→ 他传送离开。（`iaorder.d:57`） |
| 6 | `GypsyJob >= 6` | 回五壶酒店：把盒子交给圣武士（+30000 经验、声望+1，`iaorder.d:52`），或把盒子交给「女主人」/揭穿她是恶魔仆人并击败出现的恶魔 (`S!lady2`，`AR0511.baf:52` / `ialady1.d:53` / `S!lady1.BAF:13`)。 |
| 7 | `GypsyJob >= 7` | 回玛维拉：下一个预言——「球体里有个非常寒冷的房间，财宝在等你」。（`iagypsy.d:85`） |
| 8 | `GypsyJob >= 8` | 进入冰火房间（AR0412）：击败冰魔像 `S!icego1` 与火元素 `S!elego1`，打开宝箱（`AR0412.BAF:56`）。 |
| 9 | `GypsyJob >= 9` | 回玛维拉（`iagypsy.d:100`）：她惊叫「他来了！」——卡丽杉酋长穆罕默德帕夏追杀她多年；她塞给你卷轴 `S!scrl06`（预知术）与 `scrla4`（有限愿望）后传送逃走。 |
| 10 | `GypsyJob >= 10` | 帕夏 (`S!pasha`) 出现在据点：选择「准备受死吧」→ 与帕夏开战（声望-2）。（`iapasha.d:47`）**v7 里该分支之后没有任何写入口把进度推到 11/12，会卡在 10**（与帕夏战斗是否能继续后续需游戏实测确认）。 |
| 11 | `GypsyJob >= 11` | 或与帕夏握手言和：+30000 经验、声望+1。（`iapasha.d:58`） |
| 12 | `GypsyJob >= 12` | 赌约之神 (`S!gypgod`，`iaggod.d`) 出现：这一切是他与另一位神的赌局（赌两个凡人会照预言互相残杀）；你们没上当让他输了，他放你们走并要你们活过接下来的战斗 → `GypsyJob=12`，随后三只敌人 `S!elego2` / `S!rakgyp` / `S!ladygy` 出现。（`iaggod.d:30`、`AR0411.baf:98-116`） |
| 13 | `GypsyJob >= 13` | 击败三只敌人（`AR0411.baf:116`）。 |
| 14 | `GypsyJob >= 14` | 与帕夏道别：+60000 经验、声望+1、`S!scrl27`（五级召唤怪物术），他传送回卡丽杉。（`iapasha.d:74`） |

完成判定：`GypsyJob >= 14`。

## 8. 审判日 `Iajdplot` / `Iajdstalk`（观察者堡垒）

| 项 | 内容 |
|---|---|
| 进度变量 | `Iajdplot` 0→1（第一部分完成）→2（铸成神剑）；`Iajdstalk` 0→1（剑之试炼开始）→2（击败恶魔亲王）；`Iajdfled` 反作弊；`Iajdsspawn` 剑对话已刷；`IaGorgitDead`（AR3022 反圣武士层） |
| 关联文件 | `scripts/areas/AR3000.BAF`、`AR3022.baf`、`AR3024.baf`、`AR4500.BAF`、`AR0334.baf`；`resources/dlg/iaspy2.d`、`iadlord.d`、`cespy.d:433-460`、`crom.d:447-460`；`scripts/misc/S!spy2.baf` |

| 阶段 | 条件 | 文案 |
|---|---|---|
| 1 | `Iajdplot >= 1` | 第一部分「遇见信使」：你带着安格维多达（痛苦之流，`sw1h60`）并已击败 `gorgit`（观察者堡垒反圣武士层 AR3022）后，在观察者堡垒外域（AR3000）遭遇前来索要模板的恶魔领主 (`S!dlord`)；击败他后得悉审判日之剑的秘密。（`AR3000.BAF:25-33`） |
| 2 | `Iajdplot >= 2` | 请塞斯潘纳或克伦威尔铸造审判日+5（`S!sw04`）：两块审判日精元（野蛮人半块 `S!misc07` + 法师半块 `S!misc08`）、精巧手册 `S!misc06`、固化卷轴 `S!misc02`、安格维多+4 `sw1h60`、黑暗灾难之剑 `scrl9x` / 法术启动 `scrl9d` / 许愿术 `scrlb4` 卷轴、恶魔领主之血 `S!misc17`、250000 金币，且需善良阵营、限定职业（`cespy.d:433-460` / `crom.d:447-460`）。 |
| 3 | `Iajdstalk >= 1` | 审判日之剑在口袋位面（AR4500）或 `AR0334` 开口说话（`iaspy2.d`）：它必须在七天之内回到取得恶魔之血的地方（观察者堡垒外域 AR3000）迎战宿命之敌 —— `Iajdstalk=1` + 七天计时器 `Iajdstime`。（`S!spy2.baf`、`AR0334.baf:80-86` / `AR4500.BAF:206-212`） |
| 4 | `Iajdstalk >= 2` | 七天内回到观察者堡垒外域，恶魔亲王 (`S!demgod`) 现身（SOA 与 TOB 有不同登场演出，TOB 会额外驱散+摆位）；击败他 → `Iademgoddead=1`、`Iajdstalk=2`，完成「预示日」。（`AR3000.BAF:38-100`） |
| 失败 | 超时 | `Iajdstime` 到期仍未击败恶魔亲王时，审判日之剑会被收走销毁（`BALDUR.baf:790-813` / `BALDUR25.baf:686-705` 收 `S!sw04`）。 |

## 9. 其它 IA 新增任务清单（扫自 `SetGlobal(...,"GLOBAL",...)` 与 readme/adventures.html）

| 名称 | 进度变量 | 类型 / 说明 |
|---|---|---|
| 埋藏的野心 (Buried Ambitions) | `IADruidPlot` 1..18 | 唯一有 journal 的 IA 新任务（`ADD_JOURNAL` 注册 quest 107059；JOURNAL 写入口见 `AGENTS`/`docs` 前文） |
| 松鼠（Squirreled Away / A Hard Nut to Crack） | `Iasquirjob` 1..9 | 所有主角；老松鼠支线（`iasqui01..03.d`、`iaacton*.d`、`AR0500.baf`、`AR0506/AR0530.baf`） |
| 微光的秘密 (The mystery of the Shimmering Light) | `Iarangerjob` 1..12 | 所有游侠（本文 §5） |
| 善恶丑 (The Good, the Bad and the Ugly) | `Iaswanmejob` 1..9 + `Iaoldsquijob` 1..4 | 浪人（本文 §2.1、§6） |
| 苏丹尼斯拉的远古秘密 | `Iammirrorjob` 1..6 | 浪人（本文 §2.2） |
| 玛维拉/吉普赛线（Jewel Casket / Treasure in the Ice / Does Marvella always say the truth?） | `GypsyJob` 1..14 | 单一职业法师扩展据点（本文 §7）；也是老人党的前置 |
| 老人党的故事 | `Iaoldonejob` 0..5 | 单一职业善良死灵法（本文 §1） |
| 拉沃克事后请求 (Lavok's postmortem request) | `Ialavokjob` 1..5 | 扩展法师据点 #2：`AR0411.baf:359` → `AR0414.baf:188` → `iaforce2.d:10` → `S!force2.baf:64` → `iaforce2.d:30` |
| 安玛莉尔（第三色之谜 / The mystery of the Third Color） | `Iaamarieljob` 1,2,3,6（+ `Iaammarname`=1） | 幽暗地域乌斯特纳萨（`iaamarie.d`、`iaammar.d`、`iaamari2.d`、`AR2207.BAF`、`S!ammar.baf`） |
| 凡雅（Post-Firkraag Adventures） | `VanyaJob` 0..6 | 风矛之丘：任务一清剿费尔克拉格墓碑上的符文刺客（1→3），任务二杀掉变种毒蛇女王（4→6）；`iapalad.d`、`AR1200/1201/1202/1203.BAF` |
| 审判日（Judgement Day parts 1–2） | `Iajdplot` 0..2、`Iajdstalk` 0..2 | 观察者堡垒（本文 §8） |
| 诸强之争 (Clash of powers) | 无进度计数；`Iasupgowdead` / `Iadraggrdead`（外加区域变量 `Iasupgowattack` / `Iasupgowsent`） | 观察者堡垒 3 层：远古巨龙 `S!draggr` ↔ 至尊魔像 `S!supgow` 二选一（`iadraggr.d`、`S!draggr.baf`、`AR3011.BAF`、`AR3015.baf`、`ARia17.baf`） |
| 危险在港口 (Danger at harbors!) | 无独立 job 变量；与 `Apprenti`（13,15..20）相关 | 铸出 Memory of the Apprenti 后克伦威尔相关遭遇，被 readme 列为扩展法师据点特性（不是完整任务线） |
| 激活古老装置 / 檀香与美酒 / 我的新学徒与研究计划 | 无单一 job 变量（`Iamoridjob=1` 门 + `Iaoldwine`/物品状态） | 死灵法线收尾的莫伊德（`iamorid2.d`）服务与配方；`AR2802.baf` 有 `Iaoldwine` |
| 一次性的新遭遇（无进度变量，编年史通常不单列） | — | 岛上主区域新遭遇、`Price of killing a pupil`、图书馆事件、`Epic Divine Encounter`（AR4500 的 `GypsyJob=14` 分支）、观察者堡垒多个 Guarded 遭遇等 |

注：`AsylumPlot`（PPJON 的 12..20/54/55）是原版 Spellhold 流程被 IA 调整用的变量，
不是 IA 新增任务；`OHD_PLOT` 是原版多恩《The Hammers of Grimjaws》随机遭遇的脚本变量；
`*place`（如 `Iabeltplace`、`Iaring28place` 等）是物品位置/拾取计数的随机化跟踪，不是任务。

## 10. 已实装（u011_20261230_camp_chronicle）

- 营地 NPC：`GSQCHRN.CRE`（名字 `@25110301`「烤鱼宗师」，脚本名 `GSQCHRN`，对话 `GSQCHRN.DLG`），
  由 `M_GSQC.lua` 的 `SQCamp_Hooks.gsqc` 在 SadoEE 营地 `SQCAMP` 中按需生成。
  u013_20261231 起 CRE 以 `S!sgamb2.CRE`（高等琥珀魔像）为模板：装备、基础数据与 EFF 同款，
  HP 5000、每轮攻击次数 3、XP 0、NEUTRAL、Default script 为 `DEFAULT`（被攻击时还手）；钩子对其实施与 SadoEE `CAMP_PEOPLE` 相同的保护
  （`op208` HP 最低 1 + `op101` 免疫伤害/死亡/等级吸取/控制 + `op367` 防属性吸到 0 致死），
  并在护符槽空闲时给它装上 `MINHP1.ITM`；同一保护（含 MINHP1）也覆盖未装 SadoEE 死灵法师组件时的
  原版营地 NPC（`SQPRIEST` / `SQMERCH` / `SQCAIN` / `SQWITHER` / `SQNECRO`，护符槽被占用的不顶掉
  原装备），不改它们的 CRE 数据。
- 页面：`GSQC.menu`（`GSQC_PAGE`）+ `M_GSQC.lua` 的 `GSQC_*` 回调。数据表 `GSQC_QUESTS`
  共 14 条：§5–§9 的 11 条 GLOBAL 进度任务（微光/善恶丑两段/远古秘密/老人党/吉普赛/审判日/
  松鼠/安玛莉尔/凡雅/拉沃克）+ 3 条**日志型任务**（《埋藏的野心》按标题匹配引擎 quests 表、
  SibelNPC 的《阿卡尼斯家族诅咒》《西贝尔的家族困境》按日志条目文本片段匹配，避免 bgee.lua
  错位）。
- 两类任务走统一记录模型：适配器都产出 `{ status, unlocked = { 阶段或条目逐段 }, nextText?,
  failedText?, note }`；可见性统一为「已开始 / 失败 / 满足职业宗派条件」（3 条日志型任务
  `qual=nil`，因此未开始也显示「未开始」）；状态统一 `none/active/done/failed`。
  详情统一按段落拼接，日志条目命中关键点时的补充提示另起一段（不再加【关键点】标签），
  且日志型任务暂无「下一目标」一行；顶部统计分开列完成 / 进行中 / 失败 / 未开始。
- 安装单元：`components/upgrade/u011_20261230.tpa` 的子函数 `u011_20261230_camp_chronicle`（缺 SadoEE 营地或 EEex 时跳过）。
- 阶段文案已按脚本/对话补上关键 NPC、敌人、物品、地图的 resref（如 `S!delon1`、`S!clck06`、
  `AR1100`，不写太细）；判定条件与阶段数未变。
- 未做：阶段分支的 `Dead("S!oldon2")` 细分文本（老人党第四阶段统一为通用句）、诸强之争（无进度计数）。
