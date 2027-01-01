# gsConfigIA 架构

在 Improved Anvil（IA）环境上叠加自定义修改的 mod。核心诉求：**前置 mod 装好之后，
后续版本可以只跑一次安装器完成增量更新，不用卸载玩家已有的 mod**。

## 两层结构

| 组件 | 作用 | 安装条件 | 状态标记 |
|---|---|---|---|
| 1 基础修改 | 一次性铺底（系统 / 关卡 / NPC / 法术物品职业） | 已装 IA + 已装 gsCombatStats | `_gsmods_external/gsConfigIA_markers/base.mrk` |
| 2 增量升级 | 之后每版追加的新内容，按单元逐条应用 | 已完成基础修改 | 每单元一个 `upgrade.<unit>.mrk` |

组件照常写进 `weidu.log`；marker 是 COPY 产物，WeiDU 按组件记在 `UNINSTALL.<组件号>` 里，
卸载（含重装前的自动卸载）只会删掉该组件自己写出的标记，其它组件装的标记保留。见下文「安装模型」。

## 目录

仓库根只放文档与仓库配置，mod 本体在 `gsConfigIA/` 子目录里（与 workspace 里
`Hunyuan_Monk/c4Monk` 的结构一致）——发布/安装时把 **`gsConfigIA/` 这个目录**整个拷进游戏目录。

```
<仓库根>/
├── README.md
├── LICENSE
├── .gitattributes /.gitignore
├── docs/
│   ├── architecture.md
│   ├── b2-kit-quests.md       # b2 两条 kit 专属线的条件清单（死灵法 / 浪人）
│   ├── iatweaks-port.md       # b 关卡（任务线解禁）的移植方案，见文末
│   └── npc-customization.md   # c NPC（原版 NPC 定制化）的 1 级重建 + AddKit 设计稿
└── gsConfigIA/             # ← mod 本体，整个目录拷进游戏目录
    ├── gsConfigIA.tp2      # 入口：两个组件 + 前置条件
    ├── lib/
    │   ├── _core.tph       # 标记读写 + 单元调度（gs_marker_* / gs_apply_unit）
    │   ├── ia_bestiary.tph # 图鉴行数据（由 scripts/gen_ia_bestiary_tph.py 生成，勿手改）
    │   ├── c_npcs.tph      # NPC 定制工具函数（gs_npc_*）
    │   ├── c_bestiary.tph  # 图鉴工具函数（gs_bestiary_override_row）
    │   ├── blank.mrk       # 标记源文件（空文件）
    │   └── markers_uninstall.bat   # base 的 AT_UNINSTALL 钩子：兜底删 base.mrk
    ├── components/
    │   ├── base.tpa        # 基础编排：查 base.mrk，按顺序跑五个单元
    │   ├── base/
    │   │   ├── a_system.tpa            # a. 游戏系统（dialog.tlk / 字体）
    │   │   ├── b_areas.tpa             # b. 关卡（b1/b1.5 任务线解禁、学徒法袍出口）
    │   │   ├── c_npcs.tpa              # c. NPC（基础职业 / 属性）
    │   │   ├── d_spells_items_kits.tpa # d. 法术 / 物品 / 职业（含 SibelNPC 物品削弱）
    │   │   └── e_bestiary.tpa          # e. InfinityUI 图鉴补 IA 怪物
    │   ├── upgrade.tpa     # 升级编排：按清单跑 upgrade/ 下的单元
    │   └── upgrade/
    │       ├── _TEMPLATE.tpa   # 新单元模板（不在清单里，不会被安装）
    │       ├── u001_placeholder.tpa
    │       └── u002_20261221.tpa   # 2026-12-21 批次（含 AR0602 读档卡死修复等）
    ├── data/ia_bestiary.csv    # 图鉴条目清单（人工维护的唯一数据源）
    ├── scripts/
    │   ├── gen_ia_bestiary_tph.py   # CSV -> lib/ia_bestiary.tph
    │   ├── audit_ia_bestiary.py     # 静态自检（字段/重名/与生成物同步/游戏目录核对）
    │   └── find_ia_override.py      # 扫出 IA 改过数据的原版图鉴怪（ia_override 名单）
    ├── lang/schinese/{setup,game}.tra
    └── font/ lua/ dlg/ baf/...                             # 资源目录（按需新增，不预留空目录）
```

## 标记协议

标记是 `_gsmods_external/gsConfigIA_markers/` 下的空文本文件，只看文件名：

```
<游戏目录>/_gsmods_external/gsConfigIA_markers/
├── base.mrk                 # 基础部分整块完成（升级组件的安装条件）
├── upgrade.u001_placeholder.mrk
└── upgrade.u002_20261221.mrk       # 每个日期批次一个（发布后的增量升级）
```

- 基础部分只有一个标记：a/b/c/d 只是源码分块，装的时候整块执行、整块记一个 `base.mrk`。
- 升级单元各自一个标记，装过的跳过。
- 放在 `_gsmods_external`（与其它 mod 的工作目录同级）而不是 `gsConfigIA/` 里：换 mod 版本、删掉旧 mod 目录再解压，标记都还在。
- WeiDU 的 `BACKUP` 也指向 mod 目录之外（`_gsmods_external/gsConfigIA_backup/`），玩家覆盖 mod 文件夹升级时不会把历史备份一起带进来。
- 想强制重做：在 WeiDU 里卸载对应组件再装（推荐：只回滚该组件的改动、只删它自己装的标记，
  其它组件的标记保留）；直接删 `.mrk` 再装下一个组件会把缺标记的单元在现有文件上重跑，
  不一定幂等，尽量别这么做。
- 判断逻辑集中在 `lib/_core.tph`；基础组件的唯一标记在 `components/base.tpa` 里直接查/写。

## 安装 / 升级流程

**首次**

1. 装好全部前置：IA、gsCombatStats 以及其它玩家自己的 mod（gsConfigIA 要排在最后）。
2. 运行 `Setup-gsConfigIA.exe`，选「基础修改」→ 五个子文件依次执行，最后写 `base.mrk`。
3. 同一轮里可以顺手选「增量升级」，把当前版本已有的升级单元也装上。

**以后每个版本**

1. 把新版 `gsConfigIA/` 覆盖到游戏目录（`_gsmods_external/` 不要动）。
2. 运行 `Setup-gsConfigIA.exe`，只选「增量升级」。
3. WeiDU 看到该组件已装过，会先卸载旧的（回滚该组件改过的文件，并由它自己的
   `UNINSTALL.<组件号>` 删掉它写出的 marker），再重新安装——它当初跑过的单元
   在回滚后的状态上重跑一遍；更早组件装的 marker 仍在，那些单元不会重复应用。

前提是 gsConfigIA 能被 WeiDU 卸载，也就是它排在 mod 列表末尾。玩家之后若又装了别的 mod，
更新 gsConfigIA 前得先卸掉那些（这是 WeiDU 的正常约束）。

## 安装模型：为什么不用 NO_LOG_RECORD

需要防的是三种「重复安装」：玩家更新版本后重跑安装器、开发期删标记反复试装、
前置 mod（IA / gsCombatStats）升级后重新应用。

最直接的想法是让每个单元幂等（加之前先删/先查），但查证后发现做不到通用：

| 想要的操作 | 障碍 |
|---|---|
| 加物品：`REMOVE_CRE_ITEM` 后再 `ADD_CRE_ITEM` | 该命令删除**同名全部实例**（手册原文 "Multiple instances are removed"）。IA 原本给的多件物品会被塌成 1 件，只对「resref 完全由我们添加」的物件安全。不持有时不报错这点倒是安全的（"Does nothing if an item is not possessed"） |
| 加效果：`DELETE_SPELL_EFFECT` 后再加 | 按 opcode 删**该文件里所有**匹配效果，会连 IA 自己挂的同 opcode 效果一起清掉；`DELETE_ITEM_EFFECT` / `DELETE_CRE_EFFECT` 同理 |
| 先查再加 | WeiDU 没有「某 CRE 是否持有某物品 / 某 SPL 是否已有某效果」的查询函数，只能自己按偏移扫表，成本高、易错 |

三个候选方案：

| 方案 | 做法 | 优点 | 代价 |
|---|---|---|---|
| A | `NO_LOG_RECORD` + 标记，重跑只做没标记的单元 | 更新完全不需要 WeiDU 卸载，gsConfigIA 可以夹在 mod 列表中间 | 无法卸载、没有回滚；IA 升级重写文件后标记还在，修改静默丢失；单元必须幂等（上表说明做不到通用） |
| **B（现用）** | 正常记录 + 标记（marker 随所属组件的 `UNINSTALL.<n>` 自动删） | 重装 = 回滚到装前 + 重跑该组件跑过的单元，单元**不需要**幂等，多件物品也不会塌 | 更新要求 gsConfigIA 能被卸载（排在末尾）；安装期会真的回滚并重写文件 |
| C | `NO_LOG_RECORD` + 每个单元自带快照（应用前把要改的文件备份到 `_gsmods_external/gsConfigIA_snap/<unit>/`，重跑前恢复） | 保留 A 的「不用卸载」，又能干净重跑 | 每个单元要维护「改了哪些文件」的清单，外部多存一份副本 |

现在用 B。等真实内容多了、或确实需要「夹在中间也能更新」时再评估 C；A 的幂等要求在 IA 环境里
基本不可行，不再考虑。

B 的行为在 2026-12-12 用探针 tp2 在 bak 副本实测过：

- 重装输出 `Removing old installation of [...] first` → `Will uninstall 2 files` → `Uninstalled 2 files`；
- `AT_UNINSTALL` 指向的 .bat 收到参数并删标记（两次安装日志里出现两次 `arg=base`，第二次正是重装时的卸载阶段）；
- 新安装开头打印 `PROBE: marker ABSENT at install start`，确认标记在安装前已被清掉；
- 安装中途报错回滚时 `AT_UNINSTALL` 同样触发，失败不会留下过期标记。

两个实现细节：

- 标记文件是本组件 `COPY` 出来的，WeiDU 会按组件记进 `UNINSTALL.<组件号>`，卸载哪个组件
  就只删哪个组件写出的 `.mrk`（实测主游戏目录 `UNINSTALL.1/4/5` 分别只记着各自装的
  `u001`~`u002` / `u003`~`u005` / `u006`；沙箱卸 #6 只删 `u007` 的 marker，`u001`~`u006`
  保留）。**升级组件不要再挂 `AT_UNINSTALL` 做 `upgrade.*.mrk` 通配清理**——那会把旧组件
  的 marker 一起冲掉，下次装补丁时 `gs_upgrade_install` 会把旧单元在已改过的文件上重跑
  一遍（2026-12-26 改掉）。只有 base 还挂 `AT_UNINSTALL`（只删 `base.mrk`）作兜底。
- `commandToRun` 由系统执行、工作目录是游戏目录，所以 `.bat` 里用相对路径
  `_gsmods_external\gsConfigIA_markers\...`；现在只剩参数 `base`。
- 不能用 `AT_UNINSTALL_EXIT`：它在整轮 WeiDU 结束时才执行，重装场景下会排在**新安装之后**，
  把刚写好的标记删掉。

## 三个 WeiDU 解析期 / 运行期的坑（已踩）

- **`REQUIRE_PREDICATE` 必须是组件里的第一条语句**，前面不能有任何动作（`AT_UNINSTALL`、
  `PRINT` 都不行），否则报 `PARSE ERROR ... at REQUIRE_PREDICATE`。所以 `AT_UNINSTALL`
  写在组件的最后。
- **`REQUIRE_PREDICATE` 在解析阶段就求值**，那时 `ALWAYS` 还没执行，`%marker_dir%` 这类变量
  是空字符串，`FILE_EXISTS ~%marker_dir%/base.mrk~` 会恒假（同一条路径放在 `ACTION_IF` 里
  就正常）。所以断言里要写死字面路径 `~_gsmods_external/gsConfigIA_markers/base.mrk~`，
  与 `lib/_core.tph` 的 `marker_dir` 保持一致。
- **`AT_UNINSTALL` 里的路径不能用 `ALWAYS` 变量（`%mod_root%`）**：单独跑
  `Setup-gsConfigIA.exe --force-uninstall N` 时 WeiDU **不执行 `ALWAYS`**，`%mod_root%` 是空的，
  命令变成 `\lib\markers_uninstall.bat`，cmd 只打印 `The system cannot find the path specified.`
  ——钩子静默失效。因为标记是 `COPY` 产物、WeiDU 回滚时本来就会删，这个失效**从结果上看不出来**
  （2026-12-14 安装测试才发现）。改用 `%MOD_FOLDER%`（解析期常量、由 tp2 所在目录决定）即可；
  实测钩子恢复，trace 显示 `arg=[base] cwd=[<游戏目录>]`。

**图鉴数据（e_bestiary）**

数据是「CSV + 生成器」两条腿，改内容只动 CSV：

```
data/ia_bestiary.csv  --gen-->  lib/ia_bestiary.tph  --安装期-->  override/M_RGBST1.lua
（resref/分类/描述/图帧）        （366 段读 CRE + 写 Lua）        （rgBeasts2：新增 205 行、原地更新 161 行）
```

- `python gsConfigIA/scripts/gen_ia_bestiary_tph.py` 重新生成 `.tph`（产物提交）；
  `python gsConfigIA/scripts/audit_ia_bestiary.py <游戏目录>` 自检字段、重名、与生成物是否同步。
- 安装期读 CRE（`READ_LONG 0x08` 名字、`0x14` XP、`0x26` HP、`0x48` AC…），
  分类/描述走 `RESOLVE_STR_REF (@tra)`，**不写死任何 strref**。
  CSV 的 `name_ref` 非空时还会先写对应变体 CRE 的 `0x08` 名字 strref（拆条显示名），再读名字生成条目；
  这一步对 `ia_new` / `qin06mc` 生效，`ia_override` 不允许设 `name_ref`（原版名字不动）。
