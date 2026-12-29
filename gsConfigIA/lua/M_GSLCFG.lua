-- gsConfigIA —— 遗产模式档位数值表
--
-- 本版只启用原版档位 1（巴尔遗产），用于复核遗产模式原版数值；
-- 后续如需扩展难度，再在表里补 [2..] 并配合 M_GSLEG.lua 的档位选择/钩子。
--
-- 字段说明：
--   hp.small / hp.big : HP 变换 x -> floor(mul * x + add)
--                       small = EA <= 6；big = EA > 6（原版这样分组）
--   ac                 : 天生 AC 与基础 AC 各减这个数（原版 11）
--   thac0              : 基础 THAC0 减这个数（原版 5）
--   saves              : 五个 base 豁免各减这个数（原版 5）
--                       写入时默认钳到 0（Baldur.lua [Game Options] ExpandedLegacyFixSaves）
--   levels             : 三个职业等级（非 0 时）各加这个数（原版 12）
--   apr                : 派生每轮攻击次数（APR）加成；本版只保留档位 1，原版
--                        CDerivedStats::Reload 的 +1 照常生效，不接管该段
--   xp                 : XP 值变换 x -> mul * x + add（需要游戏内 bonus XP 开着）
--   gold               : 携带金币加这个数（需要游戏内 bonus Gold 开着）

gsConfigIALegacy_tiers = {
	[1] = { -- 巴尔遗产（原版数值）
		hp = { small = { mul = 2, add = 20 }, big = { mul = 3, add = 80 } },
		ac = 11,
		thac0 = 5,
		saves = 5,
		levels = 12,
		apr = 1,
		xp = { mul = 2, add = 1000 },
		gold = 75,
	},
}
