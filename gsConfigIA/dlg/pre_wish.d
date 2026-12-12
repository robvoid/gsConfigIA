//许愿新增固定战前准备选项

EXTEND_BOTTOM ~wish25~ 0
	IF ~CombatCounter(0) !See(NearestEnemyOf(Myself))~
	THEN REPLY @25100001
	DO ~~
	GOTO prebuff0
END

APPEND ~wish25~
	IF ~~ THEN BEGIN prebuff0
		SAY @25100009
		IF ~~ THEN REPLY @25100003 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spwish12",Myself)) ApplySpell(Myself, POOF_GONE)~ EXIT
		IF ~~ THEN REPLY @25100004 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spwish37",Myself)) ApplySpell(Myself, POOF_GONE)~ EXIT
		IF ~~ THEN REPLY @25100005 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spwish10",Myself)) ApplySpell(Myself, POOF_GONE)~ EXIT
		IF ~~ THEN REPLY @25100006 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spwish08",Myself)) ApplySpell(Myself, POOF_GONE)~ EXIT
		IF ~~ THEN REPLY @25100007 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spwish46",Myself)) ApplySpell(Myself, POOF_GONE)~ EXIT
		IF ~~ THEN REPLY @25100002 DO ~~ GOTO 0
	END
END