- 同名多形态按 XP 最大者取代表 CRE（IA 的脚本刷怪常带 0 XP）。
- `grp` / `desc` 一定是带引号的字符串，UI 那边先做 `string.find(grp, "RGG")`。
- `pic` 是共享图集 `override/RGDBST2.BAM`（259 帧，0–258）的帧号，`img` 恒为 `RGDBST2`。
  帧号按代表 CRE 的**动画 ID**（`CRE 0x28`，查 `override/animate.ids`）来定，不是按名字猜：
  同动画 = 进游戏长同一个样子。对照（帧 → 原版怪）就直接读原表每行的 `cre='…' --注释`。
  容易踩的几个：`GOLEM_CLAY 0x7F07` → 80（黏土/石魔像，不是 76 肉躯魔像）、
  `GITHYANKI 0x7F14` → 70、`RAT 0xC300` → 134、`MARILITH 0xE090` → 33、
  `TANARRI 0x1100` → 25（巴洛炎魔，IA 的恶魔亲王/恶魔领主/奥库斯/贝尔查瑞斯克都是这一型；
  别配成 33 六臂蛇魔或 243 影王，那两张都不是带翼长角恶魔）、
  `ANIMATED_PLATE_*`（骷髅王一家） → 75 活动铠甲、`BONEBAT 0xE294` → 188、
  `SKELETON_FIEND 0xEB20` → 189、`OROG_SHAMAN 0xE279` → 130。
  原表没有对应类型时（半兽人、矮人、猫、魔法眼…）才借最接近的帧。
- 卸载靠 WeiDU 对 `M_RGBST1.lua` 的备份还原；`-- GSIA-BEGIN/END` 只是重复安装的守卫与标记。

**四类条目：`ia_new` / `ia_override` / `ia_override_skip` / `qin06mc`（CSV 的 `source` 列）**

CSV 最后三列是 `note,source,name_ref`。`source` 决定生成器输出的 Lua 行：

| source | 行数 | 生成器写入 | 用途 |
|---|---|---|---|
| `ia_new` | 185 | `table.insert(rgBeasts2,{...})`，全部字段（含 `desc` / `grp` / `pic`） | IA 自建/补全怪，图鉴里原本没有，要自带分类/描述/图帧 |
| `ia_override` | 161 | `for _gsia_i=1,gsia_orig_n ...`，**原地更新原版同名行的数值**（不写 `desc` / `grp` / `pic`，不追加行） | IA 改过数据的原版怪，图鉴里已有条目，只需刷新数值 |
| `ia_override_skip` | 4 | 不输出 | 与 `ia_new` 显示名撞车、保留 `ia_new` 的重复行 |
| `qin06mc` | 20 | 同 `ia_new`，整段包 `FILE_EXISTS_IN_GAME ~<代表 CRE>.cre~` | 《淬炼：火神宫》的怪，图鉴里原本没有；可选前置，没装就静默跳过 |

**为什么 `ia_override` 必须原地更新而不是 `table.insert` 同名行**：InfinityUI 的
`rgGetBestiaryStatistics`（`UI.MENU`）按显示名字符串遍历 `rgBeasts` 里**所有**匹配行（不 break），
`rgGetBestiaryPicture` 取最后匹配行，`rgGetBestiaryCategory` 取第一匹配行。同名多行时，缺字段行会把
`nil` 传给 `rgGetBestiaryDesc` 抛 Lua 错（点条目后标题换了、数值与立绘停在上一条），两条都完整则会把
两份 11 行统计拼成 22 行而面板只读前 11 行。因此每个显示名在表里只留一行：

- `e_bestiary.tpa` 在 `-- GSIA-BEGIN` 后先写 `local gsia_orig_n = #rgBeasts2`；`ia_override` 的更新循环
  只遍历 `1..gsia_orig_n`（原版 InfinityUI 的行），不会碰后面 `table.insert` 的新行。
- 匹配键按顺序：先 `name == 安装期从 CRE 0x08 读出的名字 strref`，找不到再回退 `cre == CSV 代表 resref`；
  同译文但 strref 不同/改名对不上的，在 CSV 的 `note` 里写 `target=XXXX` 追加指定原版行 cre
  （目前 `S!ICEGO1 → GOLICE01`）。`audit_ia_bestiary.py` 会检查每条
  `ia_override` 都能在原版 `rgBeasts2` 找到匹配、且不与 `ia_new` 撞显示名。
- CRE 的 XP 为 0（本机 46 条，如 `MEPICE01`）时**保留原版 XP**：更新行是
  `if %gsia_best_xp% > 0 then b.xp=... end`，避免把原版 420 覆盖成 0；其它数值照 IA CRE 更新。
- 分类/描述/图继续沿用 InfinityUI 原版（`RGG_*` / `RGB_*` / tlk `15999` 等），运行期照走 `BestiaryStrings`。

**同名变体拆条（2026-12-20）**：按「35 组同名且等级差 >8」的普查结果落地：

- 35 组里含 S! 的 18 组共 29 个 S! CRE，拆成 **20 条 `IA` 后缀条目**（费罗·甘、巴洛炎魔各拆成 2 条：
  `费罗·甘IA`/`高阶费罗·甘IA`、`巴洛炎魔IA`/`高阶巴洛炎魔IA`）。其中 10 组此前没有 CSV 行 → 新增 11 条
  `ia_new` 行（巴洛炎魔 L20/L30 各一条）；费罗·甘另从已有 `ia_new` 行拆出 `高阶费罗·甘IA` 1 条，
  合计新增 12 条。已有 10 条行改名或改独立：`法师/刺客/圣者/狂战士/精灵/叛军/费罗·甘` 7 条 `ia_new` 改名
  + `S!SUPGOL` 由此前的 `ia_override` 转为独立 `至尊魔像IA` + 两条 qin06mc（见下）。
- `Q6MC_TE` 从 `ia_override` 独立为 `qin06mc` 条目 **火蜥蜴贵族mc**（不再覆盖原版 `SALGRFIR` 行），
  `Q6MC_L1A` 改名为 **贵族风巨灵mc**；原版条目一律不动。
- 22 条 `name_ref` 在 `game.tra` 占 `@25110119..@25110140`（20 个 IA 名 + 2 个 mc 名）。生成器在行处理前
  对相关变体逐个 `COPY_EXISTING` 并写 CRE `0x08` name strref，所以击杀日志与图鉴统计都会落到新显示名；
  没有 `name_ref` 的 `ia_override` 仍沿用原版名字。
- 拆条后 `S!SUPGOL/GOW`（至尊魔像IA）和 `Q6MC_TE`（火蜥蜴贵族mc）不再更新原版行；`S!FERELE`（高阶费罗·甘IA）
  从 `费罗·甘IA` 拆出，`S!BALOR2/F`（高阶巴洛炎魔IA，L30）与 `S!BALOR/H`（巴洛炎魔IA，L20）分列。
  原版 `至尊魔像`、`火蜥蜴贵族`、`巴洛炎魔` 等行保持 InfinityUI/原版数值。

**撞显示名的 4 组**（`ia_new` 与 `ia_override` 同名，保留 `ia_new`，override 标 `ia_override_skip`）：
痛苦的巫妖（`S!GLCHRA` / `GRVLCH01`）、次阶幽灵蜘蛛（`S!SPIDE3` / `SPIDGI01`）、
巨魔贵族（`S!NTROL2` / `TROLDE01`）、幽灵蜘蛛（`S!SPID2H` / `SPIDPH01`）——这 4 条 override 的数值
与对应 `ia_new` 一致（或 XP 为 0），去掉不会丢信息。

**3 条改判为 `ia_new` 的条目**（原 `find_ia_override.py` 把整份 `M_RGBST1.lua` 连 `rgBeasts1`/IWD 表一起扫，
误判成原版已有同名行；现脚本只扫 `rgBeasts2`）：`CESKEL01` 崔米镇创始人（沿用原版同 cre 骷髅战士
`desc=15999` / `grp=RGG_UNDS` / `pic=190`）、`OGREGRSU` 食人魔狂战士（`15998` / `6313` / `121`）、
`FINMEL01` 梅丽珊（自写 `@25110118`、`grp=RGG_BOSS`、`pic=235` 借人类女性首领帧）。
`audit_ia_bestiary.py` 对 `ia_override` / `ia_override_skip` 仍要求三列为空。

`qin06mc` 这 20 条（11 个首领 + 8 个仆从 + 独立的 `Q6MC_TE`）与 `ia_new` 写法一致，区别只在来源与**安装期守卫**：
整条 `table.insert` 块被 `ACTION_IF FILE_EXISTS_IN_GAME ~q6mc_xx.cre~` 包住，没装
《淬炼：火神宫》或该 CRE 缺失时整条静默跳过（不打印「跳过」噪音，也不 FATAL）。
分类：**首领 11 条必须写成 InfinityUI 的 `RGG_BOSS`**，仆从 8 条用 `@25110084`「火神宫·仆从」。
2026-12-16 实测：图鉴的「首领 / 野兽」两页是 `rgGetBestiaryBoss()` 把分类串与
`BestiaryStrings['RGG_BOSS'] .. ', '` **逐字比较**（`UI.MENU:47149-47155`），只认 `grp='RGG_BOSS'`。
原来给首领自建的 `@25110083`「火神宫·首领」会让分类串变成「火神宫·首领, 」，比较不成立，
11 条首领全落到「野兽」页（行首还带着「火神宫·首领, 」前缀）。自建标签在首领页根本不显示，
所以改用 `RGG_BOSS` 不丢信息；`@25110083` 现已无人引用。
桑德文有 11 个同名形态（`q6mc_l`、`q6mc_l1..l9`、`q6mc_la`），CSV 里把 `q6mc_la`（最终战形态，
29659 HP）放在 `variants` 首位当代表，否则会按「第一个存在的变体」取到只有 312 HP 的投影形态。

**SPWII41 附加移除/免疫（d_spells_items_kits）**

`SPWII41`（IA 的进阶隐形，2 个扩展头各 26 条效果）在 `q6xds2.spl` 与 `c4ef001.spl` **都在**时才处理
（嵌套 `FILE_EXISTS_IN_GAME`；再套一层 `spwii41.spl` 存在判断）。用 `ADD_SPELL_EFFECT` 给每个扩展头
插入 5 条效果，`insert_point` 递增 0..4 保证顺序：

1. `321`（Remove effects by resource，target=1 self、timing=0、duration=0、parameter2=0）resource `q6xds2`
2. `321` 同上，resource `q6xds2b`
3. `206`（Protection from spell，target=2、power=6、timing=0、resist_dispel=3、duration=102、parameter1=0）
   resource `q6xds2`
4. `206` 同上，resource `q6xds2b`
5. `206` 同上，resource `c4ef001`

两条 `321` 必须排最前（IESDP：否则会叠加）；`206` 的其余字段照抄 `SPWII41` 原有的 206 保护条目。
沙箱实测两个扩展头均变为 31 条、前 5 条顺序正确。

**物品削弱（d_spells_items_kits → d_sibel_item_nerf）**

SibelNPC 的 15 件超模物品按 `SibelNPC-物品削弱代码方案.md`（仓库根）改数值，另外 22 件只把
描述里手写的「可使用者 / 不可使用者」段剥掉（EE 的物品面板本来就会自己列可用职业）。

- 整段以 `FILE_EXISTS_IN_GAME ~S!sblu01.itm~` 为门：没装 SibelNPC 就整段跳过（不 FATAL）。
- 武器只改扩展头 0 的 `0x16` 骰面 / `0x18` 骰数 / `0x1a` 伤害加值；效果类改 `param1`，
  而且要**同时匹配旧值**（`gs_sibel_set_param`）——锤斧的扩展头里躺着两条 `opcode 12`
  （+20 钝击 与 10d6 暴击），只按 opcode 改会误伤后者。
- 描述换新文本用 `SAY DESC @2601xxxx`（game.tra 里的键），剥段用
  `GET_STRREF` → `INNER_PATCH_SAVE` → `REPLACE_TEXTUALLY` → `SAY_EVALUATED`，正则只吃
  「标题行 + 紧跟的缩进行」，所以 `S!srin02` 段后的「需求: 智慧19」会留下。
- 西贝尔专属三件（`S!sblu01/02/05`）保留手写段，只改数值。

**姚恩物品可用性（d_spells_items_kits → d_jan_item_usability）**

姚恩职业改为战士/法师后，8 件姚恩相关物品（`bolt07`、`S!bolt01`、`S!janbow`、`xbow12`、
`nparm`、`npmisc1`、`npmisc2`、`S!jan01`）的 ITM 可用性位图 0x1e..0x21 里含战士/法师位，
会挡住战士/法师。函数逐件 `COPY_EXISTING`（`xbow12` 在 BIF 里，同样能拷出来），只清含战士/法师的位：
`0x1f &= 0x06`（清 Cleric-Mage(8)、Fighter(11)、Fighter/Druid(12)、Fighter/Mage(13)、
Fighter/Cleric(14)、Fighter/Mage/Cleric(15)；保留 Cleric/Thief(9)、Cleric/Ranger(10)）；
`0x20 &= 0xF0`（清 Fighter/Mage/Thief(16)、Fighter/Thief(17)、Mage and Sorcerer(18)、Mage/Thief(19)；
保留 Paladin/Ranger/Thief/Elf）。阵营、种族与牧师/盗贼等其它限制保留。`S!janbow`/`S!jan01` 位图本来就是 0，no-op。
另外 `S!jan01`（姚森冒险服改良型）的物理伤害抗性四条（op 86 挥砍 / 87 钝击 / 88 穿刺 / 89 投射）由 25 改为 15，
鉴定描述换成 `SAY DESC @26100125`（game.tra，与 15% 文本一致）。

