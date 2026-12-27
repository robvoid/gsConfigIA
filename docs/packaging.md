# 烤鱼版打包与升级补丁

本文是「强化铁砧 · 烤鱼版」本体安装包与升级补丁的唯一打包说明，随 gsConfigIA 仓库一起同步，
多机协作时以本文为准（安装器工程目录里的 `README.md` 与 `DevDocs\bg2ee-modpack-installer-plan.md`
只保留指针）。最后核对：2026-12-21。

## 0. 路径与前置

本机默认路径（换机器时用脚本参数覆盖，见各节）：

| 用途 | 本机路径 |
|---|---|
| 整合包安装器工程 | `workspace\bg2ee_modpack_installer\`（`build_pack.py`、`build_patch.py`、`run_install_test.py`、`dist\`） |
| Steam 干净基线（**别往里装东西**） | `C:\Program Files (x86)\Steam\steamapps\common\Baldur's Gate II Enhanced Edition` |
| 主游戏目录（已装全部 mod） | `C:\robovoid\bgt\IA_GrilledFish\Baldur's Gate II Enhanced Edition` |
| gsConfigIA mod 本体（仓库子目录） | `workspace\gsConfigIA\gsConfigIA\` |
| 预设文档目录 | `C:\Users\robov\Documents\BG2EE_IA70_GrilledFish`（`Baldur.lua` + 60 张 `portraits`） |
| Inno Setup 7 | `C:\Users\robov\AppData\Local\Programs\Inno Setup 7`（`ISCC.exe`） |
| Python | `C:\ProgramData\anaconda3\python.exe`（Anaconda base，需 `-X utf8`） |

前置：Steam 干净基线保持未改动；主目录已装好整套 mod；Inno Setup 7 已安装；文档目录里有最终预设。

## 1. 本体安装包（主整合包）

成品：`dist\Setup-BG2EE_IA70_GrilledFish.exe`（Inno Setup 7，lzma2/max + solid，单 exe，自带卸载器）。

> 当前 `dist` 里这份是 2026-12-20 版（724.6 MB），**不含** 2026-12-21 的安装器守卫/u002 与
> `font` 之外的变化；用户 2026-12-21 决定先不重打。如需重打直接跑 `build_pack.py`（会把当前已装
> u002 状态与守卫一起打进）。

### 1.1 打包规则

以 Steam 干净副本为基线 diff 主目录：

- 新增顶层目录整目录打包：`override`、`infinity_ui`、`ImprovedAnvil`、`qin06*`、`EEex`、`SadoEE`、
  `gsConfigIA`、`SibelNPC`、`cdtweaks`、`c4*`、`gsCombatStats`、`LivingClara`、`buffbot` 等。
- 被修改的原版文件必须带：只有 2 个——`engine.lua`（`engine_name` 改为
  `"BG2EE_IA70_GrilledFish"`）与 `lang\zh_CN\dialog.tlk`（所有 mod 追加的 strref）。
- 基础目录里的新增非原版文件：`music\YF_Gymn.mus`、`music\YF_Gymn\YF_GymnO.acm`。
- **保留**整套 WeiDU 现场：`WeiDU.log`、`WeiDU_bak.log`、`weidu.conf`，
  以及 `_gsmods_external/`、`_qin06_external/`、`weidu_external/` 三个目录都整目录打包
  （含 `gsConfigIA_markers/base.mrk` 与备份，供以后升级补丁走 WeiDU）。
- **排除**：`IAbackup/`、`IATweaksBackup/`、`SETUP-*.DEBUG`、`Setup-*.exe` / `setup-*.exe`
  （**只保留 `Setup-gsConfigIA.exe`**）、`gsCombatStats.log`、原 `InfinityLoader.ini`（用清理版替换）。
- `InfinityLoader.ini` 不直接用原文：去掉 `[Auto-Generated]`、`CachedExeTime=`、`CachedAddress=`
  后放 `build\stage\InfinityLoader.ini`。
- `Baldur.lua` 从预设源过滤后整份覆盖（写入 `{userdocs}\BG2EE_IA70_GrilledFish`）：删 `Window` 全段、
  `Graphics` 的 `version/vendor/renderer`、`Game Options` 的 `Last Save SOA/TOB`、`RgMessUnlockedCoor`、
  `Message Box Top`、`Lua Edit` 全段；安装前备份目标机已有文件。
- `portraits\` 直接合并写入 60 个文件；可选桌面快捷方式指向 `InfinityLoader.exe`
  （**不能从 Steam 直接点开始游戏**，那会绕过 EEex 启动原版 `Baldur.exe`）；
  可选完成页勾选运行 `oalinst.exe /S`（`oalinst.exe` 是原版自带文件，不打进包）。

### 1.2 实测数字

- 2026-12-20 重装后：`base=2324 game=38263 added=35939 modified=2 removed=0`，
  按排除清单打包 **34606 文件 / 1316.0 MB**（游戏 34545 + 文档 61），另排除新增 1397 文件 / 43.4 MB。
- 2026-12-21 装完 u002 后：`game=38287 added=35963`，`--skip-compile` 干跑
  **34630 文件 / 1316.9 MB**（+24 文件 / 0.9 MB，均在预期内：u002 的 tpa 与 purge baf、marker、override 修改）。
- 大头：`override` 16261、`infinity_ui` 2573（316.5 MB）、`ImprovedAnvil` 4357、`qin06mc` 459、
  `SibelNPC` 844、`cdtweaks` 2638、`EEex` 134、`SadoEE` 943、`weidu_external` 2574。

### 1.3 构建与选项

```bat
cd /d C:\robovoid\bgt\IA_GrilledFish\workspace\bg2ee_modpack_installer
C:\ProgramData\anaconda3\python.exe -X utf8 build_pack.py
```

- `build_pack.py` 生成 `build\stage\`、`setup.iss` 并调用 Inno Setup 7 的 `ISCC.exe` 输出到 `dist\`。
- 选项：`--compression lzma2/fast`（快速测试）、`--solid`、`--privileges lowest`（无 UAC 测试用）、
  `--docs-root <路径>`（测试时不碰真实文档目录）、`--output-basename`、`--iss-name`、`--skip-compile`。
- 安装器注意：`DisableDirPage=no` + **`AppendDefaultDirName=no`**（Inno 默认会把 `DefaultDirName`
  末段再拼到用户选的路径后，变成两层同名目录）；向导校验 `Baldur.exe` + `chitin.key`。

### 1.4 安装/卸载验证

- 验证脚本：`run_install_test.py`（用 `Setup-TestOnly.exe` + 临时最小游戏目录 + 临时文档目录，
  验证安装产物、备份、卸载还原）。`Setup-TestOnly.exe` 是测试构建，不留在成品里。
- 2026-12-20 更新规则后重测：最小干净目录静默安装 exit 0（163.9s），所有检查项 PASS
  （保留 `WeiDU.log` / `WeiDU_bak.log` / `weidu.conf` / 三个外部目录；排除 IAbackup / IATweaksBackup /
  DEBUG / 其它 Setup exe）；卸载后恢复原版 `engine.lua`、`dialog.tlk`，还原哨兵 `Baldur.lua`，
  清理 `_modpack_backup`，全部 PASS。
- 覆盖前备份 `engine.lua`、`lang\zh_CN\dialog.tlk`、已有的 `Baldur.lua` 到
  `{app}\_modpack_backup\`；卸载后自动还原并清理备份。
- 安装目录在 `Program Files` 下时写游戏目录需要管理员权限（安装器提权一次；
  `{userdocs}` 仍按系统已知文件夹取）。

## 2. 升级补丁（update patch）

后续修复用单独的升级补丁分发，不再重出整套整合包。

- **命名约定（以后默认都按这个）**：`dist\烤鱼版升级补丁YYYYMMDD.exe`
  （YYYYMMDD = 补丁批次日期，默认构建当天，可用 `--date` 覆盖）。
- **更新内容页**（2026-12-23 起）：安装读条页（`wpInstalling`）的进度条下方显示可滚动的更新内容框，
  内容在构建时取自 `docs/update-notes.md` 里**从最新升级单元一直到 u002** 的各节（每个功能点一句话），
  由 `build_patch.py` 生成并嵌入补丁 exe；`update-notes.md` 缺文件或没有 u002 及之后的节时构建报错。
- 构建脚本：`build_patch.py`。

```bat
cd /d C:\robovoid\bgt\IA_GrilledFish\workspace\bg2ee_modpack_installer
C:\ProgramData\anaconda3\python.exe -X utf8 build_patch.py
```

### 2.1 打包内容

- 仓库当前 `workspace\gsConfigIA\gsConfigIA\` 整个模组目录（含最新的
  `components/upgrade\uNNN_YYYYMMDD.tpa` 升级单元）+ 主游戏目录的 `Setup-gsConfigIA.exe`。
- **不打包 `font\*`**（`font\HANBOLD.ttf` 19.55 MB，占模组目录 91.7%）：只有 base 的
  `components\base\a_system.tpa` 会把它拷进 `override`，升级单元不使用；主整合包已装过它，
  补丁不含也不会删游戏里已有那份。排除字体后补丁从 12.4 MB 降到约 3.3 MB
  （剩余大头是 `lib\ia_bestiary.tph` 1.48 MB 与 `Setup-gsConfigIA.exe` 1.39 MB）。
- 产物示例：`dist\烤鱼版升级补丁20261221.exe`（12,420,957 字节，为排除字体前的版本；
  `dist\烤鱼版升级补丁20261221.zip` 是同一 exe 的压缩副本，供论坛上传）。

### 2.2 安装流程

1. 向导选游戏目录：校验 `Baldur.exe` + `chitin.key`，并要求已有烤鱼版的
   `gsConfigIA\gsConfigIA.tp2` 与 `_gsmods_external\gsConfigIA_markers\base.mrk`
   （缺则提示先装主整合包）。
2. 覆盖 `<游戏目录>\gsConfigIA\`。
3. `build_patch.py` 自动解析 `gsConfigIA.tp2` 里最后一个 `BEGIN` 的 0 基编号作为目标组件
   （2026-12-23 起每次补丁在 tp2 末尾追加一个新组件，不再重装旧组件），在游戏目录运行
   `Setup-gsConfigIA.exe --no-exit-pause --use-lang zh_CN --force-install-list <该编号>`；
   **不要加 `--yes`**（实测带 `--yes` 会把 tp2 全部组件都装上）。新组件调同一个
   `gs_upgrade_install`，靠 marker 跳过旧单元、只跑新增单元；玩家即使已在 gsConfigIA 之后
   装了别的 mod，也不会触发卸载/domino。
4. 安装前先查最新升级单元对应的 marker（`build_patch.py` 取 `components/upgrade/` 下文件名
   排序最后一个 `uNNN_YYYYMMDD.tpa` → `upgrade.<unit>.mrk`）：已存在则直接提示「已应用过」并跳过
   WeiDU；否则运行 WeiDU 后检查该 marker 是否生成并提示结果。
5. 不创建卸载器（`Uninstallable=no`）：它覆盖的是原整合包的文件，避免误卸把 `gsConfigIA\`
   删掉；WeiDU 自己仍有 `_gsmods_external/gsConfigIA_backup/<组件编号>` 备份。
6. 完成页提供两个按钮：「完成并退出」立即结束；「完成不退出（查看更新内容）」留在完成页并在下方展开可滚动的更新内容框（与安装读条页同一份 patch notes），看完后可按右下角「关闭」或右上角窗口关闭按钮退出。静默安装不显示该按钮。

选项：`--date`、`--output-basename`、`--compression`、`--mod-src`、`--game-dir`、`--inno-dir`、
`--iss-name`、`--output-dir`、`--skip-compile`、`--iss-only`（`--privileges` 仍接收但固定按
`lowest` 编译）。

> 历史说明：2026-12-21 的首个补丁走的是旧方案（`--force-install-list 1` 重装组件 2，已装的
> 玩家会被 WeiDU 自动卸载/重装并重跑全部单元）；2026-12-23 起改为追加新组件编号方案。
> 两种方式在 `WeiDU.log` 里都保持正常记录，但后者不碰玩家后装的 mod。

### 2.3 验证记录（2026-12-21，隔离迷你游戏目录）

- 静默 `/VERYSILENT /SUPPRESSMSGBOXES /DIR=... /LOG=...`：覆盖 gsConfigIA 成功；WeiDU 组件
  「gsConfigIA：增量升级」`SUCCESSFULLY INSTALLED`，无 `PATCH_WARN`；生成
  `upgrade.u001_placeholder.mrk` / `upgrade.u002_20261221.mrk`；`WeiDU.log` 追加
  `~GSCONFIGIA\GSCONFIGIA.TP2~ #0 #1`；反编译确认 `AR0602.BCS`（`Continue()` +
  `TakeImportItems=0` 条件）、`baldur.bcs`/`baldur25.bcs`（`!Exists` 守卫 + 清理控制块）、
  `c4efOBV1..6.bcs`（顶部 purge 块）均已打上。
