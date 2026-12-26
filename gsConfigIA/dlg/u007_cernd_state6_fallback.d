// u007：CERND.DLG state 6 的通用兜底。
// state 6 原有 4 条自动 transition 都带条件；Jaheira 在队时只有
// InParty(Jaheira)+AreaCheckObject(AR2009,Jaheira)+!Dead(Jaheira) 那条可能成立，
// 任一子条件不满足就显示 INVALID_STATE 并卡死。非文本 transition 由引擎从后往前
// 求值，所以 EXTEND_TOP 放在顶端等于最后兜底：原 4 条都不满足时进入 state 70。
// 触发器用的全局变量从不赋值，恒为 0，同时充当幂等标记。

EXTEND_TOP ~cernd~ 6
	IF ~Global("gs_u007_cernd_state6_fallback","GLOBAL",0)~ THEN GOTO 70
END