**任务线解禁（b_areas → b_iatweaks_quests）**

把 Improved Anvil Rebalance（IATweaks 300/301/302/303）里「任务线对任意主角开放」的部分重做进 base 的 b，
方案与逐文件对照见 [iatweaks-port.md](iatweaks-port.md)，这里只记落地要点：

- 覆盖四条线：吉普赛（`AR0411`）、码头·利马克（`AR0300`）、微光的秘密与善恶丑（`AR1100`/`AR1107`/`AR0500`/
  `AR0511`/`AR0705`/`ARia18`/`AR1401`/`AR1106`/`S!rune1`/`AR0404`），以及对应掉落与锻造
  （`AR0310`/`AR3014`/`AR3017`/`AR0410`/`AR1514`/`pirmur01`/`s!clck03.itm`/`BOTSMITH.DLG`/`WSMITH01.DLG`）。
- 利马克那条**只拆掉了显性门，实际没解锁**：`AR0300` 两块除了 `Class(MAGE_ALL)` 还要
  `PartyHasItem("S!robe01")` + `Iarobeforged=1` + `Chapter>5`。`S!robe01` 只有 `cespy.d`/`crom.d` 的 robe 分支
  产出（无职业判定，但要 `Iaclck29made=1` + 材料 + 75000 金），而 `Iaclck29made` 全库只有 `AR0411.baf`
  一个带 `Class(Player1,MAGE_ALL)` 的块会置 1（`Iarotaforge=1` 也全在职业分档的 9 块网格里）。
  所以非法师拿不到法袍 → 利马克永远不出现；那两处删除留着无害，由同文件的
  `b_mage_stronghold` 学徒法袍出口覆盖解开。
  （`BOTSMITH`/`WSMITH01` 里开的 `clck29` 分支是消耗 `clck29` 的配方，不产出法袍，救不了这条。）
- 一律 `COPY_EXISTING … DECOMPILE_AND_PATCH … REPLACE_TEXTUALLY`，不整文件替换；跨行图案只写
  `[ %TAB%%LNL%%MNL%%WNL%]+`，不在图案里写字面换行（tp2 是 CRLF、WeiDU 反编译出来的是 LF）。
- 浪人门两种宗派符号都要吃：`\(Kit(Player1,VAGRANT)\|Kit(Player1,c4JediA)\)`。原因是 `Kit()` 比的是数字，
  编号在编译那一刻定型（IA 用 `EXTEND_TOP ~AR1100.BCS~ ~…/AR1100.BAF~`，`ADD_KIT` 又是动态取号），
  本机同一份 install 里两种编号并存：一部分文件是 16431（现在的 `c4JediA`）、一部分是 16426（`VAGRANT`）。
- `BALDUR`/`BALDUR25` 里「没做完就收走 S!axe02/03、S!leat05」的块写成 `OR(n)`，直接删一行会让整块永远为假，
  所以把那条 `!Class(Player1,RANGER_ALL)` 换成 `True()`；`S!robe01` 销毁块用 `baf/b1_no_mota.baf` →
  `baf/b1_empty.baf` 整块对掉。
- 每个文件装完用 `COUNT_REGEXP_INSTANCES` 数剩余门槛，不符预期 `PATCH_WARN`——IA 换写法时能立刻看见，
  不会像上游那样「图案没匹配上、安装却显示成功」。
- 唯一被拆掉的死灵法条件是锻造对话里两条护符分支（`S!amul05`/`S!amul06`）：上游图案把
  「法师 + 死灵法 kit」整段删了，b1 照抄，所以现在只看材料。要恢复只用改那两条图案。死灵法任务线
  （`AR0411` 旧 Ones 4 块、`AR0809`/`AR2802`/`AR2811`/`AR3014` 容器块、`AR0602`/`AR0711` 反向 `!Kit`、
  `cespy.d`/`crom.d`/`iaorcus.d`）一处没动。
- **没做** IATweaks 303 的 `AR0411` 熔炉/学徒那两块：上游图案本身写错（`LastSeenBy(Myself)`、
  要求 `Global` 紧邻）；后来由同文件的 `b_mage_stronghold` 以「出口改 1 + 无职业镜像块」
  落地（见下面「据点法袍」）。

**图鉴条目与文案（2026-12-20 现状）**

**规模**：`data/ia_bestiary.csv` **370 行** = **185 条 `ia_new`** + **161 条 `ia_override`**
+ **4 条 `ia_override_skip`** + **20 条 `qin06mc`**。安装期往 `rgBeasts2` 写 **205 行新条目**
（`ia_new` 185 + `qin06mc` 20；`qin06mc` 只在装了《淬炼：火神宫》时写入）并**原地更新 161 行**原版条目
（4 条 `ia_override_skip` 不输出）：`ia_new` / `qin06mc` 自带分类/描述/图帧，`ia_override` 只刷新
原版同名行的数值、其余字段沿用 InfinityUI 原版（见上一节）。其中 22 条带 `name_ref`（20 个 S! 拆条 +
2 个 qin06mc 独立名），TRA 名字占 `@25110119..@25110140`。

**描述来源**（`ia_new` 185 行）：

| 来源 | 行数 | 说明 |
|---|---|---|
| 自写 tra | 68 行 / 55 段 | `@25110040` 高阶魔像共用 ×9、`@25110041` 龙巫妖 ×2、`@25110043..63` 人类一带、`@25110064..82` 单类魔像与 boss；b29ed8b 新增 @72–82（11 段），27d2184 新增 6 条但复用已有 tra，2026-12-16 新增 11 个高 XP 首领 + 2 个杂兵（`@25110105..117`，13 段），2026-12-20 梅丽珊 `@25110118` |
| 原版 tlk | 14 行 | `15999` 骷髅、`16000` 巨蜘蛛（UI 对 15000<strref<16100 会自动去掉首行名字）；含改判补全的崔米镇创始人 `15999`、食人魔狂战士 `15998` |
| 复用 `RGB_*` | 103 行 | InfinityUI 的 `BestiaryStrings`，含精灵的 `RGB_ELVE`；新增拆条 12 条 + `至尊魔像IA`（`RGB_GOLJ`）也复用原版描述；其中 2 行（大主教卡祖尔、终结者）用的 `RGB_BOSS` 各语言都是空串，首领页无描述 |

`ia_override` 161 条**不新增 tra、不改描述**——它们的 `grp`/`desc`/`pic` 全部留空，由 InfinityUI
原版条目提供（`RGB_*` / `RGG_*` / tlk strref）；另 4 条 `ia_override_skip` 因与 `ia_new` 撞显示名
不输出。所以新增自写文案的活只落在 `ia_new` 与 `qin06mc` 上。

`qin06mc` 20 行中 19 行**全部自写 tra**（`@25110085..103`；`Q6MC_TE` 那条复用 `RGB_SALA`），文案取《淬炼：火神宫》的对话与物品故事后精简到
45–60 字：首领段写来历与打法特征（如埃克瑟科「只要还有仆从活着，他就杀不死」、加尔贡的死亡联动），
仆从段只写一两句。图帧同样按动画 ID 对：火蜥蜴 `0xE900` → 140、冰蜥蜴 `0xE910` → 39、
双头巨人 `0xE010` → 63、土元素 `0x7300/0x7301` → 56、火元素 `0x7310/0x7311` → 57、
`salamander` 外的白焰人形 `0x7314` → 79、气元素 `0x7320/0x7321` → 55、蛇人三型
`0xED00/ED10/ED20` → 222/219/221、矮人战士 `0x6102` → 54、骷髅 `0x6403` → 197、
半巫妖 `0x7F0E` → 172、巨灵 `0x7F05` → 41；只有女性精灵法师 `0x6211` 原表没有对应类型，
借了 178（黑袍女性）。

**自写文案的两条规矩**（都是踩过才定的）：

1. **先查 D&D 原型，但弱点不照抄设定。** 魔像类里琥珀（B/X Expert Set）、宝石（2e Gemstone Golem）、
   硬木、秘银（3.5 MM）、蛛网（3.5 MM III）、黏土有官方原型，描述按设定写；但 IA 的魔像
   火/冷/魔法抗性一律 100，照抄「木魔像怕火」会跟面板上的抗性表打架。**弱点按 CRE `0x60..0x63`
   实测**（挥砍/粉碎/穿刺/远程，数字越大越抗打）：琥珀相对最怕挥砍（75/85）、宝石与「禁魔监狱的探子」
   最怕粉碎（75）、钱币最怕穿刺（75，远程也只有 75）、奴隶穿刺 0；其余高阶魔像三类物理 90–100、
   远程一律 100，合写一段 `@25110040`。没有官方原型的（钱币、元素、符记、超级、精华、奴隶、幻影、
   远古、镜、皮革）只按名字/动画/数值写。
2. **长度压在 45–60 字**，和抗性表并排显示不挤。

**boss 条目的三个坑**：

- **图鉴按显示名字符串匹配**（`Infinity_FetchString(entry.name)`），差一个字就是两条，同名才会互相覆盖。
  所以两只「图书管理员」不冲突：`S!bolich` = 图书管理员（巫妖，strref 103724）、
  `s!libmag` = 图书馆管理员（人类，103763），各成一条。
- **要给原版已有的怪改数据，用 `ia_override` 而不是 `ia_new`**：`ia_new` 自带 `grp`/`desc`/`pic`，
  重名会让 InfinityUI 按显示名匹配到多行；`ia_override` 不写这三列，生成器会在原版同名行上原地刷新数值，
  文案照旧。原版图鉴里已有、IA 又改了数据的怪现为 **161 条生效 + 4 条撞名跳过**（名单可随时用
  `scripts/find_ia_override.py` 重扫；脚本只扫 `rgBeasts2`，IA 改版后跑一遍看有没有新增）：

  ```
  python gsConfigIA/scripts/find_ia_override.py --infinityui <InfinityUI 目录> --game <游戏目录>
  ```

  识别口径是「override 里的非 `S!` CRE」∩「原版 `rgBeasts2` 图鉴 `cre='…'`」，IA 自建怪一律 `S!` 前缀，
  故不混入；与 `ia_new` 撞显示名的（4 组）标 `ia_override_skip`。注意跨 mod 的非 `S!` CRE
  （如 qin06mc 的 `Q6MC_TE`/`Q6MC_L1A`）会绕过这个假设，重扫后要人工排除或改归 `qin06mc`。
- **IA 的 boss 常常两边表都没有**：奥库斯（`S!orcus`）原本既不在原表也不在 CSV，
  所以图鉴里根本没有它（击杀不产生日志），2026-12-14 才补行。补 boss 前先按名字把两边都查一遍；
  IA 的 boss 在 CRE 里 EA 常写 128 NEUTRAL、脚本刷的怪 XP=0，按 EA/XP 单条筛会漏。

**分类**：`grp` 用 `@25110001..@25110042` 的伪层级标签（「魔像·琥珀」这类）加 2026-12-14 新增的
`@25110074`「魔像·皮革」；`qin06mc` 首领 11 条用 `RGG_BOSS`（首领页只认这一个键，见上文
「四类条目」那节）、仆从 8 条用 `@25110084`「火神宫·仆从」；
其余复用 InfinityUI 的 `RGG_*`。2026-12-16 新增 `@25110104`「精灵」（奴隶工头用，`pic` 61）与
`@25110116` 的「混乱」（直接复用 `RGG_MIST`，雾状）；2026-12-20 新增 `@25110118`（梅丽珊）。
`@25110118` 是梅丽珊描述；`@25110119..@25110140` 已用于 22 个拆条显示名（`name_ref`），
`@25110141..@25110236` 已用于 u005 的 96 个 qin06 子法术描述（`u005_20261223_subspell_descriptions`），
新增自写描述从 **`@25110237`** 起排。

## 原版 NPC 定制化（c_npcs，已实装）

设计与逐 NPC 清单见 [npc-customization.md](npc-customization.md)（2026-12-19 已配置 18 名 NPC，含阿诺门 / 娜里亚 / 维康妮亚转职、艾德温改术士）：

- 范围：只处理**新入队**的原版可入队 NPC，旧档兼容不在本次范围内；所有等级变体 CRE 都要处理。
- 方案：安装期把 CRE 静态重建（1 级或指定转职等级组合：class/kit、HP、熟练、已知法术与记忆槽、派生值）；
  NPC override 脚本里用一次性 local 变量守卫做入队初始化，`!Kit(Myself,<kit>)` 时补一次 `AddKit(<kit>)`。
  JoinParty 入队时引擎会按 CRE 当前 kit 处理 CLAB，静态 kit 已正确时不再 AddKit，避免 1 级被动叠两次。
- 不要在安装期手动补新 kit 的 CLAB；0 级重练方案已否决（跳级会丢 1 级熟练/法术选择）。
- XP / 入队经验：采用 EEex Lua 精确同步（`M_GSNPC.lua` 的 `GS_NPC_JOIN(xp_deduct)`）；
  无 EEex 时跳过 `BD_JOINXP=1` 短路、回退原版档位块。转职 NPC 的 `xp_deduct` 由安装期读
  `xplevel.2da` 取第一职业当前等级门槛（Anomen Fighter 7=64000、Nalia Fighter 9=250000、
  Viconia Mage 10=250000），同步目标 = 主角 XP - xp_deduct，避免第一职业等级白嫖。
