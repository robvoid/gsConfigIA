# gsConfigIA

当前版本：**v0.8.0**

在 Improved Anvil 环境上叠加的自定义修改，采用「基础 + 增量升级」两层结构：

- **基础修改**：前置 mod（Improved Anvil、gsCombatStats）装好后一次性铺底。
- **增量升级**：后续版本追加内容，按日期批次分成单元（unit）逐个打标记；每个补丁批次在安装器末尾追加一个新组件，组件内部靠标记跳过已完成的单元。

升级时只需把新版目录覆盖到游戏目录并重新运行安装器，不必手动卸载玩家已有的 mod——
WeiDU 只会卸载 gsConfigIA 自己再重装。状态记录在游戏目录下
`_gsmods_external/gsConfigIA_markers/`，设计细节见 [docs/architecture.md](docs/architecture.md)。

## 安装

1. 把仓库里的 **`gsConfigIA/` 目录**（mod 本体，不是仓库根）拷进游戏目录。
2. 装好前置：Improved Anvil、gsCombatStats 及其它 mod。
3. 运行 `Setup-gsConfigIA.exe`：先装「基础修改」，之后按需装对应的增量升级组件（补丁批次越新，组件编号越大）。
   装过旧升级组件的机器不用手动卸载，新组件会自动跳过已完成的单元。

仓库根只放 `README.md`、`LICENSE`、`docs/` 与 git 配置；`gsConfigIA/` 之外的东西都不用装进游戏。

## 修改内容

玩家视角的完整说明见 [docs/modifications.md](docs/modifications.md)；本仓库各文档的作用见下方「文档索引」。

### 基础修改（组件 1）