- 隔离迷你目录必须给全 `lang\<每种语言>\dialog.tlk`（真实 BG2EE 是完整的 12 个语言目录），
  否则 WeiDU 25100 报 `ERROR: None of the dialog paths were a match against zh_CN`；
  另外测试目录要有假 `Baldur.exe` 过 Inno 的目录校验。

## 3. 安装器通用机制与踩坑

### 3.1 安装包 / 升级补丁不能放在游戏目录里

- **现象**：玩家把补丁 exe 直接放进游戏目录再运行，随后启动游戏 / 读档时报
  `找不到 <游戏目录>\%SystemRoot%\system32\comctl32.dll`。
- **真因**：`Setup-*.exe` 是 WeiDU 识别的 mod 安装器命名，WeiDU 会扫游戏目录里的 `Setup-*.exe`
  并尝试自动更新它，放游戏目录里就出 bug；与文件名是否中文、`SystemRoot` 环境变量无关。
- **措施**：`build_pack.py` 与 `build_patch.py` 的 `[Code] InitializeSetup` 开头都会检查安装器
  自身原始 exe 所在目录（从 `GetCmdTail` 的 `/SL5="$off,size,size,<原始exe>"` 解析，不能用
  `ParamStr(0)`——那是 Inno 解压到 `%TEMP%` 的引擎副本）。若该目录同时有 `chitin.key` 和
  `Baldur.exe`，弹 `SuppressibleMsgBox`（「检测到安装程序被放在了游戏目录里…请移动到游戏目录
  之外再运行…点确定退出」），`Result := False` 退出，不覆盖文件也不跑 WeiDU。