- 转职（dual-class）：`0x273` 写组合职业（FIGHTER_CLERIC / FIGHTER_MAGE / CLERIC_MAGE），`0x10`
  写第一职业 original-class 位，等级字节按组合职业内部名顺序；第一职业熟练写 opcode 233 的
  original 位（`points=0 original=N`），第二职业写 active 位；Viconia 魔抗用 `keep_mr=1` 保留。
- 改职业为术士（艾德温）：`SORCERER`（19）+ kit `TRUECLASS`（0x4000）；专精法师只有 CRE kit 字段，
  换成术士时 `0x10` 的 Mage 原职业位一并清掉即可，无额外专精 flag。术士的 memorized spells 表需把
  每个已知法术按每日法术位重复写入（`gs_npc_add_memorized_spell`，用 WeiDU `ADD_MEMORIZED_SPELL`），
  记忆槽数取 `mxsplsrc.2da` 1 级（3 格）。
- 1 级豁免不再占位：安装期读 `savewar/saveprs/saverog/savewiz/savemonk.2da`（`gs_npc_saves_from_2da`），
  按 class 与各职业等级取标准值，多职业/双职业逐项取各表最小；盗贼技能默认清 0，`open_locks` 参数可写开锁
  （克拉拉 `open_locks=50`）。
- 文件落点：`components/base/c_npcs.tpa`（逐 NPC 配置）+ `lib/c_npcs.tph`（工具函数，含
  `gs_npc_add_memorized_spell` / `gs_npc_xp_for_level` / `xp_deduct` / `gs_npc_remove_ia_join_xp`；
  该文件在 tp2 的 `ALWAYS` 里 INCLUDE，base 与升级单元共用）
  + `baf/c_npc_join.baf` + `lua/M_GSNPC.lua`。
- 与 IA 的冲突：IA 在入队对话（21 个对话的 `JoinParty()` 前）注入
  `ReallyForceSpellRES("S!xp",Myself) JoinParty()`，`S!xp.cre` 的 `S!xp.bcs` 会按 `Player1` XP 分块
  `AddXpObject`（1000000/333333/100000/33333/10000/3333）把 NPC 顶回接近主角，导致转职 NPC 扣掉的
  第一职业 XP 被补回（例如阿诺门/娜里亚各多 33,333）。有 EEex 时安装期由
  `gs_npc_remove_ia_join_xp` 从已定制 NPC 的入队 DLG 里移除 S!xp 调用（只留 JoinParty）；无 EEex 时
  不移除、保留 IA 的动态补经验。完整机制、源码位置与新增 NPC 检查清单见
  [npc-customization.md](npc-customization.md) 的「IA 的 `S!xp` 入队动态补经验机制与冲突」。

## 新增内容

**升级单元（发布后收集玩家反馈的增量升级）**

1. 复制 `components/upgrade/_TEMPLATE.tpa` 为 `uNNN_<名字>.tpa`，函数名与文件同名。
2. 在 `components/upgrade.tpa` 的 `INCLUDE` 与 `ACTION_FOR_EACH` 清单里各加一行
   （顺序即执行顺序）。
3. 每次重装所有升级单元都会重跑，所以改已发布的单元是允许的（不会叠加）。但如果某一步
   天生不可重复（例如往 `dialog.tlk` 追加字符串），仍然应该新建单元、不要改旧的。

**基础单元**

只有在还没发布、标记尚未产生时才改 `components/base/*.tpa`。基础部分一旦发布就视为冻结；
后续所有演化都走升级单元。**当前本版本尚未发布：新内容（包括据点法袍）都直接写进 base**；
`components/upgrade/` 留给发布后收集玩家反馈的增量升级（按日期批次命名 `uNNN_YYYYMMDD.tpa`，同批次多项内容放同一文件；当前有 `u001_placeholder` 与 `u002_20261221`）。

## 计划：b 关卡（IATweaks 任务线解禁）

`components/base/b_areas.tpa` 的设计稿写在 [iatweaks-port.md](iatweaks-port.md)：把 IA Rebalance
里「任务线对任意主角开放」的部分重做进 b，并补上游没做到的。分两层，可分别上线：

- **b1 职业泛化**：拆掉吉普赛 / 利马克 / 微光 / 善恶丑的职业类门槛，并补上上游没做的
  奖励侧缺口（`BALDUR`/`BALDUR25` 里非游侠收走任务物品那几段）。上游的 302/303 已经分别
  处理了掉落与部分锻造，方案里核对过分工。利马克只拆到显性门，实际入口在学徒链上，
  验收归据点单元（见上一节与方案 §1.6）。
- **b2 kit 专属大线**：《The Old Ones》（死灵法）与《The Ancient Secret of Suldanesselar》
  （浪人）——上游明确没做，需要 BCS + DLG + 物品三处一起改。两条线的逐条条件、
  任务门/奖励门/噪音的分类、以及两个结构性死结（死灵法的 `S!robe01` 依赖据点、浪人的
  `S!misc45` 单份矛盾）见 [b2-kit-quests.md](b2-kit-quests.md)。
- **b1.5 长尾（2026-12-16 已落地，`b_areas.tpa` 的 `b_iatweaks_jd_druid`）**：
  IATweaks 组里 b1 没覆盖的另外两个「对任意主角开放」组件——306 审判日（`AR3000`、`S!FSDRAG`、
  `AR3024`、`S!TORGAL` 与 `BOTSMITH`/`WSMITH01` 的 JD 锻造）与 307 德鲁伊《埋藏的野心》
  （`CECHALLE`、`TRCUT07`、`UHRANG01`、`AR1202`、`AR1403`、`AR1901`、`AR4500`）。
  纯删职业/阵营门 + 一处 XP 门槛；大德鲁伊头衔本身仍保留 `Class(Player1,DRUID_ALL)`。
- **据点法袍（2026-12-16 已进 base，`components/base/b_areas.tpa` 的 `b_mage_stronghold` +
  `baf/b_mage_stronghold.baf`）**：
  IA 的「扩展法师据点」学徒链只看职业；上游 303 对球体熔炉的替换只生效了 2 块，非法师至今无法
  启动学徒/熔炉链。`b_mage_stronghold` 保留 IA 原代码，只把 `AR0411` 的失败出口 `Iarotaforge=2`
  改成 1，并用 `EXTEND_TOP` 加 4 个无职业镜像块（3 个 Apprenti 成功路径 + 1 个 `Iaclck29made`，
  条件 `!Class(Player1,MAGE_ALL)`）与 1 个旧档迁移块（把非法师旧档已是 `Iarotaforge=2` 的改回 1），
  让任何主角都能拿 `clck29` 并置 `Iaclck29made=1`，从而在
  凯斯皮纳/克伦威尔处锻造 `S!robe01` 并触发利马克。球体认领（原版 `LAVOK.DLG` 的
  `Class(MAGE_ALL)` + `PlayerHasStronghold=0`）不在本函数内，交给「全职业据点」类 mod；
  死灵法《The Old Ones》入口仍要 b2 另处理（`HasItemEquiped("S!robe01",Player1)` 非法师穿不上）。
  细节见 [iatweaks-port.md](iatweaks-port.md) §1.5 的「2026-12-16 落地」。
- **图书馆管理员加书（2026-12-16 已进 base，`b_areas.tpa` 的 `b_libmag_books` +
  `d_spells_items_kits.tpa` 的 `d_tome_weight`）**：`S!LIBMAG.BCS` 没有任何加物品动作，所以直接往
  `s!libmag.cre` 背包加 8 本属性书（BOOK03..BOOK07 各 1 本、BOOK08 3 本；`IDENTIFIED` 且不设
  undroppable，`INV` + `NOMOVE` 只填空格、不覆盖原装备）；六本属性书重量 25 -> 1，描述里的
  重量文本也同步替换。加书在 b、改重量在 d。
- **SoD 导入标记（2026-12-16 已进 base，`b_areas.tpa` 的 `b_sod_import_flags` +
  `baf/b_sod_import.baf`）**：`EXTEND_TOP` 往 `AR0602.BCS` 开头挂独立块，条件
  `Global("BD_HAVE_SOD","GLOBAL",0)`，置 `BD_HAVE_SOD=1` 与 `BD_SOD_IMPORT_01..11=1`；
  只对非 SoD 导入的新档生效（实际从 SoD 导入的档 `BD_HAVE_SOD=1`，块不触发，仍由
  `BDSODIMP.bcs` 逐件检测），后续区域按标记在容器/商店/NPC 处出现对应 11 件 SoD 版物品。
- **黄金泡裤（2026-12-16 已进 base，`b_areas.tpa` 的 `b_bg1_pantaloons`）**：`AR0602.BCS` 里
  `Global("BG1Pantaloons","GLOBAL",0)` + `PartyHasItem("MISC47")` 的块把物品判定换成 `True()`
  （保留 Global 0 守卫，每档只触发一次），任何新档都会由 `Picture1` 给出 `MISC47` 黄金泡裤。
- **博德安之盔（2026-12-16 进 base，2026-12-23 `u005_20261223_ar0602_helm_fix` 修正重复）**：
  原版 `AR0602` 的 `TakeImportItems` 块用
  `ActionOverride("Shelf1",TakeItemListPartyNum("IMPORT03",1))` 处理图书馆书架 `Shelf1` 的
  `IMPORT03` 物品（`HELM07`/`MISC72`/`MISC73`/`RING25`）。该动作在队伍里一件列表物品都没有时
  会创建 `IMPORT03.2DA` 的默认值（就是 `HELM07`），所以**新开局原版本来就会往 `Shelf1` 放一顶**；
  导入档带了 `HELM07` 时则由原块把它搬进 `Shelf1`。base 的 `b_baldur_helm` 第二块
  （`!PartyHasItem("HELM07")` 时直接 `CreateItem("HELM07")`）因此会让新开局多出一顶。
  u005 把该块的 `CreateItem` 换成 `GS_BALDUR_HELM_CHK=1` + 3 秒 `GS_HELM_CHK` 计时器登记，并用
  `EXTEND_BOTTOM` 挂 `baf/u005_ar0602_helm_chk.baf` 到脚本末尾：等 `TakeImportItems=1` 且计时器
  到期后查 `!HasItem("HELM07","Shelf1")` 且 `!PartyHasItem("HELM07")` 才补一顶（覆盖导入档只带
  MISC72/73/RING25、把回退名额用掉的边角情况），然后置 `GS_BALDUR_HELM_DONE=1` 结案；顶部块 1
  （队伍已有 `HELM07` 只设 `GS_BALDUR_HELM_SHELF` 守卫、交给原版搬入）不变。只在新开局登记，
  旧存档不会补盔。
- 三处 `EXTEND_TOP` 都带「已存在就跳过」守卫（`FILE_CONTAINS_EVALUATED`）：`AR0411` 镜像块用
  `b_mage_stronghold.baf` 首个迁移块里的 `GS_B_MIRROR`，`AR0602` 的 SoD 块查 `BD_SOD_IMPORT_01`、
  博德安块查 `GS_BALDUR_HELM_SHELF`，避免基线异常时把块叠成两份；u005 的底部延迟检查块查
  `GS_BALDUR_HELM_DONE`。
- **罗曼史计时器还原（2026-12-23 `u005_20261223_romance_timer_restore`）**：cdtweaks #3176 会把
  8 名 BG2 罗曼史 NPC 在 SoA/ToB 脚本与对话里的 `RealSetGlobalTimer`/`SetGlobalTimer` 时间按
  「原值 × 安装时填的百分比 / 100」改写。u005 读
  `weidu_external/cdtweaks/backup/3176/READLN.3176.TEXT` 里的百分比，对 28 个文件做
  `DECOMPILE_AND_PATCH`，按 `ceil(当前值 × 100 / 百分比)` 还原（百分比 <100 且结果为 0 时按 1，
  覆盖 Jaheira 的 1 被截成 0）；无 READLN 记录（未装或非交互安装）或百分比为 100 时跳过。
  详见 [cdtweaks-romance-timers.md](cdtweaks-romance-timers.md)。
- **SadoEE 营地等候（2026-12-23 `u005_20261223_sadoee_imoen_camp_block`）**：SadoEE #13 的
  `M_SQWAIT.lua` 每 300 ms 扫队伍，任何离队成员都可被送去 `SQCAMP`；但在 AR0602/AR0603 把
  Imoen 送去营地后，AR0603 出口的 `TELE0700.BCS → cut01` 里
  `ActionOverride("Imoen", LeaveParty / GivePartyAllEquipment / DestroySelf)` 只作用于当前区域
  AR0700，对 `SQCAMP` 里的 Imoen 全部失效，真正的 `IMOEN.CRE` 会留在营地。u005 在
  `override/M_SQWAIT.lua`（SadoEE v1.0.20，带 marker 校验）插入 `sqwait_blocked(sp)`
  （`sp.m_resref` 为 `IMOEN` 且当前可见区域为 `AR0602`/`AR0603`），在 `tick()` 登记 pending、
  询问前检查与 `SQWait_ToCamp()` 入口三处拦截；不改对话/脚本，其它队友与区域不受影响。
  详见 [sadoee-camp-waiting.md](sadoee-camp-waiting.md)。
