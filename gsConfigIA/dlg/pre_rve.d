//活力重现新增固定战前准备选项

EXTEND_BOTTOM ~IASPY4~ 0
	IF ~CombatCounter(0) !See(NearestEnemyOf(Myself))~
	THEN REPLY @25100101
	DO ~~
	GOTO prebuff0
END

APPEND ~IASPY4~
	IF ~~ THEN BEGIN prebuff0
		SAY @25100112
		IF ~Kit(LastSeenBy(Myself),MAGESCHOOL_NECROMANCER)~ THEN REPLY @25100103 DO ~~ GOTO prebuff1
		IF ~!Kit(LastSeenBy(Myself),MAGESCHOOL_NECROMANCER)~ THEN REPLY @25100104 DO ~~ GOTO prebuff2
		IF ~~ THEN REPLY @25100102 DO ~~ GOTO 0
	END

	IF ~~ THEN BEGIN prebuff1
		SAY @25100111
		IF ~~ THEN REPLY @25100105 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spini59",Myself)) DestroySelf()~ EXIT
		IF ~~ THEN REPLY @25100106 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spini57",Myself)) DestroySelf()~ EXIT
		IF ~~ THEN REPLY @25100107 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spini58",Myself)) DestroySelf()~ EXIT
		IF ~~ THEN REPLY @25100108 DO ~SetGlobalTimer("Iarecastskel","GLOBAL",TEN_ROUNDS) ActionOverride(LastTalkedToBy,ReallyForceSpellRES("spini62",Myself)) DestroySelf()~ EXIT
		IF ~~ THEN REPLY @25100109 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spini64",Myself)) DestroySelf()~ EXIT
		IF ~~ THEN REPLY @25100113 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spini65",Myself)) DestroySelf()~ EXIT
		IF ~~ THEN REPLY @25100102 DO ~~ GOTO 0
	END

	IF ~~ THEN BEGIN prebuff2
		SAY @25100111
		IF ~~ THEN REPLY @25100105 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spini59",Myself)) DestroySelf()~ EXIT
		IF ~~ THEN REPLY @25100106 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spini57",Myself)) DestroySelf()~ EXIT
		IF ~~ THEN REPLY @25100107 DO ~ActionOverride(LastTalkedToBy, ForceSpellRes("spini58",Myself)) DestroySelf()~ EXIT
		IF ~~ THEN REPLY @25100102 DO ~~ GOTO 0
	END

END

