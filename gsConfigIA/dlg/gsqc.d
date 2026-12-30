// gsConfigIA u011: 营地编年史官（烤鱼宗师）GSQCHRN —— 打开铁砧新增任务编年史（GSQC_PAGE）。
// 写法参照 SadoEE PSXQCAIN.d：EEex_LuaTrigger/EEex_LuaAction 里不写空格
// （EET 引擎会吃掉块内空格；WeiDU 编译器也会在 == 处拆行）。

BEGIN ~GSQCHRN~

IF ~EEex_LuaTrigger("return(GSQC_Installed())")~ THEN BEGIN gsqc_hello
	SAY @25110310
	IF ~~ THEN REPLY @25110311 DO ~EEex_LuaAction("GSQC_Open()")~ EXIT
	IF ~~ THEN REPLY @25110312 EXIT
END