- **InfinityUI 脚本页完成按钮（2026-12-23 `u005_20261223_infinityui_script_done_sync`）**：
  引擎 `OnScriptButtonClick` 打开 `CHARACTER_SCRIPT` 前把 `m_nSelectedScript` 置 -1，而
  `UI.MENU` 的 `onOpen` 先用旧 `currentPanelID`（`CUSTOMIZE_ID`=17）算 `doneEnabled` 得 true、
  之后才设 `SCRIPT_ID`（11），待点「完成」时 `OnDoneButtonClick` 内部再查
  `IsDoneButtonClickable`（panel 11 要求 `m_nSelectedScript >= 0`）失败并静默返回，导致
  「高级人工智能」已高亮时直接点完成不保存 11 个选项与脚本。u005 在 `onOpen` 先设
  `SCRIPT_ID`、按当前高亮行调 `Infinity_OnScriptItemSelect(scriptList_idx - 1)` 同步引擎索引，
  再算 `doneEnabled`；并给 `scriptOptions[scriptList_idx]` 取值加范围判断避免行号 >11 报错。
  只在 `my__RDR.lua`（InfinityUI）存在时处理 `override/UI.MENU`，改前校验 marker。
  详见 [ui-mods.md](ui-mods.md) §2。
- **「高级人工智能」脚本映射（2026-12-24 `u006_20261224_partyai_default_ai`）**：IA 的
  `lib/core/2da.tph` 把 `partyai.2da` 中所有 `BD*`（含默认单元格 `BDDEFAI`）替换成
  `DEFAULT` 以禁用队伍自动 Beamdog AI 脚本；引擎 `OnDoneButtonClick` 用
  `C2DArray::GetAt(partyai.2da, "AI_SCRIPT", 角色脚本名)` 解析「高级人工智能」，玩家
  自建角色查到默认单元格 `DEFAULT` 导致脚本设置失败（停在 DPLAYER3）。u006 只把默认
  单元格恢复为 `BDDEFAI`，保留 NPC 各行的 `DEFAULT`（IA 行为不变）。
  动机、全量恢复后果与未决风险（2DA `DEFAULT` 替换语义）先记在
  [partyai-default-ai.md](partyai-default-ai.md)，后续再处理。
- **克拉拉 ToB 变体与假赫克塞特线（2026-12-24 `u006_20261224` 追加）**：
  `u006_20261224_clara_cla25` 对 `YF_cla25.cre` 复用 `gs_npc_*` 重建流程（与 base 的
  `YF_clara` 同配置：THIEF/qin06dz、HP 6、力 17 敏 18 体 16、武士刀/短剑 1 星、开锁 50、
  补回 opcode 360），并给 `YF_CLA25.BCS` 挂入队块。`u006_20261224_clara_ohhcut12` 给
  `OHHCUT12.BCS` 的 `ActionOverride("hexxat",Kill("OHHFAK"))` 后补
  `SetGlobal("SPRITE_IS_DEADOHHFAK","GLOBAL",1)`；`u006_20261224_clara_ar0406` 把
  `AR0406.BCS` 的假赫克塞特清理块改为 `HasDLC("hexxat") + InMyArea("ohhfak") +
  OR(3)( InMyArea("hexxat") / InMyArea("YF_Clara") / Dead("hexxat") )`。两处 BCS 补丁都
  走 `COPY_EXISTING ... DECOMPILE_AND_PATCH`，先查目标标记串（已改过跳过），改后
  `COUNT_REGEXP_INSTANCES` 自检不符时 `PATCH_WARN`。

- **InfinityUI 物品描述窗 `descPicture` 空值保护（2026-12-25 `u007_20261225_infinityui_identify_descpic_guard`）**：
  鉴定后 `itemDesc.item` 可能变成空槽伪表（只有 `icon`），`ITEM_DESCRIPTION` 的
  `bam lua "itemDesc.item.descPicture"` 得 nil 会让引擎 `CResRef::CResRef` 读空地址崩溃。
  u007 只把表达式改成 `((itemDesc and itemDesc.item and itemDesc.item.descPicture) or '')`
  并写标记 `gs_u007_identify_descpic_guard`，不改角色/槽位流程；详见
  [ui-mods.md](ui-mods.md) §2.3。

- **InfinityUI 物品栏加速缓存命中修正（2026-12-25 `u007_20261225_infinityui_fastload_cache`）**：
  `rgGetPcNames()` 每帧在 `#combatLog < 7` 时把 `rgEmptyLog` 清零，导致
  `RgInvPartyFastLoad` 的缓存几乎总不命中、每次打开物品栏都重跑 `rgUpdateSlots()`。
  u007 去掉该日志门槛，`INVENTORY.onOpen` 仅在队员按位名字串签名
  `rgCharNames ~= rgCharInvNames` 变化时重建，标记 `gs_u007_fastload_cache`；详见
  [ui-mods.md](ui-mods.md) §2.4。

- **InfinityUI 物品栏缓存安全化（2026-12-27 `u008_20261227_infinityui_fastload_always_rebuild`）**：
  u007 的名单签名缓存只在「队员名单/顺序变化」时重建，读档、拿取物品、换装后
  `characters[]` 仍是旧快照，可能显示幽灵图标、点不中、图标与实物错配。u008 把
  `INVENTORY.onOpen` 的缓存门（u007 的名单签名条件，兼容旧版 u008 的名单+读档脏标志条件）
  替换成恒真，每次打开物品栏都执行 `rgUpdateSlots()` 重建全队 `characters[]`，不再复用跨次
  打开的 `rgCharTable` 缓存；标记 `gs_u008_fastload_always_rebuild`，需已有 u007 的
  `gs_u007_fastload_cache`；详见 [ui-mods.md](ui-mods.md) §2.6。

- **盲眼邪教神殿联系人区域限制修复（2026-12-27 `u009_20261227_beholderplot_temple_contact_area_guard`）**：
  cdtweaks #1160（Multiple Strongholds 无限制）的 `stronghold_temples.d` 把
  `BHARVAL.DLG` / `BHNALLA.DLG` 的 state 0（街头初遇）顶层触发器替换成只剩
  `NumTimesTalkedTo(0)` + `Global("BeholderPlot","GLOBAL",0)`，删掉了 `AreaCheck("AR0900")`
  （BHARVAL 还少了 `Global("CDSpawnArval","GLOBAL",0)`）。街头联系人由 `SHOUTINV.BCS`
  用 `StartDialogueNoSet` 强制搭话，`NumTimesTalkedTo` 不会自增；走到神殿（AR0902 / AR0904）
  后仍会命中街头状态链，响应动作再次执行 `EscapeAreaMove("AR0902",577,650,14)`（BHARVAL
  原地传送回 577,650 / MoveBetweenAreas），反复“说完就走、原位重现”，永远进不了神殿正常
  招呼状态，BeholderPlot 任务接不到。u009 用 `dlg/u009_beholderplot_temple.d` 的
  `REPLACE_TRIGGER_TEXT` 只匹配 cdtweaks 改后的触发文本，补回 `AreaCheck("AR0900")`
  与 `CDSpawnArval=0`（保留无职业限制）；原版触发（含 AreaCheck）不动。已安装检查
  `AR0900` 是否在两个 DLG 中存在（幂等跳过）；沙箱（cdtweaks 改后的真实 DLG 起点）
  安装两次（首次安装 + 重装回滚重跑）均 `SUCCESSFULLY INSTALLED`、无警告，DLG 顶层
  触发恢复正确；未进游戏实测。

- **伤害类型文字颜色修复（2026-12-27 `u009_20261227_damage_type_color_template_order`）**：
  中文 `dialog.tlk` 的三条原版伤害反馈模板（`1254` / `1255` / `3805`）把 `<DAMAGER>` 放在
  `<AMOUNT>` / `<TYPE>` 前面；cdtweaks #250（NPC 名字和提示信息赋予颜色）把可入队 NPC / 魔宠等的
  CRE 名字 strref 改写成 `^0xFFxxxxxx名字^-`（主环境如 `MINSC7.CRE` 的 Name/Tooltip = strref
  112086 = `^0xFF996774明斯克^-`）。引擎 `CGameEffectDamage::DisplayDamageAmount` 把伤害类型颜色
  存到 `CMessageDisplayText` 的 `m_textColor`，`CMessageDisplayText::Run` → `CScreenWorld::DisplayText`
  用 `^%#010x%s^-` 包整段文本；`<DAMAGER>` 代入的彩色名字里的 `^-` 会提前结束外层伤害颜色，
  后面的 `<TYPE>` 回到默认色；英文模板 `<TYPE>` 在 `<DAMAGER>` 前所以不受影响。u009 用
  `ACTION_GET_STRREF` 精确匹配原版中文文本后 `STRING_SET_EVALUATE` 改成
  「受到<AMOUNT>点<TYPE>伤害（…），来自<DAMAGER>」；非中文 / 已被其它 mod 改过 / 已是目标文本都跳过，
  卸载时 WeiDU 还原旧字符串。详见 [damage-type-colors.md](damage-type-colors.md)。

- **火焰盾类反伤防无限互弹（2026-12-27 `u009_20261227_damage_shield_resonance_guard`）**：
  BG2EE 2.6 起 opcode 232 移入外部 EFF，火焰盾类反击会互相触发；按 EE Fixpack / IA 的做法，
  在反击伤害法术末尾追加 `Protection from spell (206)`（Target=Preset target、Duration=1、
  Resource=自身）。对 `SPWI403D`、`SPWI418D`、`SPWII33`、`Q6XDS4A` 各追加一条；`Q6XDS4` /
  `Q6XDS4B` 共用 `Q6XDS4A`。强酸护盾 `SPPR418` 因 IA 的 232 改写落在 2.6 外部 EFF 重构后落空，
  补丁复制 `SPWI418D.SPL` 为 `GSU9ACD.SPL`（`Damage (12)` parameter2 从 FIRE 改 ACID，保留范围 /
  投射物 / 穿透镜影，删旧 206 后加一条 `Resource=GSU9ACD.SPL` 的 206），复制 `SPWI418D.EFF`
  为 `GSU9ACE.EFF` 并把 `SPPR418` 全部 14 个能力头的 `Use EFF file (177)` 改指它；已有防互弹资源
  或文件缺失时跳过。沙箱安装、卸载回滚、重装均通过，未进游戏实测。详见
  [damage-shield-resonance.md](damage-shield-resonance.md)。

- **gsCombatStats 0.91.1 移植（2026-12-28 `u009_20261227_gscombatstats_v0911`）**：
  用 `lua/gscs/` 下的新版 `M_GSCS.lua` / `M_GSCSZH.lua` / `M_GSCSEN.lua` /
  `gscsui.menu` 覆盖 `override`（未装 gsCombatStats、找不到 `M_GSCS.lua` 时跳过），
  把战斗统计面板更新到 0.91.1：承伤 / 治疗改为两行表头并支持点分组 `+/-` 切紧凑模式
  （开关写 `gsdmg_ui_tkc` / `gsdmg_ui_hlc` 随存档保存）、明细视图改左右两列 Top 12、
  换人箭头移到底部。覆盖后校验版本号与新控件 / 文案特征，不符时打印警告。

- **消息记录按人员筛选（2026-12-28 `u010_20261228_combatlog_filter_ui`）**：
  InfinityUI 的 `UI.MENU` 三个消息框列表（`WORLD_MESSAGES` / `RGWORLD_MESSAGES` /
  `RGWORLD_MESSAGES_UNLOCKED`）原本读取引擎维护的全局 `combatLog`；安装期把列表的
  `table` / `text lua` 改读阴影表 `gsLogView`，并在列表顶部留出两行 20 px 的按钮位
  （第一行人员筛选，第二行选中具体队员后显示的二级分类；三条 `area` 行同时缩小列表
  高度）。`lua/M_GSLOG.lua`（复制到 `override/M_GSLOG.lua`）在 `WORLD_ACTIONBAR` 的
  逐帧 `enabled "gsLogFilterTick() or rgBestiaryTick()"` 里运行：按 250 ms 节流读取
  0..#队员 头像 tooltip 第一行作为队员名（`gsLogView` 表变更检测只在 `combatLog`
  行数 / 首尾行变化时重建），过滤状态为「全部 / 某队员 / 其它」+ 二级状态
  「全部 / 施法 / 无效 / 伤害 / 效果移除」；命中判定先去 `^0x........` / `^-`
  颜色标签再做名字子串匹配（主动行前缀或正文来源含队员名、被动行前缀含队员名都算
  命中，「其它」= 不含任何队员名）。二级分类按去色后的文字模板判定（伤害 `点…伤害`
  / `takes … damage`；无效为整句 `武器无效` / `法术无效`；施法为 `施法/施放/施展/Casts`
  开头且排除失败；效果移除要求正文含 `→` 且含 `：失去 `，或正文以 `被 ` 开头且含
  ` 移除了 `），与人员筛选 AND 组合。第一行按钮槽位 1=`全部`、2..N+1=各队员（头像顺序，
  最多 6 人）、N+2=`其它`，最多 8 个；第二行槽位 9..13 为 5 个二级按钮（窄解锁框
  `innerW=156` 时每格约 28 px，放不下第 6 格；第 5 格为 `效果移除`，取代原
  `以我为目标`），仅选中具体队员时显示；切另一名队员保留二级选择，切 `全部`/`其它`
  或离队时重置为二级「全部」。
  `gslogui.menu` 为三种模式各定义 8+5 个 `text` 模板（`GSCLF_PC_n` / `GSCLF_MOD_n` /
  `GSCLF_UNL_n` 与 `GSCLF2_*`，各自 `enabled` 带 `RgMessageboxUnlocked` / `RgIsModernHud`
  条件 + `gsLogBtnVisible(n)` / `gsLogSubBtnVisible(n)`），经
  `EEex_Menu_InjectTemplateInstance` 注入三个消息菜单；按钮文本由 `gsLogBtnLabel(slot)` /
  `gsLogSubBtnLabel(i)` 动态给出（选中项加 `[]`，按格子像素宽度截断），点击
  `gsLogClickBtn(slot)` / `gsLogClickSubBtn(i)` 设过滤目标。每帧按列表 `Infinity_GetArea`
  把可见槽位等分平铺在列表上方（第一行 primary 行数 + 第二行）；解锁消息框宽度不足
  （`innerW < n*40+(n-1)*4`）时第一行折成两行，第二行顺延在其下，列表几何在 tick 中按
  `rgMessagesRectUnlocked` 重算（顶部基准 50 px，第一行两行时再加 22 px）。切换时重置
  滚动到底部；队员更换后若当前筛选对象已不在队中自动回到「全部」并清二级选择。未装
  InfinityUI 时跳过，未进游戏实测（`scripts/test_gslog.lua` 58 checks 覆盖两行按钮注入、
  `[]` 选中态、人员 + 四类二级 AND 过滤、效果移除两种播报格式与窄框折行布局；
  沙箱安装/重装/卸载通过）。

