@echo off
rem ============================================================================
rem gsConfigIA 卸载钩子（由 tp2 的 AT_UNINSTALL 调用）
rem
rem 只有 base 组件挂这个钩子：卸载时兜底删掉 base.mrk，保证下次安装重新铺底。
rem 升级组件的 marker 不在这里清 —— 它们都是 COPY 产物，WeiDU 已按组件记在
rem UNINSTALL.<组件号> 里，卸载哪个组件只会删掉它自己装的 marker；早先这里
rem 通配清 upgrade.*.mrk 会把旧组件的 marker 一并冲掉，已废弃。
rem
rem 命令的工作目录是游戏目录（WeiDU 的约定），所以用相对路径。
rem ============================================================================

if /i "%~1"=="base" (
  del /q "_gsmods_external\gsConfigIA_markers\base.mrk" 2>nul
  exit /b 0
)
