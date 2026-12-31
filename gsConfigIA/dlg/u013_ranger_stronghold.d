// u013：原版游侠据点「食人魔攻城」误判失败修复 + 计时放宽到 7 天。
//
// 1) MAIRYN.DLG：麦琳第一步任务奖励设置 OgronAssault 4 天 → 7 天。
// 2) DELON.DLG：戴伦发出食人魔警告时设置 OgronAssault 3 天 → 7 天；
//    同时写入 GSRngDelonSpoke=1，AR1100.BCS 的失败块只在戴伦真正说过警告后
//    才允许判定超时失败（EE Fixpack 的 CDDelonSpoke 同名做法，这里用独立变量）。
//    四处 SetGlobalTimer("OgronAssault","GLOBAL",THREE_DAYS)（state 21 的
//    立即警告与 state 27/30 的后续承诺）都位于戴伦的食人魔警告对话内，
//    统一改写并补写标记。

REPLACE_ACTION_TEXT ~MAIRYN~ ~SetGlobalTimer("OgronAssault","GLOBAL",FOUR_DAYS)~ ~SetGlobalTimer("OgronAssault","GLOBAL",SEVEN_DAYS)~

REPLACE_ACTION_TEXT ~DELON~ ~SetGlobalTimer("OgronAssault","GLOBAL",THREE_DAYS)~ ~SetGlobalTimer("OgronAssault","GLOBAL",SEVEN_DAYS) SetGlobal("GSRngDelonSpoke","GLOBAL",1)~