- **附魔武器临时武器到期直接消失（2026-12-28 `u010_20261228_enchanted_weapon_expire_remove`）**：
  SPWI417 附魔武器经 `SPWI417.2DA` / `SPWI485`–`SPWI488` 创造 4 件临时武器：
  `ENSW1H01.ITM`（长剑+3）、`ENSW1H02.ITM`（短剑+3）、`ENSW2H.ITM`（斧+3）、
  `ENMACE.ITM`（钉头锤+3）。4 个 ITM 头部 `0x10` 的 `Used up item` 字段都指向
  `MISC56`（「坏掉的武器」），引擎在物品到期时按该字段替换物品（字段为空则直接移除）。
  u010 新增 `u010_20261228_enchanted_weapon_expire_remove`：对 4 个 ITM 做
  `COPY_EXISTING ... BUT_ONLY_IF_IT_CHANGES`，读 `0x10` 的 ResRef，仅当原值为
  `MISC56` 时把 `0x10`/`0x14` 两个 long 清零（已是空则跳过，其它值打 `PATCH_WARN`
  不改）；不改 `MISC56.ITM` 本身，旧存档里已有的坏掉的武器不清理。沙箱安装/重装/卸载
  通过，`ni info` 核对 4 个 ITM 的 `Used up item` 为空；未进游戏实测。

- **驱散 / 破魔移除播报（2026-12-28 `u010_20261228_dispel_remove_report`）**：
  `lua/M_GSDSP.lua`（复制到 `override/M_GSDSP.lua`）在
  `EEex_Menu_AddAfterMainFileLoadedListener` 回调里给五个移除函数入口打 EEex 自装汇编钩子
  （`EEex_HookShimFunctionMaintainOriginal` + `EEex_GenLuaCall`，搬运前 5 字节、`#STACK_MOD(8)`
  处理函数入口返回地址造成的栈偏移）：
  - opcode 58（解除魔法 / 移除魔法）：`CGameEffectDispelEffects::ApplyEffect`
    2.6.6.0 `0x1401B1BD0` / 2.7.3.0 `0x1401B1DE0`，prologue `48 89 4C 24 08`；
  - opcode 221（破魔，Remove Secondary Type）：`CGameEffectDispelSecondaryType::ApplyEffect`
    2.6.6.0 `0x1401B2770` / 2.7.3.0 `0x1401B2980`，prologue `40 53 55 41 56`；
  - opcode 230（破魔，Remove One Secondary Type）：`CGameEffectDispelSecondaryTypeOne::ApplyEffect`
    2.6.6.0 `0x1401B2970` / 2.7.3.0 `0x1401B2B80`，prologue `40 53 55 41 56`；
  - opcode 220（移除学派，Remove School）：`CGameEffectDispelSchool::ApplyEffect`
    2.6.6.0 `0x1401B2390` / 2.7.3.0 `0x1401B25A0`，prologue `40 53 55 41 56`；
  - opcode 229（移除单一学派，Remove One School）：`CGameEffectDispelSchoolOne::ApplyEffect`
    2.6.6.0 `0x1401B2580` / 2.7.3.0 `0x1401B2790`，prologue `40 53 55 41 56`。
  版本判定复用 `M_GSLEG.lua` 的 Unmarshal 签名（两版本钩子函数 prologue 恰好相同），装前逐字节校验
  prologue，不符整套禁用。入口回调 `gsConfigIA_DispelReport_OnRemoveBegin(effect, sprite, kind)`
  先按「目标或施法者（`effect.m_sourceId` → `EEex_GameObject_Get` → `EEex_Sprite_GetPortraitIndex
  >= 0`）至少一方是队员」过滤；opcode 221/230 要求 `effect.m_secondaryType == 4`（MagicAttack），
  opcode 58 / 220 / 229 不按 msectype 过滤。随后快照目标 `m_timedEffectList` + `m_equipedEffectList`：按
  `m_sourceRes`（大写）统计非纯显示类 opcode 效果数，跳过空 sourceRes 与触发效果自身来源；
  纯显示 opcode 过滤表为 `7,8,9,41,50,51,52,61,66,114,139,140,141,142,174,215,240`。
  在 `EEex_Opcode_AddListsResolvedListener` 注册的回调 `gsConfigIA_DispelReport_OnListsResolved`
  中（无 pending 时直接 return）重新统计当前列表，差额即本次被移除的效果：按来源法术名
  （`EEex_Resource_Demand` → `genericName` / `identifiedName` → `Infinity_FetchString`，失败退化
  resref；法术取 `genericName` 优先，物品/药水取 `identifiedName` 优先——`POTN02` 的
  `genericName` 是泛称「药水」、`identifiedName` 才是「抗火药水」）归并；若该法术仍有非显示效果残留则标「（部分 x/y）」；无移除则不出消息。消息通过
  `EEex_NewUD("CMessageDisplayText")` + `m_overHead = 0` 写入消息栏（与 `M_GSQ6.lua` 同款，
  失败 fallback `Infinity_DisplayString`）：施法者是队员时 `施法者：法术 → 目标：失去 ...`，
  否则归在目标名下 `目标：被 法术 移除了 ...`。离线单测 `scripts/test_gsdsp.lua` 双运行时
  41 checks 通过（含 2.6.6.0 五个钩子安装路径 stub、220/229 播报与药水 ITM 已鉴定名解析）；沙箱安装/卸载/重装通过；未进游戏实测
  （钩子时序、`AddListsResolved` 回调与消息栏显示待实机验证）。

- **烤鱼宗师模板替换与营地保护（2026-12-31 `u013_20261231_gsqc_rebuild`）**：
  仅当已有 `GSQCHRN.CRE`（装过 u011）且存在 `S!sgamb2.CRE`（Improved Anvil 高等琥珀魔像）时执行：
  `COPY_EXISTING S!sgamb2.CRE ~override/GSQCHRN.CRE~` 继承其装备（`IMMUNE3.ITM` / `S!SGAMB.ITM` /
  `S!SRAMB.ITM`）、基础数据与 14 条 CRE EFF；再覆盖身份字段（名字/工具提示 `@25110301`、
  `Dialogue` 与 script name 改为 `GSQCHRN`、清空前 4 个脚本槽、Default script 设为 `DEFAULT`）、阵营改 `NEUTRAL`（0x270=128）、
  当前/最大 HP 写 5000（0x24/0x26）、每轮攻击次数写 3（0x53）、XP 与金币清 0（0x14/0x1C）。
  同时重铺 `lua/M_GSQC.lua`，其 `present` 扫描整个 SQCAMP 区域，对 `GSQCHRN` 以及 SadoEE 原版营地
  居民（`SQPRIEST` / `SQMERCH` / `SQCAIN` / `SQWITHER` / `SQNECRO`）调用 `protectNpc`：用本地变量
  `GSQCPRO` 做一次性标记（同时写 `SQIMMUNE` 兼容 SadoEE），施加 `op208`（HP Minimum Limit=1）、
  `op367`（IGNOREDRAINDEATH：属性被吸到 0 不致死，与 story mode 同款）、`op101` 免疫 SadoEE 同款
  29 个 opcode（含 12 伤害、13 死亡、216 等级吸取；op101 的目标 opcode 在 Parameter2，EEex 的
  `EEex_GameObject_ApplyEffect` 需用 `dwFlags` 传，SadoEE 原写法用 `effectAmount` 落在 Parameter1
  实际不生效，本处已改正），并 `ChangeEnemyAlly(Myself,NEUTRAL)` 保持中立。此外对每个营地 NPC
  尝试在护符槽空闲时装上 `MINHP1.ITM`（`CreateItem` + `XEquipItem(...,SLOT_AMULET,EQUIP)`，只在世界
  画面发动作；`SQCAIN` 等护符槽已被 `S!IMMUNE.ITM` 占用时不顶掉原装备）。
  因而未安装 SadoEE 死灵法师组件（无 `M_SQNECR.lua`）时原版营地 NPC 也有通用保护；其 CRE 数据不改。
  离线单测 `scripts/test_gsqc_lua.lua` 的营地保护断言通过（op101 的 Parameter2、op208、op367、
  MINHP1 安装、护符槽占用、备份重入幂等）；沙箱安装并核对 CRE 字段与 M_GSQC 内容；未进游戏实测。

- **游侠据点「食人魔攻城」误判失败修复与计时放宽（2026-12-31 `u013_20261231_ranger_stronghold_fix`）**：
  原版 `AR1100.BCS` 的失败块只检查 `GlobalTimerExpired("OgronAssault")` + `OgronAttack=1` +
  `NumDeadLT("rogron",6)`，不区分麦琳结束第一步后的 4 天初期待机与戴伦警告后的 3 天期限；
  到期时若人在 AR1100（乌玛丘陵），`BALDUR.BCS` 刚把 `OgronAttack` 置 1、尚未等戴伦重置
  计时，AR1100 就会把这次到期当成超时 → `OgronAttack=5` + `RangerProtector=6`，立刻清掉
  小屋与日志（非游侠靠 cdtweaks 多重据点接到小屋也走同一脚本，同样受影响）。
  做法（与 EE Fixpack 的 `CDDelonSpoke` 同思路，使用独立变量 `GSRngDelonSpoke`）：
  - `AR1100.BCS` 失败块在 `NumDeadLT("rogron",6)` 后追加
    `Global("GSRngDelonSpoke","GLOBAL",1)`（`DECOMPILE_AND_PATCH`，替换前后计数均校验为 1，
    不符 `PATCH_WARN`）；
  - `dlg/u013_ranger_stronghold.d`（`COMPILE EVALUATE_BUFFER`）：`DELON.DLG` 的 4 处
    `SetGlobalTimer("OgronAssault","GLOBAL",THREE_DAYS)` 全部改为 `SEVEN_DAYS`，并在其后补
    `SetGlobal("GSRngDelonSpoke","GLOBAL",1)`（都位于戴伦的食人魔警告对话内）；`MAIRYN.DLG`
    的 `SetGlobalTimer("OgronAssault","GLOBAL",FOUR_DAYS)` 改为 `SEVEN_DAYS`。
  对白 / 日志文本未改（仍写「三天」等）。文件缺失或已含 `GSRngDelonSpoke` / `SEVEN_DAYS` 时跳过并打印提示；
  与 EE Fixpack 共存时两者条件同时存在，互不冲突。沙箱重装组件 12 通过并核对 `AR1100.BCS` 失败块、
  `DELON.DLG`（4 处 `SEVEN_DAYS` + 4 处 `GSRngDelonSpoke`）、`MAIRYN.DLG`（1 处 `SEVEN_DAYS`）；
  `ni validate` 两个 DLG roundtrip 一致；未进游戏实测。

- **伤害飘字（2026-12-31 `u013_20261231_damage_float`）**：
  仅当 `override/M_GSCS.lua` 存在（已装 gsCombatStats）时安装；若 `M_GSCS.lua` 已含
  `gsCombatStats_AddDamageDisplayListener` 且 `override/M_GSFLT.lua` / `GSFLT.menu` 已在则跳过。
  否则拷贝 `lua/gscs/M_GSCS.lua`（gsCombatStats 0.91.1 加本地接口：入口读 `m_effectAmount5` 的
  暴击标记 `0x474D4743` / Radar `0x52435254`，出口在「队员或召唤物造成 / 承受」分支把事件交给
  注册的监听器）、新 `lua/gscs/M_GSFLT.lua` 与 `menu/gsflt.menu`（24 个文字池标签 + 1 个每帧
  tick 标签）。
  `M_GSFLT.lua` 逻辑：只接收 `fromParty && !toParty` 且 `amount ~= 0` 的事件（0 跳过，负数按签名
  显示）；按 `typeBits` 取引擎信息记录同款伤害颜色（IESDP opcode 12 注记：物理 `0xffbed7d7` /
  毒 `0xff76e4c7` / 火 `0xff002a9c` / 冰 `0xffffbf00` / 电 `0xfffff97d` / 酸 `0xff19bba8` /
  魔法 `0xff00d7ff`，优先级 火>冰>电>酸>魔法>毒>物理）；字号 =
  `clamp(FloatBasePoint + FloatPointPerDoubling * log2(|伤害|), FloatMinPoint, FloatMaxPoint)`
  （默认 12 / +1pt / 上限 19，约 120 点伤害封顶），飘距 = `min(FloatMaxRise, FloatBaseRise + FloatRisePerSqrt *
  sqrt(|伤害|))`（默认 36 / 4 / 130）；生命周期 `FloatLifetimeMs`（900ms），easeOutQuad 上飘，
  最后 35% 把打包颜色高字节 alpha 递降到 0（`text color lua` 打包格式 alpha<<24|blue<<16|
  green<<8|red）；同目标连续中招用左右交替 `±FloatLaneOffset`（14px）错开。位置：每帧对活跃
  目标用 `sprite.m_pos` + `sprite.m_animation.m_animation.m_nHeightOffset` + `FloatHeadExtra`
  (55) 取头顶世界坐标，经 `EEex_Menu_TranslateXYFromGame` 转屏幕坐标后 `Infinity_SetArea` 移到
  `GSFLT_L<i>`；`EEex_Menu_AddBeforeUIItemRenderListener` 每帧写 `item.text.point` 实现动态字号；
  `EEex_Sprite_AddAlterBaseWeaponDamageListener` 在 `hit.isCritical` 且 `m_effectId == 12` 时
  给空的 `m_effectAmount5` 写 `0x474D4743`（不覆盖已有值/Radar 标记），出口事件带 `crit=true`
  时文本追加 `!`。菜单按 SadoEE `SQFPS` 模式常驻：`EEex_Menu_LoadFile("GSFLT")`、
  `Infinity_PushMenu("GSFLT_TICK")`，标签 `ignoreEvents` / `ignoreesc`，非 worldScreen 时隐藏，
  `GameState_Destroyed` 只清内存。可调参数见 `[gsCombatStats]` 节（`docs/damage-float.md`）。
  离线单测桩测（Lua 5.2 与 LuaJIT 2.1 均 97 checks 通过）覆盖
  配置默认/公式/取色/暴击标记/过滤/池与飘动/淡出/无世界隐藏/销毁清理/菜单结构；
  gsCombatStats 原 `stage1_smoke.lua` 对存在本地接口的 `M_GSCS.lua` 仍全过；沙箱 WeiDU 只跑
  `damage_float` 子函数安装成功并核对文件与 marker；未进游戏实测（淡出 alpha 是否生效、头顶
  锚点高度、每帧 `Infinity_SetArea` 性能、动态字号/颜色渲染、鼠标穿透、原生头顶伤害数字是否
  叠加待实机确认）。

