// u009：恢复 BHARVAL / BHNALLA 街头初遇状态的 AR0900 区域限制。
// cdtweaks #1160（Multiple Strongholds 无限制）的 stronghold_temples.d 把两者的
// state 0 触发器改成 NumTimesTalkedTo(0) + Global("BeholderPlot",0)，删掉了
// AreaCheck("AR0900")。街头联系人由 SHOUTINV.BCS 用 StartDialogueNoSet 强制搭话，
// NumTimesTalkedTo 不会自增；到了神殿里仍会命中街头状态链，响应动作再次执行
// EscapeAreaMove（BHARVAL 是 AR0902 原地 577,650），导致无限循环、接不到任务。
// 这里只补回区域限制（BHARVAL 同时补回 CDSpawnArval=0），保留无职业限制。

REPLACE_TRIGGER_TEXT ~bharval~
	~NumTimesTalkedTo(0)[%TAB% %LNL%%MNL%%WNL%]+Global("BeholderPlot","GLOBAL",0)~
	~NumTimesTalkedTo(0) Global("CDSpawnArval","GLOBAL",0) AreaCheck("AR0900") Global("BeholderPlot","GLOBAL",0)~

REPLACE_TRIGGER_TEXT ~bhnalla~
	~NumTimesTalkedTo(0)[%TAB% %LNL%%MNL%%WNL%]+Global("BeholderPlot","GLOBAL",0)~
	~NumTimesTalkedTo(0) AreaCheck("AR0900") Global("BeholderPlot","GLOBAL",0)~