| 分类 | 概要 | 细节 |
|---|---|---|
| **A 游戏系统** | 界面文本与字体调整（部分内容仍为占位） | [modifications.md §A](docs/modifications.md#detail-a) |
| **B 关卡** | 任务线解禁、审判日 / 德鲁伊线、学徒法袍与法师据点、初始地图 AR0602 改动、图书馆管理员加书；b2 尚未实装 | [modifications.md §B](docs/modifications.md#detail-b)、[iatweaks-port.md](docs/iatweaks-port.md)、[b2-kit-quests.md](docs/b2-kit-quests.md) |
| **C 原版 NPC 定制** | 18 名可入队原版 NPC 重置为 1 级，重配职业 / 宗派 / 属性 / 熟练 / 法术，入队脚本兜底 | [modifications.md §C](docs/modifications.md#detail-c)、[npc-customization.md](docs/npc-customization.md) |
| **D 法术·物品·职业** | 法术调整、属性书减重、SibelNPC 物品调整、SPWII41 兼容 | [modifications.md §D](docs/modifications.md#detail-d) |
| **E 怪物图鉴** | 为 InfinityUI 图鉴补齐 IA 与火神宫怪物条目（当前 370 条数据 / 612 个变体） | [modifications.md §E](docs/modifications.md#detail-e)、[architecture.md](docs/architecture.md) |

### 增量升级（追加补丁组件）

| 单元 | 内容概要 | 细节 |
|---|---|---|
| `u001_placeholder` | 流程占位，无实际修改 | — |
| `u002_20261221` | 修复 v0.8.0 基础版的 AR0602 读档黑屏卡死；修复 c4EternalForce 观察者鸟无限增殖 | [ar0602-load-freeze.md](docs/ar0602-load-freeze.md)、[stutter-troubleshooting.md](docs/stutter-troubleshooting.md) |
| `u003_20261222` | 修复 c4Monk 观察者鸟同源增殖；InfinityUI 雷达 / PC 效果组件每帧回调节流；BSME 法术格快捷键（F1–F11） | [stutter-troubleshooting.md](docs/stutter-troubleshooting.md)、[ui-mods.md](docs/ui-mods.md) |
| `u004_20261223` | 修复 BSME 快捷键标签导致鼠标点击失效，并优化 BSME 标签创建顺序与文本宽度计算缓存 | [ui-mods.md](docs/ui-mods.md) |
| `u005_20261223` | BSME 选项齿轮按钮对齐法术格（Always Open 也由 BSME 自建）；BSME 法术列表按队员 / 模式缓存（阶段一）；修复 AR0602 博德安之盔多发一顶（改为原版 TakeImportItems 落地后按 Shelf1 是否已有再补）；恢复 cdtweaks #3176 缩短/延长的罗曼史对话计时器；屏蔽 SadoEE 营地等候在 AR0602/AR0603 里送 Imoen 去营地；修复 InfinityUI 角色脚本页（高级人工智能）直接点完成不生效；补齐 qin06xd / qin06zs / qin06qs / qin06dz 的 opcode 214 子法术描述 | [ui-mods.md](docs/ui-mods.md)、[ar0602-load-freeze.md](docs/ar0602-load-freeze.md)、[cdtweaks-romance-timers.md](docs/cdtweaks-romance-timers.md)、[sadoee-camp-waiting.md](docs/sadoee-camp-waiting.md)、[modifications.md §D](docs/modifications.md#detail-d) |
| `u006_20261224` | 修复「高级人工智能」选完点完成后仍为默认脚本（恢复被 IA 改成 DEFAULT 的 `partyai.2da` 默认 AI 脚本映射 BDDEFAI）；补齐克拉拉 ToB 变体 `YF_CLA25`；修复假赫克塞特线 `OHHCUT12.BCS` 死亡变量与 `AR0406.BCS` 清理条件；SadoEE 营地等候/洗点选项加提示；`q6dzs2a` 图标改为独立命名的 `q6dzs2a.bam`；给 `qin06dz` / `qin06xd` 的 29 个二级技能名加 ASCII 顺序前缀（`s1` / `a1` / `b1` / `c1`…）以固定 opcode 214 菜单顺序 | [ui-mods.md](docs/ui-mods.md) §2.2、[npc-customization.md](docs/npc-customization.md)、[update-notes.md](docs/update-notes.md) |
| `u007_20261225` | InfinityUI 物品描述窗 `descPicture` 加空值保护（鉴定后空槽伪表不再触发引擎空指针崩溃）；修正「加速物品栏」缓存命中（去掉战斗日志行数门槛，命中只按队员名单/顺序签名判断）；优化物品栏每帧开销（ITM 元数据缓存、纸娃娃快路径、灰显 strRef 集合、负重直读）；把 IA 据点周期奖励上限翻倍（城堡 / 盗贼 20→40，盗贼 36 起死亡；诗人 15→30；法师卷轴 7→14 批；乌玛丘陵树精赠送 9→18 批）；修正图鉴 5 条与 IA 同名同经验怪不一致的原版条目（变种蜘蛛 / 风巨灵 / 邪兽鬼 / 地精 / 妖鬼）；恢复 `partyai.2da` 里 24 个原版 NPC 的 `BD*` 脚本映射（原版队友也可用高级人工智能）；给 26 个 IA 玩家方召唤 / 盟友脚本的回返 AI 加 12 秒无敌人缓冲，走回途中遇敌立刻中断交给原攻击块；qin06xd / qin06qs 扣属性技能用完后在消息栏提示当前剩余属性；修复首次见瑟恩时队伍里有贾希拉会提示 `INVALID_STATE` 并卡住对话（`CERND.DLG` state 6 加通用兜底） | [ui-mods.md](docs/ui-mods.md) §2.3、§2.4、§2.5、[summon-ai-return.md](docs/summon-ai-return.md)、[update-notes.md](docs/update-notes.md) |
| `u008_20261227` | 修复 InfinityUI「加速物品栏」缓存导致显示旧数据的问题：读档、拿取物品、换装后不再复用旧缓存，每次打开物品栏都重建全队角色数据，避免幽灵图标、点不中、图标与实物错配；放宽任务硬限时：Mazzy 救 Pala 2 倍、Jan 救 Jaella 10→20 天、《埋藏的野心》7→21 / 3→14 / 2→14 天、Sibel 见 Virtus 4→14 天与宽限 2→7 天、Nalia 德阿尼斯堡失守计时 `KeepImportant2/3` 7→14 天 | [ui-mods.md](docs/ui-mods.md) §2.6、[quest-timers.md](docs/quest-timers.md)、[update-notes.md](docs/update-notes.md) |
| `u010_20261228` | 消息记录（战斗日志）新增按人员筛选：消息框顶部平铺「全部 / 各队员（最多 6 人）/ 其它」按钮（最多 8 个，窄框自动折两行），选中项用 `[]` 标出；包含队员的主动（造成伤害 / 施法）与被动（挨打）消息，其它为不含任何队员名的行；选中具体队员后下方出现第二行二级筛选（全部 / 施法 / 无效 / 伤害 / 效果移除，默认全部，按消息文字模板分类并与人员筛选叠加）；修复遗产模式基础豁免 ≤4 被减 5 后按字节回绕的问题（钳到 0，旧存档回绕值 251–255 一并修正，`Baldur.lua` `ExpandedLegacyFixSaves=0` 可关；不含额外难度与选单 UI）；附魔武器（`SPWI417`）创造的 4 件临时武器到期后直接消失，不再变成「坏掉的武器」；移除魔法 / 解除魔法、破魔类法术（MagicAttack）与移除学派（opcode 220 / 229）实际移除效果时，在消息记录播报目标失去了哪些法术 | [ui-mods.md](docs/ui-mods.md) §2.7、[legacy-save-clamp.md](docs/legacy-save-clamp.md)、[modifications.md §D](docs/modifications.md#detail-d)、[update-notes.md](docs/update-notes.md) |
| `u013_20261231` | 优化营地 NPC；修复游侠据点「食人魔攻城」在计时到期时误判失败并直接失去据点的问题，麦琳 4 天初期待机与戴伦 3 天时限都改为 7 天；新增伤害飘字（基于 gsCombatStats 伤害钩子）：我方打敌方时在目标头顶飘出伤害数字，颜色同信息记录伤害类型配色，字号 / 飘距随伤害大小变化、逐帧上飘淡出，暴击加「!」，治疗飘绿色数字，可经 `Baldur.lua` `[gsCombatStats]` 调参；并入属性查看器（V 键，原 proto/gsinsp 原型）：查看目标基础信息、Buff 列表、战斗属性、抗性 / 防护 / 免疫 / 熟练度；InfinityUI 物品栏打开三层提速（NOP 强制全量 Lua GC + 原生直刷替代 6 次点头像 + 非当前队友实时内容指纹缓存，附 onOpen 计时与控制台 A/B）；降低抗性类法术 / 技能生效后在消息记录播报目标本次下降的抗性当前值（统一 Lua 监听，不改 SPL，仅队伍相关） | [update-notes.md](docs/update-notes.md)、[architecture.md](docs/architecture.md)、[damage-float.md](docs/damage-float.md)、[gsinspector.md](docs/gsinspector.md)、[ui-mods.md](docs/ui-mods.md) §2.8 |
| `u012_20261230` | 修复「烤鱼宗师」的「铁砧任务编年史」页面关不掉：关闭按钮不再被同区域文字标签挡住，ESC 也能关闭；页面改用 SadoEE 全页模式（暂停 / 压暗，对话结束后自动回到世界菜单之上），读档 / 回主菜单时自动收掉残留页面；姚恩（`JAN8` / `10` / `11` / `12` / `15`）1 级武器熟练度改为十字弓 1 星、武士刀 2 星、连枷 2 星 | [update-notes.md](docs/update-notes.md)、[ia-quest-chronicle.md](docs/ia-quest-chronicle.md)、[npc-customization.md](docs/npc-customization.md) |
| `u011_20261230` | 配合 cdtweaks「更多石肤反馈」（#3430）：石肤层数归零时若上次实际播报不是 0，按同格式补一条 0 层兜底（已报过 0 / 从未播报不补）；修复毁灭魔剑（`SPWI915` / `BLAKBLAD.ITM`）长剑 5 星熟练度：装备期间按法术描述始终按 5 星生效（已有长剑点数不再覆盖），卸下后恢复；装备期间锁定角色记录页的升级 / 转职按钮，防止把临时 5 星带进升级或转职（兼容原版 UI 与 InfinityUI）；把 `BANTTIMG.2DA` 的 `FREQUENCY` 改为 300、`PROBABILITY` 改为 50（队伍闲聊触发更频繁）；在 SadoEE 营地（`SQCAMP`）新增「烤鱼宗师」NPC（`GSQCHRN`，编年史官）：对话打开「铁砧任务编年史」页面，列出 Improved Anvil 的 11 条 GLOBAL 进度任务（微光的秘密、善恶丑·天鹅女圣物／古董石遗物、苏丹尼斯拉的远古秘密、老人党的故事、玛维拉与吉普赛预言、审判日、松鼠：一颗硬坚果、安玛莉尔与第三色之谜、凡雅：风矛之丘后续、拉沃克的事后请求）与 3 条日志型任务（埋藏的野心、SibelNPC 两条），阶段文案附关键 NPC/敌人/物品/地图 resref；未开始且不符合职业／宗派条件的任务隐藏；复制 `wav/` 下全部 `YF_*.wav`（`YF_Cla01`–`YF_Cla34`）与 `bmp/` 下全部 `oh*.bmp`（`OHHEXL.bmp` / `OHHEXM.bmp`）到 `override` | [update-notes.md](docs/update-notes.md)、[architecture.md](docs/architecture.md)、[ui-mods.md](docs/ui-mods.md) §3、[ia-quest-chronicle.md](docs/ia-quest-chronicle.md) |
| `u009_20261227` | 修复盲眼邪教（BeholderPlot）任务在洛山达 / 塔洛斯神殿接不到的问题：恢复阿瓦尔（`BHARVAL`）与纳拉比尔（`BHNALLA`）街头初遇状态的 `AR0900` 区域限制，避免 cdtweaks 全职业据点改写后神殿内重放街头对话与 `EscapeAreaMove`（原地消失重现），无法正式接任务；修复中文消息记录里不同伤害类型文字颜色丢失：把 `dialog.tlk` 伤害反馈模板的 `<DAMAGER>` 挪到句尾，避免 cdtweaks #250 给队友名加的颜色结束标记提前终止伤害类型颜色；修复火焰盾（蓝 / 红）、普通天鹅女羽翼拍击、荆棘术与强酸护盾的反伤无限互弹（补 `206` 自防护；强酸护盾反击改为酸伤）；同步移植 gsCombatStats 0.91.1（承伤 / 治疗两行表头 + 紧凑模式、明细 Top 12） | [architecture.md](docs/architecture.md)、[modifications.md](docs/modifications.md)、[damage-type-colors.md](docs/damage-type-colors.md)、[damage-shield-resonance.md](docs/damage-shield-resonance.md)、[update-notes.md](docs/update-notes.md) |

发布后的新内容按日期批次新建升级单元。

## 文档索引

| 文档 | 内容 |
|---|---|
| [docs/modifications.md](docs/modifications.md) | 玩家版修改清单（A–E 分类的详细说明） |
| [docs/architecture.md](docs/architecture.md) | 架构、目录结构、标记协议、安装模型、图鉴数据流 |
| [docs/npc-customization.md](docs/npc-customization.md) | 原版 NPC 定制化设计稿与验证清单 |
| [docs/iatweaks-port.md](docs/iatweaks-port.md) | IA Rebalance 移植方案（b 关卡） |
| [docs/b2-kit-quests.md](docs/b2-kit-quests.md) | b2 未实装任务线（死灵法 / 浪人）的条件清单 |
| [docs/stutter-troubleshooting.md](docs/stutter-troubleshooting.md) | 卡顿 / 帧率排查记录与观察者鸟增殖根因 |
| [docs/ui-mods.md](docs/ui-mods.md) | UI 类 mod 修改记录（BSME、InfinityUI 等） |
| [docs/ar0602-load-freeze.md](docs/ar0602-load-freeze.md) | AR0602 读档卡死记录与修复 |
| [docs/cdtweaks-romance-timers.md](docs/cdtweaks-romance-timers.md) | cdtweaks #3176 罗曼史对话计时器还原（分析与 u005 实现） |
| [docs/quest-timers.md](docs/quest-timers.md) | 任务硬限时放宽范围、目标值与实现（u008） |
| [docs/sadoee-camp-waiting.md](docs/sadoee-camp-waiting.md) | SadoEE 营地等候（#13）在 AR0602/AR0603 屏蔽 Imoen 送营（分析与 u005 实现） |
| [docs/summon-ai-return.md](docs/summon-ai-return.md) | IA 召唤物 / 盟友回返 AI 的 12 秒缓冲与遇敌中断（分析与 u007 实现） |
| [docs/damage-type-colors.md](docs/damage-type-colors.md) | 中文伤害反馈文字颜色丢失的根因（cdtweaks #250 染色名字提前结束颜色）与 u009 模板语序修复 |
| [docs/damage-shield-resonance.md](docs/damage-shield-resonance.md) | 火焰盾类反伤无限互弹的机制、206 自防护做法、u009 补丁（含强酸护盾改酸伤）及待定的其它受击反伤漏网候选清单 |
| [docs/legacy-save-clamp.md](docs/legacy-save-clamp.md) | 遗产模式豁免字节回绕的机制、u010 的钳 0 修复（含旧存档修正与 `ExpandedLegacyFixSaves`）及后续扩展难度接点 |
| [docs/rejoin-clab-stacking.md](docs/rejoin-clab-stacking.md) | 离队再入队重复刷 CLAB（kit 能力重复）的机制、EEex 思路评估与 206 自保护方案调研（未实装） |
| [docs/damage-float.md](docs/damage-float.md) | 伤害 / 治疗飘字（u013_20261231_damage_float）：颜色、字号、飘距、淡出与可调参数 |
| [docs/gsinspector.md](docs/gsinspector.md) | 属性查看器（gsInspector，u013_20261231）：V 键多窗口交互、显示内容、构建测试与实现备忘 |
| [docs/update-notes.md](docs/update-notes.md) | 各增量更新补丁的更新内容（安装器更新页来源） |
| [docs/packaging.md](docs/packaging.md) | 打包与升级补丁分发流程 |
| [docs/grilledFishItemUpgrades.md](docs/grilledFishItemUpgrades.md) | 铁匠升级物品资料（参考） |

## 注意

- **安装顺序不必强求排最后**：每次补丁在安装器末尾追加一个新的组件编号，安装新组件时内部靠标记跳过已完成的单元、只跑新增单元，不会卸载重装旧组件，也不牵动之后装的其它 mod。
- 但**重装同一个组件**时，WeiDU 仍会先卸载该组件、回滚它自己的改动并删掉它自己装的标记，再让该组件当初跑过的单元重跑一遍（其它组件装的标记不受影响，不会重复叠加）；若在那之后又装过依赖它的 mod，需自行留意顺序。
- 备份在 `_gsmods_external/gsConfigIA_backup/`，不在 mod 目录里，覆盖升级不会丢。