- **属性查看器（2026-12-31 `u013_20261231_gsinsp`）**：
  原 `proto/gsinsp` 原型整体并入正式版；仅当 `override` 有 `EEex_Sprite.lua` 或 `M___EEex.lua`
  （已装 EEex）时 COPY 4 个文件：`lua/M_GSINSP.lua`（主模块）、`lua/M_GSINZH.lua` /
  `lua/M_GSINEN.lua`（构建期生成的语言表，文件名 ≤8 字符供引擎自动加载，不写 dialog.tlk）、
  `menu/GSINSP.menu`（8 槽窗口菜单）。
  交互：鼠标指向活着的生物按 V（`Baldur.lua` `[gsInspector]` `InspectKey` 可改键）弹出属性 /
  免疫窗口，最多 8 个，可拖动、右上角关闭，目标死亡 / 离场 / 读档 / 回主菜单自动关闭，0.5s 节流刷新。
  源文案与生成器在 `scripts/gsinsp/`（`build_gsinsp.py`、`test_gsinsp.lua`、`lang/ui_keys.tsv`、
  `lang/opcodes.tsv`、`lang/{schinese,english}/ui.tra`），生成产物已提交；
  `build_gsinsp.py --check` 通过，Lua 5.2 / LuaJIT 双运行时单测 141 passed；详见 `docs/gsinspector.md`。

- **InfinityUI 物品栏打开三层提速（2026-12-31 `u013_20261231_inv_fastopen`）**：
  复制 `lua/M_GSINV.lua` → `override/M_GSINV.lua`（需 `UI.MENU` 含 `rgUpdateSlots` 且已装 EEex），
  并在 `INVENTORY.onOpen` 插入两行守卫计时调用（标记 `gs_u013_inv_onopen_bench` 计数 2，
  不改 `rgUpdateSlots` 原文与 u008 `if true` 语义）。运行时（`AfterMainFileLoaded` 回调内）：
  1) NOP `CGameSprite::UpdateLuaStats` 内唯一一处 `call lua_gc(LUA_GCCOLLECT)`（签名校验+唯一性，
     运行期可恢复原字节，增量 GC 保留）；
  2) JIT 原生桥直接按 `CGameSprite*` 调 `UpdateLuaStats` 覆盖全局 `rgUpdateSlots`：按头像顺序
     `0..numChars-1` 各刷、当前选中角色必刷、直接同步 `CScreenInventory+0x48`/`+0x684` 和 Lua 全局表，
     不再点 6 次头像（原版一次 `onOpen` 28 次 `UpdateLuaStats`+28 次全量 GC+7 次 `updateAttrTable` 编译）；
  3) 非当前队友按实时内存内容指纹（HP `+0x57C`、`m_portraitIcons` 图标 icon/frame/bam、39 槽 `CItem*`
     及物品 `pRes`/resref/`useCount`/`wear`/`flags`）元组逐项比较做 TTL 缓存，读档销毁/初始化清缓存。
  INI `[Game Options]` `GsInvFastOpen` / `GsInvNoFullGC` / `GsInvContentCache`（默认 1）分层开关；
  控制台 `GSINV.setMode('off'/'fast')` 实时 A/B，`GSINV.report()` 看分阶段中位数与倍率；任何校验或
  运行失败回退原版 `rgUpdateSlots`。详见 [ui-mods.md](ui-mods.md) §2.8。

- **石肤消失兜底（2026-12-30 `u011_20261230_stoneskin_fallback`）**：
  `lua/M_GSSKN.lua`（复制到 `override/M_GSSKN.lua`，仅当 `m_gttwks.lua` 含 `GTSTNSKN`
  且 `m_gtsprt.lua` 含 `GT_Sprite_DisplayMessage` 时安装，即 cdtweaks #3430 存在）。
  在延迟初始化时包一层 `GTSTNSKN` 与 `GT_Sprite_DisplayMessage`：从 cdtweaks 实际发出的
  `%s : %d %s` 消息里记录最近播报层数与前后缀模板；再用
  `EEex_Opcode_AddListsResolvedListener` 跟踪每个精灵 `m_derivedStats.m_nStoneSkins`，
  由 >0 变 0 时若上次实际播报既存在又不是 0，就用同一模板把数字换成 0 经原
  `GT_Sprite_DisplayMessage` 补发（已报过 0 / 从未播报不补）；`EEex_GameState_AddDestroyedListener`
  清空跟踪表。离线单测 `scripts/test_gsskn.lua` 双运行时 21 checks 通过（正常归零补 0、
  已报 0 不补、漏报后补 0、从未播报不补、异常吞掉后仍补、英文模板、重放、清理）；
  沙箱安装通过；未进游戏实测。

- **队伍闲聊频率（2026-12-30 `u011_20261230_banter_timing`）**：
  `COPY_EXISTING BANTTIMG.2DA ~override~`，按行名把 `FREQUENCY` 从 600 改为 300、
  `PROBABILITY` 从 10 改为 50，保留 `REPLAYDELAY` / `SPECIALPROBABILITY`；
  行缺失时告警且不完整修改。

- **毁灭魔剑熟练度修复（2026-12-30 `u011_20261230_black_blade_proficiency`）**：
  `BLAKBLAD.ITM` 原来在全局装备效果里用 `op233`（长剑 5 星、Set if higher）给熟练度；
  角色自带的长剑点数以 CRE 永久 `op233` 存在，结算时会把物品那条覆盖回去，所以已有点数
  的人装备后仍保持自己的点数。修法参照 EE Fixpack：
  - 删除 `BLAKBLAD.ITM` 全局效果里的 `op233`，改为全局 `op272`（Use EFF file on condition，
    target self、parameter1=1、parameter2=0 每秒触发、timing=2）→ 新 `GSBBOEFF.EFF`
    （`op146` Cast spell，instant/ignore level）→ 新 `GSBBOSPL.SPL`（普通法术效果列表）：
    `op321` 移除自身旧效果防叠加 + `op233` 长剑 5 星（`parameter1=5`、
    `PROFICIENCYLONGSWORD=90`、duration 2；Slow 会翻倍 op272 周期所以留 2 秒）+ `op142`
    显示状态图标（duration 2）。
  - 在 `STATDESC.2DA` 追加一行（`GSBBOICO`，提示文字 `@25110266`「武器熟练度修改」），
    图标 BAM 复制自现成 `SPWI417D.BAM` 并改名 `GSBBOICO.BAM`（失败则用 `SPPR750D.BAM`）。
  - `M_GSBB.lua`（自动加载）定义 `gsBBoDClassUIAllowed()`：检查 `statusEffects` 里
    `GSBBOICO` / `SPPR750D` 图标或 `current=143`（迷宫图标）
    时返回 false，其余返回 true；死亡（HP<=0）也返回 false。
  - 安装期给 `UI.MENU` 的两类调用套上 guard：
    `characterScreen:IsLevelUpButtonClickable()` 与 `characterScreen:IsDualClassButtonClickable()`
    → `(gsBBoDClassUIAllowed() and ...)`。原版 UI（chitin.key）各有 1 处；InfinityUI
    （`my__RDR.lua` + override `UI.MENU`）是升级 2 处（glow + clickable）+ 转职 1 处；
    安装时按计数 1/2 + 1 校验，不符只告警不改。已有锁定（`gsBBoDClassUIAllowed` 或
    EE Fixpack 的 `AreWeaponProficienciesModified`）时跳过。
  - 若已安装 EE Fixpack 的物品侧修复（`cdbblade.spl` / `blakblad.eff` 存在、且
    `m_cdprof.lua` 含 `AreWeaponProficienciesModified`），跳过物品侧，只在 UI.MENU
    缺少锁定时用 `AreWeaponProficienciesModified` 补（InfinityUI 会整份覆盖 UI.MENU）。
  - 未改 EE Fixpack 的其它 BBoD 调整（法术保护/魔抗、IWDEE 专用分支等）。离线单测
    `scripts/test_gsbb.lua` 双运行时 12 checks 通过；沙箱安装验证原版 UI、InfinityUI、
    模拟 EE Fixpack 共存三条路径及卸载恢复；未进游戏实测（op272 刷新时序、op142 图标、
    InfinityUI / 原版 UI 按钮禁用待实机确认）。

- **营地「烤鱼宗师」NPC（编年史官）+ 铁砧新增任务编年史（2026-12-30 `u011_20261230_camp_chronicle`）**：
  依赖 SadoEE 营地（`SQCAMP.ARE` + `M_SQCAMP.lua`）与 EEex，缺任一则跳过。安装内容：
  `COPY_EXISTING SQCAIN.CRE`（缺失时退回 `AMTCLE01.CRE`）→ `override/GSQCHRN.CRE`：名字/工具提示
  `@25110301`、Dialogue 与 script name 改 `GSQCHRN`、清空五个脚本槽、`REMOVE_CRE_ITEMS`；
  `COMPILE dlg/gsqc.d` → `GSQCHRN.DLG`（`EEex_LuaTrigger("return(GSQC_Installed())")` +
  `EEex_LuaAction("GSQC_Open()")`）；复制 `lua/M_GSQC.lua` 与 `lua/GSQC.menu`。
  `M_GSQC.lua` 顶层只定义数据与函数：`GSQC_QUESTS` 共 14 个任务（11 个 GLOBAL 进度任务：
  标题、职业/宗派资格触发器、进度求值函数、阶段文案，老人党另有 `Iaoldonefailed` 失败状态；
  3 个引擎日志型任务：埋藏的野心、阿卡尼斯家族诅咒、西贝尔的家族困境）。两类来源都经
  各自适配器（`buildGlobalRecord` / `buildJournalRecord`）产出同一记录形状
  `{ status, unlocked = { 阶段或日志条目逐段 }, nextText?, failedText?, note }`：
  可见性统一为「已开始 / 失败 / 玩家满足职业宗派条件」（日志型任务未开始也按同一规则显示），
  状态统一为 `none/active/done/failed`，详情统一按段落拼接（日志条目后的关键提示另起一段、
  不再加【关键点】标签），只有 GLOBAL 任务有「下一目标」一行；顶部统计分开显示完成 / 进行中 /
  失败 / 未开始；营地钩子
  `SQCamp_Hooks.gsqc`（仿 SadoEE `SQCamp_Hooks.cain`：只读 `EEex_Area_GetVisible()` 确认 SQCAMP、
  查重后在 `SQCamp.spawnArea/spawnSince >= 3000ms` 且 `SQCamp_LeaderHere()` 时用
  `SQCamp_Create` 生成；缺 SadoEE 包装函数时自行包装 `SQCamp_Tick`）。数据来源与逐阶段条件见
  [ia-quest-chronicle.md](ia-quest-chronicle.md)。离线单测 `scripts/test_gsqc_lua.lua`
  双运行时 0 failure；沙箱安装并核对 CRE 字段/DLG 内容（未进游戏实测 UI 与 NPC 生成）。

- **YF 语音复制（2026-12-30 `u011_20261230_yf_wav`）**：
  `ACTION_BASH_FOR` 匹配 `%mod_root%/wav` 下 `^YF_.*\.wav$`，把现有 34 个
  `YF_Cla01`–`YF_Cla34.wav` 逐个 `COPY` 到 `override`（`COPY` 不支持通配符，用
  `ACTION_BASH_FOR` 只挑 `YF_*.wav`；目录以后新增同前缀 wav 会自动带上）。

- **OH 头像复制（2026-12-30 `u011_20261230_oh_bmp`）**：
  `ACTION_BASH_FOR` 匹配 `%mod_root%/bmp` 下 `^[Oo][Hh].*\.bmp$`（不区分大小写前缀），
  把现有 `OHHEXL.bmp` / `OHHEXM.bmp` 逐个 `COPY` 到 `override`。