- **附带坑**：Inno Setup 7.1.1 的 Pascal Script 里 `Pos()` 遇到中文（全角）字符会把匹配位置
  算错（每字符 +1，`Length`/`Copy` 正常）。解析 `/SL5=` 这类含中文路径的字符串要用自写的
  `CharPos()` 逐字符比较。

### 3.2 Inno Setup 7 manifest 依赖 `%SystemRoot%`（缺环境变量时启动即失败）

- **现象**：进程环境里没有 `SystemRoot` 时，安装器在加载器阶段直接失败（0xC0000135 / 报
  `找不到 <目录>\%SystemRoot%\system32\comctl32.dll`）。
- **原因**：Inno Setup 7 的 `SetupLdr.e32/e64`、`Setup.e32/e64` 模板 manifest 里写死了
  `<file name="comctl32.dll" loadFrom="%SystemRoot%\system32\" />` 等条目；缺变量时不会展开，
  会被当相对路径解析。
- **兜底**（`build_patch.py`，2026-12-21 加）：编译前把 Inno 目录复制到
  `build\inno_noloadfrom`，抹掉 4 个模板 manifest 里的 `loadFrom` 条目（等长空格），并加
  `DisablePrecompiledFileVerifications=setup setupldr` 跳过对这两个模板的哈希校验；编译后检查
  输出里不再有 `loadFrom`。