- **烤鱼宗师页面关闭 / 读档残留修复（2026-12-30 `u012_20261230_gsqc_page_fix`）**：
  仅当 override 已有 `GSQC.menu`（装过 u011 编年史）时重铺 `lua/M_GSQC.lua` 与 `lua/GSQC.menu`。
  `GSQC.menu` 的关闭按钮原来叠了一层同区域 label（label 默认吞点击）且用了非语法词 `on esc`，
  现改为单个 `button` 自带 `text lua` + `on escape` + `action "GSQC_Close()"`；
  `M_GSQC.lua` 的 `GSQC_Open/GSQC_Close` 优先走 SadoEE 的 `PSXPG_Open/PSXPG_Close`
  （暂停 + 压暗 + 对话结束后抬回世界菜单之上 + 离开世界自动关，与 SadoEE `PSXQ` 同路径），
  无 PSXPG 时退回普通 Push/Pop；新增 `AddDestroyedListener`（只清纯 Lua 缓存）与
  `AddInitializedListener`（弹掉残留 `GSQC_PAGE`）。

- **姚恩 1 级武器熟练度（2026-12-30 `u012_20261230_jan_prof`）**：
  对 `JAN8` / `JAN10` / `JAN11` / `JAN12` / `JAN15` 先 `LPF gs_cre_clear_proficiencies`
  （清 0x6e..0x75 旧字段与全部 opcode 233），再用 `gs_npc_add_prof` 写入
  十字弓 1 星（stat 103）、武士刀 2 星（stat 94）、连枷 2 星（stat 100）。
  旧 base（十字弓 2 / 棍棒 2）与现 base（连枷 2 / 武士刀 2）装过的机器都会收敛到同一结果。

- **任务硬限时放宽（2026-12-27 `u008_20261227_timer_*`）**：只放宽超时会失败 / 离队的硬限时，
  任务起始 / 阶段触发、据点后续等待、催促对话与恋爱计时均不改。四个子函数分别处理：
  `timer_npc_personal`（`MAZZYJ.DLG` `PalaDead` 2 倍、`GERHAR.DLG` `JaellaDead` 10→20 天）、
  `timer_buried_ambitions`（`IADRUME2.DLG` 7→21 天、`CECHALLE.DLG` 3→14 天、`AR1700.BCS` 2→14 天）、
  `timer_sibel_leather`（`S!SIBELB.DLG` `IaSLeatherTimer` 4→14 天、宽限 2→7 天，6 秒用法不动）、
  `timer_nalia_keep`（`KPRUNN01.DLG` `KeepImportant2/3` 7→14 天，`KeepImportant` 保持 7 天）。
  全部走 `COPY_EXISTING ... DECOMPILE_AND_PATCH`，兼容 `gtimes.ids` 符号与等价数字，并逐项计数自检；
  详见 [quest-timers.md](quest-timers.md)。

- **InfinityUI 物品栏每帧渲染优化（2026-12-25 `u007_20261225_infinityui_inv_frame_perf`）**：
  在顶层 Lua 块末尾覆盖热点函数：ITM 元数据按 resref 缓存（weight/type/appearance/twoHanded）、
  `rgInvGetAnimationSymbol` 缓存、`rgInvGetSelectedCharacterData` 在非 `RgInvPaperdolls == 1` 时
  只算重量等轻量字段并跳过纸娃娃偏移 `Infinity_SetArea`；`rgIsCharacterOrderable` 用禁控状态
  strRef 集合代替逐条 `Infinity_FetchString`，灰显 `enabled` 先判 `rgInventoryMode`；
  `rgGetMaxEncumberance` 直读第 4 项 ability。标记 `gs_u007_inv_frame_perf`；详见
  [ui-mods.md](ui-mods.md) §2.5。

- **IA 据点周期奖励上限翻倍（2026-12-25 `u007_20261225_ia_stronghold_caps_double`）**：
  对 `override/BALDUR.BCS` 用 `DECOMPILE_AND_PATCH` 改：`Iabardmoney` 15→30（两分支各 1 处）、
  `Iakptax` 20→40、`Iathiefmoney` 20→40（两处）且 5 个盗贼死亡块 16–20→36–40、
  `IaMageScrollsTotal` 7→14；`override/S!dryad.BCS` 的
  `GlobalGT("IaDryadItems","AR1100",8)` → 17（原 `>8` 实际可领 9 批，改后 `>17` 可领 18 批）。
  替换后 `COUNT_REGEXP_INSTANCES` 校验新值计数（2/1/2/5×1/1 与 1），不符时 `PATCH_WARN`；
  重复执行时旧值 0 处不再替换、新值计数仍通过。仅当 `BALDUR.BCS` 含 IA 的四个计数变量、
  `S!dryad.BCS` 含 `IaDryadItems` 时执行，否则跳过。

- **原版 NPC 也恢复高级人工智能（2026-12-25 `u007_20261225_partyai_npc_ai_restore`）**：
  接着 u006 只恢复 `partyai.2da` 默认单元格 `BDDEFAI` 的折中方案，u007 把 IA 改成
  `DEFAULT` 的 24 个原版 NPC 行逐行恢复成干净基线里各自的 `BD*` 脚本（`AERIE → BDAERIEC`、
  `ANOMEN → BDANOMEC` … `YOSHIMO → BDYOSHIC`）。自检 `^…DEFAULT` 残留 0、`BD*` 脚本行数 24，
  不符 `PATCH_WARN`；无 `DEFAULT` 行时跳过。效果等于完全撤销 IA 对 `partyai.2da` 的改动；
  旧档里已入队且脚本槽为空的队友需在脚本页手动选一次或重置 AI。详见
  [partyai-default-ai.md](partyai-default-ai.md)、[ui-mods.md](ui-mods.md) §2.2。

- **图鉴原版行改用 IA 同名同经验怪数值（2026-12-25 `u007_20261225_bestiary_ia_override`）**：
  base 的 `ia_override` 口径是「原版图鉴行 `cre` 指向的 CRE 也在 override 里」，遇到原版行的
  `cre` 与 IA 实际改过的怪不是同一个 resref（如原版行 `SENSMSP` vs IA 的 `S!spidr2` / `SPIDSM02`）
  就抓不到，图鉴仍显示原版数值。u007 在 `override/M_RGBST1.lua` 的 `GSIA-END` 后追加 5 条 Lua
  原地更新，数值在安装期从 CRE 读取，按 `name` strref 匹配原版行、找不到再按原版行 `cre` 回退；
  CRE 的 XP 为 0 时保留原版 XP，阵营字节为 NONE/未知时退回 1106（避免 `Infinity_FetchString(0)`
  显示 `<NO TEXT>`）。对应：变种蜘蛛 ← `S!spidr2`（原行 `SENSMSP`）、风巨灵 ← `WISH02`（`GENDJI01`）、
  邪兽鬼 ← `RAKRUH01`（`FIRRAK02`）、地精 ← `S!ICGO1`（`FSHORDE1`）、妖鬼 ← `S!GHAST`（`BHGHOUL2`）。
  标记 `gs_u007_bestiary_ia_override`；未装 InfinityUI 或没有 GSIA 块时跳过。
  通用工具 `gs_bestiary_override_row`（读 CRE → 往 `M_RGBST1.lua` 追加一行原位更新）放在
  `lib/c_bestiary.tph`，后续单元要修正其它原版图鉴行可直接 LAF 复用。

- **召唤物 / 盟友回返 AI 缓冲与遇敌中断（2026-12-25 `u007_20261225_summon_ai_return_buffer`）**：
  对 26 个 IA 玩家方召唤 / 盟友 `.bcs`（`S!skelsu` / `S!skelr2` / `S!spidsu` / `S!swansu` /
  `S!deva` / `S!devae` / `S!devag` / `DEVAGOOD` / `S!planet` / `PLANGOOD` / `S!djinn` /
  `S!cerebu` / `S!berser` / `S!berseh` / `S!clhun` / `S!clsha` / `S!allyc4` /
  `S!alsuc1`~`4` / `S!alsup1` / `3` / `4` / `S!alsus1` / `3`）走 `DECOMPILE_AND_PATCH`：
  启动块 `SetGlobal("Iamoving","LOCALS",1)` 后加 `SetGlobalTimer("GSsumret","LOCALS",12)`，
  返回块（`Global("Iamoving","LOCALS",1)` 紧跟 `!See`/`!Detect(NearestEnemyOf(Myself))`）
  加 `!GlobalTimerNotExpired("GSsumret","LOCALS")`，敌人检测唤醒块
  `SetGlobal("Iamoving","LOCALS",0)` 后加 `ClearActions(Myself)`；去掉 `S!clhun` / `S!clsha`
  敌人唤醒块上的 `ActionListEmpty()`（玩家靠近 6/8 格的唤醒块保持原样、不加 ClearActions）。
  多行匹配用 `%LNL%`（DECOMPILE_AND_PATCH 临时 BAF 是 LF）。每脚本 `COUNT_REGEXP_INSTANCES`
  自检数量，不符 `PATCH_WARN`；已含 `GSsumret` 或找不到脚本时跳过。详见
  [summon-ai-return.md](summon-ai-return.md)。

- **qin06 扣属性技能剩余属性提示（2026-12-25 `u007_20261225_q6_stat_cost_message`）**：
  给 qin06xd / qin06qs 每个技能「最后一个扣属性子法术」末尾追加 EEex opcode 402
  （`resource=Q6COST`，`parameter1`=属性码 1 智 / 2 魅 / 3 敏 / 4 体，`parameter2`=该技能总消耗），
  共 12 个：`q6xdt1c` / `q6xdt2c` / `q6xdt3c`（智力，t1c 兼顾愤怒与虫群）、
  `q6xdr1c` / `q6xdr2c` / `q6xdr3c` / `q6qsj0` / `q6qsb10`（魅力）、
  `q6xdl0` / `q6xdc3a` / `q6xdc4a`（敏捷）、`q6xdx0`（体质）；`q6xdt4b/c` 不存在，虫群实际走
  `q6xdt2b` + `q6xdt1c`。target 跟随同文件扣属性效果（`q6qsb10` 为 2=Preset target，其余 1=Self）。
  回调在 `lua/M_GSQ6.lua` 的 `Q6COST(op402, sprite)`：用 `EEex_Sprite_GetActiveStats` 读当前
  `m_nINT/m_nCHR/m_nDEX/m_nCON`，通过 `CMessageDisplayText`（失败退回 `Infinity_DisplayString`）
  播报「当前剩余<属性> N」；顶层纯 Lua。当前按「末尾 402 能读到扣完之后的值」实现，
  若实测为扣之前，可改用 `parameter2` 的总消耗做预扣或改挂父技能/延迟监听。
  未装 qin06xd（找不到 `q6xdt1c.spl`）时跳过；已含 `Q6COST` 的 SPL 跳过。

b1、b1.5 与据点法袍都在 base 里（`b_areas.tpa` 的 `b_iatweaks_quests`、`b_iatweaks_jd_druid`、
`b_mage_stronghold`），重装「基础修改」即生效。当前还在本版本发布前：新内容都写进 base 的各子文件；
`components/upgrade/uNNN_YYYYMMDD.tpa` 留给发布后收集玩家反馈的增量升级（同批次多项内容放同一文件；当前有占位 `u001_placeholder` 与 `u002_20261221`）。

顺带记一条 IA 自身的坑（细节见上一节「任务线解禁」与 [iatweaks-port.md](iatweaks-port.md) §6）：
IA 用 `ADD_KIT` 动态取 kit 号，本机 IA 脚本里一部分浪人门指向 16431（现在的 `c4JediA`）、
另一部分指向 16426（`VAGRANT`）。b1 拆掉这些门后不受影响，但单独修 IA 浪人线时得按编号核对，
别只看符号名。

## 已知边界

- 卡顿 / 帧率相关排查记录（EEex AI Speed、InfinityUI 每帧热点、SadoEE、AR0602.BCS 与全局变量哈希表）
  见 [stutter-troubleshooting.md](stutter-troubleshooting.md)。
- 基础单元 a/b/c/d/e 已随 v0.8.0 发布、冻结不再改；升级单元有 `u001_placeholder`（流程占位）与
  `u002_20261221`（2026-12-21 批次，含 base 的 AR0602 读档卡死修复，见 `ar0602-load-freeze.md`）。
  发布后的修复/反馈按日期批次新建 `upgrade/uNNN_YYYYMMDD.tpa`，同批次多项内容都追加在同一文件里
  （文件内主函数 `uNNN_YYYYMMDD` 依次调用 `uNNN_YYYYMMDD_<短名>` 子函数）；重装组件会先卸载回滚，
  并由 WeiDU 删掉该组件装的 marker，它跑过的单元随之重跑，所以升级单元不需要幂等。
- gsConfigIA 要排在 mod 列表最后：更新时 WeiDU 需要能卸载它。之后又装了别的 mod 时，
  更新前要先卸掉那些。
- IA 判定用 `MOD_IS_INSTALLED ~ImprovedAnvil\Setup-ImprovedAnvil.tp2~ 0`，依赖 tp2 的相对路径；
  如果 IA 换了目录名/安装器名，需要同步改 `gsConfigIA.tp2`。
- gsCombatStats 判定用 `FILE_EXISTS_IN_GAME ~M_GSCS.lua~`（override 里的核心 Lua）。
- 图鉴里的 `qin06mc` 20 条依赖《淬炼：火神宫》（可选前置）：没装时生成物里的
  `FILE_EXISTS_IN_GAME` 守卫会静默跳过；装了它，gsConfigIA 仍要在它之后安装。
- WeiDU 退出码不可信：验证看 `SETUP-GSCONFIGIA.DEBUG` 里的 `[gsConfigIA]` 行与
  `_gsmods_external/gsConfigIA_markers/` 产物，必要时再用 `ni` 校验资源。
- 标记是「做过」的记录，不记录「当前是否仍然有效」；其它 mod 后来覆盖了同一资源时，
  需要用新的升级单元重新打补丁，而不是删标记。