- 安装器固定 `PrivilegesRequired=lowest`，`[Code] InitializeSetup` 里先 `EnsureEnv()`（用
  `ExpandConstant('{win}')` 补回 `SystemRoot`/`windir`），再从 `/SL5=` 解出原始 exe 路径，用
  `ShellExecuteW('runas', 原始exe, 原参数 + '/GS_NOELEVATE')` 自己提权——Inno 自带的
  `PrivilegesRequired=admin` 自动提权在缺 `SystemRoot` 时 `ShellExecuteEx(runas)` 也会失败
  （1223/静默退出）。
- 自测（2026-12-21，隔离迷你目录静默安装）：普通环境与**删掉 `SystemRoot` 的环境**均能完成安装
  （提权子进程执行，标记生成、WeiDU 装好）；父进程因 `InitializeSetup` 返回 False 退出码为 1
  （子进程已单独跑完，交互运行不受影响）。
- 守卫实测：把补丁放含 `chitin.key`+`Baldur.exe` 的目录运行，静默 exit 1、日志
  `Refusing to install: installer is inside game directory ...`、无 marker；交互弹窗点确定后退出；
  放回目录外静默安装正常。
- **差异提醒**：`build_pack.py` 目前仍用原版 Inno（`PrivilegesRequired` 默认 `admin`），
  未接入 `prepare_inno()`；需要同样兜底时复用 `prepare_inno()` 即可（`build_pack.py` 已有守卫）。

### 3.3 其它已踩过的安装器小坑

- **`AppendDefaultDirName` 默认 yes**：Browse 选目录后 Inno 会把 `DefaultDirName` 末段再拼一层，
  必须显式写 `AppendDefaultDirName=no`。
- **静默测试目录必须给所有 `lang\<语言>\dialog.tlk`**，并且要有假 `Baldur.exe` 过目录校验
  （同上 2.3）。
- **WeiDU 退出码不可信**（打印 `FATAL ERROR` 也可能返回 0，升级补丁里也可能非 0）；
  判成败看 `_gsmods_external/gsConfigIA_markers/upgrade.<unit>.mrk` 是否生成与 `WeiDU.log`。
- 安装/测试时输出重定向到文件，别用管道（管道会挂住）。

## 4. 多机协作注意

- 本机脚本里写死的是本机路径（见 §0）；换机器构建时用 `--mod-src`、`--game-dir`、`--inno-dir`、
  `--docs-root` 覆盖，或在脚本顶部常量里改。
- 打包前先确认：主目录已装好且 `gsConfigIA\` 与仓库当前 `gsConfigIA\` 一致（升级补丁会用仓库版覆盖）；
  Steam 干净基线未被改动；文档目录里 `Baldur.lua` 与 60 张 `portraits` 是最终预设。
- 改动打包规则/踩坑后先更新本文（仓库内），再改安装器工程里的脚本注释与 README 指针。
