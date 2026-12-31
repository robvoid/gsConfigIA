-- gsConfigIA u011: 营地「烤鱼宗师」NPC（编年史官）+ 铁砧新增任务编年史页面
--
-- 铁砧（Improved Anvil）除《埋藏的野心》外的所有新增任务都没有任何 journal 写入
-- （DLG journal 标志 / AddJournalEntry 都不涉及它们），引擎 quests / looseEntries
-- 看不到，只能按 GLOBAL 变量重组进度。本文件：
--   1) 定义 GSQC_QUESTS：每个任务一个进度求值函数 + 逐阶段静态文案（数据来源见
--      gsConfigIA/docs/ia-quest-chronicle.md）；
--   2) GSQC_PAGE 菜单（GSQC.menu）列出任务标题/状态，选中后显示已达成的阶段；
--   3) 在 SadoEE 营地（SQCAMP）用钩子生成 NPC GSQCHRN（脚本名 GSQCHRN），对话
--      文件 GSQCHRN.DLG 通过 EEex_LuaAction("GSQC_Open()") 打开页面。
--
-- 只读 GLOBAL 整数，不写任何游戏状态。顶层只定义函数；引擎调用在函数/监听器里。
-- 依赖 EEex 与 SadoEE 营地（SQCAMP / M_SQCAMP.lua；缺少时安装单元直接跳过）。

GSQC = GSQC or {}
local C = GSQC
C.RES = 'GSQCHRN'
C.SPOT = { 1560, 1030, 8 }   -- SQCAMP 坐标：篝火东侧、老学者西南的空地

local function G(name)
	if not EEex_GameState_GetGlobalInt then return 0 end
	local ok, v = pcall(EEex_GameState_GetGlobalInt, name)
	return (ok and tonumber(v)) or 0
end

-- 任务数据 ---------------------------------------------------------------
-- 每个任务：
--   title  : 列表里显示的名字
--   qual   : 未开始且不具备该条件时隐藏（BAF 触发器字符串；nil = 所有人可见）
--   value  : 返回已完成的阶段数（0..doneAt，单调）
--   doneAt : 达到该值即「完成」
--   steps  : { [1] = 文案, ... }
--   failed : 可选的失败判定函数；true 时显示 failedText（状态「失败」）
--   note   : 可选的补充说明（显示在详情末尾）
local function job(var, max)
	return function()
		local v = G(var)
		if v < 0 then return 0 end
		if v > max then return max end
		return v
	end
end

-- 审判日：两个变量拼 4 个阶段
local function judgmentValue()
	local plot, stalk = G('Iajdplot'), G('Iajdstalk')
	if stalk >= 2 then return 4 end
	if stalk >= 1 then return 3 end
	if plot >= 2 then return 2 end
	if plot >= 1 then return 1 end
	return 0
end

-- 安玛莉尔：Iaamarieljob 取值 1,2,3,6 映射到 4 个阶段
local function amarielValue()
	local v = G('Iaamarieljob')
	if v >= 6 then return 4 end
	if v >= 3 then return 3 end
	if v >= 2 then return 2 end
	if v >= 1 then return 1 end
	return 0
end

-- 日志型任务（埋藏的野心 / SibelNPC 两条）：直接读引擎 quests 表里已收到的日志条目，
-- 状态取 q.stateType；关键点按条目文本片段匹配追加。
local entryStrCache = {}
local function fetchStr(v)
	if type(v) == 'string' then return v end
	v = tonumber(v)
	if not v or v < 0 then return '' end
	if entryStrCache[v] ~= nil then return entryStrCache[v] end
	local ok, s = pcall(Infinity_FetchString, v)
	s = (ok and s) or ''
	entryStrCache[v] = s
	return s
end

local function findJournalQuest(def, cache)
	local key = def.title
	if cache[key] ~= nil then return cache[key] or nil end
	local found = nil
	if type(quests) == 'table' then
		local m = def.journalMatch or {}
		if m.title then
			for _, q in pairs(quests) do
				if fetchStr(q.text) == m.title then found = q break end
			end
		end
		if not found and m.probe then
			for _, q in pairs(quests) do
				local ok = false
				for _, o in pairs(q.objectives or {}) do
					for _, e in pairs(o.entries or {}) do
						if fetchStr(e.text):find(m.probe, 1, true) then ok = true break end
					end
					if ok then break end
				end
				if ok then found = q break end
			end
		end
	end
	cache[key] = found or false
	return found
end

local function journalStatus(q)
	if not q then return 'none' end
	local none = (type(const) == 'table' and const.ENTRY_TYPE_NONE) or nil
	local done = (type(const) == 'table' and const.ENTRY_TYPE_COMPLETE) or nil
	if done ~= nil and q.stateType == done then return 'done' end
	if q.stateType ~= nil and (none == nil or q.stateType ~= none) then return 'active' end
	for _, o in pairs(q.objectives or {}) do
		for _, e in pairs(o.entries or {}) do
			if e.stateType ~= nil and (none == nil or e.stateType ~= none) then return 'active' end
		end
	end
	return 'none'
end

local function journalEntries(q)
	local out = {}
	if not q then return out end
	local none = (type(const) == 'table' and const.ENTRY_TYPE_NONE) or nil
	for _, o in pairs(q.objectives or {}) do
		for _, e in pairs(o.entries or {}) do
			if e.stateType ~= nil and (none == nil or e.stateType ~= none) then
				out[#out + 1] = e
			end
		end
	end
	table.sort(out, function(a, b) return (a.recvTime or 0) < (b.recvTime or 0) end)
	return out
end

local function journalEntryParts(def, e)
	local t = fetchStr(e.text):gsub('\r', '')
	local first, rest = t:match('^([^\n]*)\n(.*)$')
	if first and first:gsub('%s+$', '') == def.title then t = rest:gsub('^%s+', '') end
	local hint
	for _, kp in ipairs(def.keyPoints or {}) do
		if t:find(kp[1], 1, true) then
			hint = kp[2]
			break
		end
	end
	return t, hint
end

local QUESTS = {
	{
		title = '微光的秘密', qual = 'Class(Player1,RANGER_ALL)',
		value = job('Iarangerjob', 12), doneAt = 12,
		note = '所有游侠可做；完成后（配合浪人宗派与高声望）才能开启《善恶丑》。',
		steps = {
			'乌玛女巫（rumar01）伏诛后，你的游侠据点（乌玛丘陵，AR1100）附近开始出现怪事。',
			'迪伦（S!delon1）深夜来报：他在山上看到闪烁的亮光，亮光里有个巨大的阴影在吃人。你答应去查看。',
			'之后夜里迪伦（S!delon2 / S!delon3，需声望 20）数次看到山顶的亮光；他给你指出亮光所在，你决定独自上山查看。',
			'至热之心的骑士以谋杀罪逮捕了罗山和他女儿（S!girl1）。你以游侠信誉担保，换来宽限——骑士说首席检察官奥莉尔（S!auriel）两三日内会到。',
			'奥莉尔（S!auriel）抵达：查完附魔师与幻术师两条线索并回报后，她说迪伦有事要告诉你。',
			'迪伦（S!delon4）说昨晚亮光不在山上，而在山洞附近。你前去调查山洞。',
			'山洞里的「罗山」是精英变形怪（S!dopple）冒充的，真正的凶手露出原形——开战。',
			'你从变形怪身上找到雇佣信（S!misc22）交给奥莉尔（S!auriel），证明罗山无辜；她让你去至热之心骑士团放人。',
			'骑士团洗清罗山嫌疑，托你追查「纠缠符记刺客会老爹」（S!runef），并交给你半张密码字条（S!misc24）与 100000 经验。',
			'你从费尔克拉格巢穴（AR1203）的符文刺客（S!rune1）身上取得另一半字条（S!misc23），两张拼成完整密件（S!misc25）。',
			'在铜冠酒店下水道（AR0404）的桌上找到刺客会最高领袖留下的密信（S!misc26）。',
			'你在小牙关（AR1700）击杀纠缠符记刺客会老爹（S!runef）；若你是堕落游侠，同时恢复游侠身份。',
		},
	},
	{
		title = '善恶丑·天鹅女圣物', qual = 'Kit(Player1,VAGRANT)',
		value = job('Iaswanmejob', 9), doneAt = 9,
		note = '浪人专属；前置需完成《微光的秘密》且声望 > 15。',
		steps = {
			'天鹅女（S!swanme，乌玛丘陵 AR1107）的圣物『沼泽地的圣物』（S!misc39）被一个相貌丑陋的男贼偷走。你答应替她们找回。',
			'五壶酒店（AR0511）的占卜师（S!looker）不收钱，只收一件强大的魔法物品作寻人报酬，让你一小时后再来。',
			'至热之心首席检察官奥莉尔（S!auriel）出现，揭穿占卜师本人就是职业骗子：她今天见过那个丑脸男人，他在神殿区出现后躲进了下水道。',
			'你循线追踪丑脸男人马尔巴（S!malbar / S!malba2），找到了他的下落。',
			'马尔巴交出一块『难看的石头』（S!misc38），说圣物早已交给指使他的人；随后他逃走或坠楼自尽。',
			'魔室（ARia18）里，骗子占卜师露出真面目——他是预言与阴谋之神。他把奥莉尔引到乌玛丘陵山洞，派伏击者（S!elego3 / S!elego4 / S!elego5 / S!ultgod）等她；还在你身上下了指使术：奥莉尔若死，你也会死。',
			'你赶到乌玛丘陵山洞，击杀四名伏击者（S!elego3 / S!elego4 / S!elego5 / S!ultgod），救下奥莉尔。',
			'奥莉尔向你道谢后离开（+45500 经验）。',
			'你把圣物交还天鹅女（S!swanme）；她们赠你『湖岸行者之斧+4』（S!axe02）、125000 金币与每人 45000 经验。',
		},
	},
	{
		title = '善恶丑·古董石遗物', qual = 'Kit(Player1,VAGRANT)',
		value = job('Iaoldsquijob', 4), doneAt = 4,
		note = '《善恶丑》的遗物支线，也是《苏丹尼斯拉的远古秘密》的入口条件之一。',
		steps = {
			'第 6 章后，大桥区的老松鼠（S!squi04）把珍藏一生的『古董石』（S!misc47）送给你，希望你找到它的用途。',
			'第 6 章后，你用古董石（S!misc47）点击祭台（S!pull 脚本），唤出了海之母的化身（S!avatar）。',
			'海之母的化身（S!avatar）说『那是献给海洋母亲的，不许你拿走』，随后消失。',
			'你在太阳宝石台座（SHCRYSTA）处用魔法牵引器（S!misc46）拉出『诸神的红宝石』（S!misc45），+25500 经验。',
		},
	},
	{
		title = '苏丹尼斯拉的远古秘密', qual = 'Kit(Player1,VAGRANT)',
		value = job('Iammirrorjob', 6), doneAt = 6,
		note = '浪人专属；入口需《善恶丑》完成、第 6 章后，并消耗诸神的红宝石（S!misc45）。',
		steps = {
			'你带着诸神的红宝石（S!misc45）在索丹尼斯拉点击入口（Trania28），被传送到生命之树下的密室（ARia23）；受难天鹅女（S!swanfa）在此现身。',
			'受难天鹅女（S!swanfa）把守护千年的『湖岸行者之镜』（S!misc53）交给你——它会解封你祖先在索丹尼斯拉的故居。她的使命完成，安然逝去。',
			'在封印之屋（AR2810）见到游侠维特兰德领主的灵魂（S!rngspi）：镜子大师每千年降临一次，而你是这一代的天选游侠，必须完成他千年前未竟的战斗。',
			'你先用幸运的坚果（S!misc57，向密室松鼠 S!squi05 换情报）与薄荷油（S!misc58）在生命之树（AR2806）引出并击杀毒蛇群（S!vipmir）与蛇王（S!vipmi1），再在封印之屋（AR2810）的魔法池边依次击败守卫（S!skelmi / S!windmi / S!spidmi）；湖岸行者之镜修复完成（+15000 经验）。',
			'三面镜子——燃烧的镜子（S!misc54）、染血的镜子（S!misc55）、木质镜子（S!misc56）集齐，镜子大师（S!mom）即将现身。',
			'你击败了镜子大师（S!mom，ARia27），兑现千年前的天选游侠预言；可回池塘之灵（iaponcre）交镜换湖岸行者之斧+5（S!axe03）。',
		},
	},
	{
		title = '老人党的故事', qual = 'Kit(Player1,MAGESCHOOL_NECROMANCER)',
		value = job('Iaoldonejob', 5), doneAt = 5,
		failed = function() return G('Iaoldonefailed') >= 1 end,
		failedText = '你拒绝了老人党的求助（声望 -4）。三天后，墓穴巫妖的刺客找上门来。',
		note = '死灵法专属；前置需完成玛维拉/吉普赛线（GypsyJob=14）、第 6 章后并装备 S!robe01。',
		steps = {
			'『老人党』最后的成员（S!oldone）来到法师据点（AR0411）求助：四百年前，三位纯法师与五位魔武兼修的法师因力量之争结仇，后者化为墓穴巫妖，追杀老人党至今。你答应与他一同讨伐。',
			'你们被传送到墓穴巫妖的藏身处（ARia20），巫妖头目（S!grlch6）把老人党的领袖认了出来，并把你看作他的新学徒。',
			'三名守护巫妖（S!grlch5 / S!grlch6 / S!grlch7）全部伏诛，老人党最后的成员（S!oldon2）仍站立着，要与你说话。',
			'战斗结束。老人党最后的成员（S!oldon2）把『老人党的斗篷』（S!clck06）和 50000 经验赠予你作谢礼与纪念（若他不幸阵亡，则由你独自为这段四百年恩怨画上句号）。',
			'你在 ARia20 找到了老人党的学徒莫伊德（S!morid1），并决定是否收他为徒；若收下，他之后会以（S!morid2）在法师据点（AR0411）提供定制配方与新法术。',
		},
	},
	{
		title = '玛维拉与吉普赛预言', qual = 'Class(Player1,MAGE_ALL)',
		value = job('GypsyJob', 14), doneAt = 14,
		note = '扩展法师据点线，也是《老人党的故事》的前置。与帕夏开战（阶段 10）在 IA v7 中没有后续推进，会卡住。',
		steps = {
			'法师据点（AR0411）里的吉普赛占卜师玛维拉（S!gypsy）给你第一个预言：球体里有个魔法柜子每周会给你新的宝物；她还提醒你「你在某个熔炉里放过什么东西」。',
			'查看据点的熔炉（FURNACE1）：熔炉里蹦出一只愤怒的元素王子（S!elemmu）。',
			'回去找玛维拉（S!gypsy）：第二个预言——「一个可怜的乞丐会送给你一个无价的珠宝盒」，他在一个帐篷旁边。',
			'在崔米镇（AR2000）帐篷旁找到乞丐（S!beggar），花 1000 金币买下珠宝盒（S!misc19）。',
			'五壶酒店二楼（AR0511）遇到托姆圣武士费尔迪南德·阿尔巴特罗斯爵士（S!order）：他说盒子是封印恶魔的异次元监狱，交到「女主人」（S!lady1）手里会放出恶魔。你选择不相信/赶走他。',
			'回五壶酒店（AR0511）：把盒子交给圣武士（S!order），或把盒子交给「女主人」（S!lady1）、揭穿她是恶魔仆从并击败出现的恶魔（S!lady2）。',
			'回玛维拉（S!gypsy）：下一个预言——「球体里有个非常寒冷的房间，财宝在等你」。',
			'进入冰火房间（AR0412）：击败冰魔像（S!icego1）与火元素（S!elego1），打开宝箱。',
			'回玛维拉（S!gypsy）：她惊叫「他来了！」——卡丽杉酋长穆罕默德帕夏（S!pasha）追杀她多年；她塞给你卷轴（S!scrl06 / scrla4）后传送逃走。',
			'帕夏（S!pasha）出现在法师据点（AR0411）：选择「准备受死吧」→ 与帕夏开战（声望 -2）。此分支不会推进后续预言。',
			'或与帕夏（S!pasha）握手言和：+30000 经验、声望 +1。',
			'赌约之神（S!gypgod）现身：这一切是他与另一位神的赌局；你们没上当让他输了赌局，随后三名敌人（S!elego2 / S!rakgyp / S!ladygy）出现。',
			'击败三名敌人（S!elego2 / S!rakgyp / S!ladygy）。',
			'与帕夏（S!pasha）道别：+60000 经验、声望 +1、获赠卷轴（S!scrl27）；他传送回卡丽杉。',
		},
	},
	{
		title = '审判日', qual = nil,
		value = judgmentValue, doneAt = 4,
		note = '观察者堡垒线；超时未击败恶魔亲王会失去审判日之剑。',
		steps = {
			'【遇见信使】你带着安格维多达（痛苦之流，sw1h60）并在观察者堡垒反圣武士层（AR3022）击败 gorgit 后，在观察者堡垒外域（AR3000）击败前来索要模板的恶魔领主（S!dlord）。',
			'【铸成神剑】请塞斯潘纳或克伦威尔铸成审判日+5（S!sw04）：两块审判日精元（野蛮人半块 S!misc07 + 法师半块 S!misc08）、精巧手册（S!misc06）、固化卷轴（S!misc02）、安格维多达+4（sw1h60）、黑暗灾难之剑（scrl9x）/法术启动（scrl9d）/许愿术（scrlb4）卷轴、恶魔领主之血（S!misc17）与 250000 金币。',
			'【剑之试炼】审判日之剑在口袋位面（AR4500）或 AR0334 借剑灵（S!spy2）开口：必须在七天之内回到取得恶魔之血的地方（观察者堡垒外域 AR3000）迎战宿命之敌。',
			'【预示日】你在七天内于观察者堡垒外域（AR3000）击败恶魔亲王（S!demgod），完成了预示日。',
		},
	},
	{
		title = '松鼠：一颗硬坚果', qual = nil,
		value = job('Iasquirjob', 9), doneAt = 9,
		note = '所有主角可做的新遭遇链。',
		steps = {
			'大桥区（AR0500）的一只松鼠（S!squi01）请求你去找它住在乌玛丘陵（AR1100）的兄弟，告诉它兄弟自己在这里过得很好。',
			'你在乌玛丘陵（AR1100）找到它的兄弟（S!squi02），转达了消息。',
			'松鼠兄弟（S!squi02）托你把它吃不完的榛果（S!misc44）带回阿斯卡特拉的大桥区（AR0500），交给它们年迈的叔叔（S!squi03）。',
			'大桥区的松鼠叔叔（S!squi03）收下榛果（+15500 经验），并告诉你他无意中听到一桩刺杀阴谋。',
			'刺客们计划刺杀退休议员艾克顿·巴西斯领主；你赶往大桥区城东他的宅邸（AR0500）。',
			'你救下了艾克顿·巴西斯领主（iaacton），得到谢礼与后续情报。',
			'艾克顿告诉你：幕后是一个神秘组织，他们的藏身处入口（AR0530）有结界保护，需要精金粉尘才能破解。',
			'你在 AR0530 用精金粉尘破解结界后进入藏身处（AR0506），摧毁了犯罪组织。',
			'你向艾克顿复命（iaacton2）：线索指向「魔符会」，残余文件（S!misc48）；他赠予报酬（每人 22500 经验等），并承诺日后与你并肩作战。',
		},
	},
	{
		title = '安玛莉尔与第三色之谜', qual = nil,
		value = amarielValue, doneAt = 4,
		note = '幽暗地域（乌斯特纳萨）新任务。',
		steps = {
			'你在幽暗地域（AR2207）遇到被追捕的安玛莉尔（S!amarie）：邪神杀了她父亲并诅咒了她年幼的弟弟安玛（S!ammar）；她的魔法石呈绿色与红色之外的「第三种颜色」——黄色。你答应帮她找回弟弟。',
			'你找到了被石化的安玛（S!ammar）——他在生与死之间，所以魔法石是黄色；必须先问过姐姐他的名字（安玛），再准确念出「安玛」才能救他。',
			'安玛（S!ammar）被解救，你带他回到姐姐安玛莉尔（S!amari2）身边。',
			'姐弟重逢；安玛莉尔（S!amari2）送上卷轴与金币作为谢礼。',
		},
	},
	{
		title = '凡雅：风矛之丘后续', qual = nil,
		value = job('VanyaJob', 6), doneAt = 6,
		note = '风矛之丘（Post-Firkraag）后续任务链。',
		steps = {
			'凡雅（S!palad，风矛之丘 AR1200）找到你：费尔克拉格的巢穴（AR1203）被一大群符文刺客（S!rune1 / S!rune2 / S!rune3）占据，她请求你去消灭他们。',
			'你清剿了盘踞在费尔克拉格巢穴（AR1203）里的符文刺客（S!rune1 / S!rune2 / S!rune3）。',
			'向凡雅（S!palad）复命，领取第一笔酬劳并获得下一个任务。',
			'凡雅（S!palad）请你前往风矛之丘（AR1202）：那里出现了从未见过的邪恶变种怪物，它们的女王是一条可怕的毒蛇，必须找出并杀掉她。',
			'你杀死了风矛之丘（AR1202）上的毒蛇女王。',
			'你向凡雅（S!palad）复命，完成了她的委托。',
		},
	},
	{
		title = '拉沃克的事后请求', qual = 'Class(Player1,MAGE_ALL)',
		value = job('Ialavokjob', 5), doneAt = 5,
		note = '扩展法师据点 #2（恶魔位面后续）。',
		steps = {
			'拉沃克（法师据点 AR0411）提出请求，希望你再次前往恶魔的位面查看异动。',
			'你重返恶魔位面（AR0414）。',
			'恶魔化身（S!force1 / S!force2）现身：他不满有人干涉，决定亲手对付你。',
			'你击溃了恶魔化身率领的军队（S!force2）。',
			'恶魔化身承认失败：他将耗尽化身之力、把自己散布到宇宙中，未来一千年无法再占据新的化身。',
		},
	},
	{
		title = '埋藏的野心', qual = nil,
		journalMatch = { title = '埋藏的野心' },
		note = '德鲁伊/萨满专属长任务；原文已写入游戏任务日志，这里同步显示已收到的日志条目。',
		keyPoints = {
			{ '在德鲁伊树林袭击我们的狼人', 'NPC：维尔桑大师；地图：德鲁伊树林（AR1900/AR1901）' },
			{ '名为贾格杜的个人的线索', '敌人/首领：贾格杜（S!jagdu）' },
			{ 'Imnesvale的巡林人Merella', 'NPC：巡林人 Merella（Imnesvale 一带）' },
			{ '名为黑缟玛瑙的宝石', '关键物品：黑缟玛瑙；敌人：贾格杜（S!jagdu）' },
			{ '我收集的有关狼人活动的线索', 'NPC：维尔桑大师；地图：德鲁伊树林（AR1900/AR1901）' },
			{ '狼人攻击的目标将是贸易镇', '地图：贸易镇（AR2000）；敌人：贾格杜（S!jagdu）' },
			{ '贸易镇的狼人攻击已被挫败', '敌人：贾格杜（S!jagdu）；NPC：大德鲁伊菲莱恩、德拉姆·卡伦、Corneil（蒙面法师）' },
			{ '蒙面法师的Corneil', 'NPC：Corneil（蒙面法师）；目标：禁魔监狱的德拉迪尔' },
			{ '我离开了阿斯卡特拉，未能解决', '分支：离开/未能解决狼人渗透' },
			{ '被囚禁在禁魔监狱牢房中的精灵巫师德拉迪尔', '地图：禁魔监狱（Spellhold）；NPC：德拉迪尔' },
			{ '我从疯子德拉迪尔那里收集了一些零散的信息', 'NPC：德拉迪尔；地图：布罗林岛（Brynnlaw）' },
			{ '我带着精神错乱的巫师德拉迪尔回到了布罗林岛', '地图：布罗林岛（Brynnlaw）；NPC：德拉迪尔' },
			{ '我在已故布罗林的日志中找到了一些丢失的页面', '物品：布罗林日志残页、诅咒铁符号；NPC：菲莱恩' },
			{ '菲莱恩已经离开', 'NPC：菲莱恩、银桩；地图：阿斯卡特拉' },
			{ '我选择不再航行前往布罗林岛', '分支：未前往布罗林岛' },
			{ '我终于回到了阿斯卡特拉', 'NPC：维尔桑大师；地图：德鲁伊树林（AR1900/AR1901）' },
			{ '我在锐齿林道与银桩的领袖德拉姆·卡伦重逢', 'NPC：德拉姆·卡伦、菲莱恩；敌人：狼人伏兵、费罗·甘' },
			{ '在与费罗·甘的战斗后', '敌人：费罗·甘；地图：费尔克拉格巢穴（AR1203）；物品：阿格曼蒂安卷轴（S!misc72 / S!misc73）' },
			{ '我找到了阿格曼蒂安的卷轴', '物品：阿格曼蒂安卷轴 + 铁符号' },
			{ '我击败了费罗·甘', '敌人：费罗·甘；NPC：大德鲁伊菲莱恩；幕后：预言家' },
			{ '我担心我可能拖延太久', '失败分支：拖延太久' },
		},
	},
	{
		title = '阿卡尼斯家族诅咒', qual = nil,
		journalMatch = { probe = '西贝尔昨晚梦见她父亲了' },
		note = 'SibelNPC 任务线；原文已写入游戏任务日志，这里同步显示已收到的日志条目。',
		keyPoints = {
			{ '西贝尔昨晚梦见她父亲了', 'NPC：西贝尔（S!sibel）；地图：守望者堡垒（AR3000）外的纪念碑/传送石 → 过去的阿卡尼斯村庄' },
			{ '我们来到了阿卡尼斯家族的村庄', 'NPC：特里斯坦·阿卡尼斯领主（S!strist）；地图：过去的阿卡尼斯村庄；目标：大榆树之谜' },
			{ '我们发现了大榆树的病根', '地图：炼金术塔；物品：可疑的装置（毒药）' },
			{ '西贝尔的直觉和对炼金术设备', 'NPC/技能：西贝尔（S!sibel）；目标：配解药并报告阿卡尼斯领主' },
			{ '我们已经回到了奥术家族村庄的守望者堡垒', '地图：守望者堡垒（AR3000）；未解之谜：下毒者身份' },
			{ '阴谋背后的恶棍原来是领主劳伦斯·安伯维尔', '敌人：劳伦斯·安伯维尔（S!slawr1 / S!slawr2）；地图：阿卡尼斯村庄' },
			{ '我们去了守望者堡垒，找到了他父亲说过的纪念碑', '分支：拒绝进入过去的阿卡尼斯村庄' },
			{ '我选择放弃西贝尔的任务', '分支：离开任务，留下西贝尔（S!sibel）' },
		},
	},
	{
		title = '西贝尔的家族困境', qual = nil,
		journalMatch = { probe = '西贝尔收到了一封令人不安的信' },
		note = 'SibelNPC 任务线；原文已写入游戏任务日志，这里同步显示已收到的日志条目。',
		keyPoints = {
			{ '西贝尔收到了一封令人不安的信', '关键物品：劳伦斯·安伯维尔的信；NPC：劳伦斯·安伯维尔、维图斯·阿卡尼斯（S!svirt1/2/3）' },
			{ '西贝尔征求我的意见', 'NPC：西贝尔（S!sibel）；选择：支持阿卡尼斯家族 / 保留疑虑 / 拒绝维图斯的提议' },
			{ '对我建议她谋杀维图斯·阿卡尼斯的提议非常反感', '分支：西贝尔离队' },
			{ '一个魔像使者来了', 'NPC：魔像使者（S!smgol1 / S!smgol2）、维图斯·阿卡尼斯（S!svirt1/2/3）；地图：维图斯的藏身处' },
			{ '我们见过维图斯·阿卡尼斯。法师得到了西贝尔的帮助，试图毁灭劳伦斯', '分支：放弃他们的事业；NPC：维图斯、西贝尔（S!sibel）' },
			{ '我帮助西贝尔找回了一件能让我们进入恶人巢穴的神器', '物品：进入恶人巢穴的神器；NPC：维图斯·阿卡尼斯（S!svirt1/2/3）；敌人：劳伦斯·安伯维尔（S!slawr1/2）' },
			{ '是时候和安伯维尔家族决一死战了', '地图：安伯维尔巢穴；敌人：劳伦斯·安伯维尔（S!slawr1/2）；NPC：维图斯（S!svirt1/2/3）、西贝尔（S!sibel）' },
			{ '最后，胜利是我们的', '敌人：劳伦斯·安伯维尔；NPC：维图斯·阿卡尼斯、西贝尔（S!sibel）' },
		},
	},
}

C.QUESTS = QUESTS

-- 玩家资格判定（缓存） -------------------------------------------------------
local qualCache = {}
local function qualified(q)
	if not q.qual then return true end
	if qualCache[q.qual] ~= nil then return qualCache[q.qual] end
	local ok, res = pcall(function()
		local trig = EEex_Trigger_ParseConditionalString(q.qual)
		local hero = EEex_Sprite_GetInPortrait(0)
		if not trig or not hero then return true end
		return EEex_Trigger_EvalScriptFileConditionalAsAIBase(trig, hero) and true or false
	end)
	local v
	if ok then v = (res == true) else v = true end
	qualCache[q.qual] = v
	return v
end

-- UI 文本 -------------------------------------------------------------------
local T = {
	title = '铁砧任务编年史',
	close = '关闭',
	select = '请选择一个任务。',
	none = '尚未开始。',
	done = '完成',
	active = '进行中',
	failed = '失败',
	not_started = '未开始',
	count = '共 %d 个：%d 完成，%d 进行中，%d 失败，%d 未开始',
	next = '下一目标：',
}
C.T = T

-- 列表与详情 ----------------------------------------------------------------
C.rows = C.rows or {}
gsqListRows = gsqListRows or {}
gsqListRow = gsqListRow or 0

local function statusRank(s)
	if s == 'active' or s == 'failed' then return 1 end
	if s == 'none' then return 2 end
	return 3
end

-- 统一记录：无论进度来自 GLOBAL 还是引擎日志，都整理成同一形状
--   { def, idx, status, unlocked = { 已达成阶段 / 已收到日志条目（逐段）… },
--     nextText?, failedText?, note, journal? }
local function buildGlobalRecord(q, idx)
	local v = q.value()
	local failed = q.failed and q.failed() or false
	if not (v > 0 or failed or qualified(q)) then return nil end
	local st = 'none'
	if failed then st = 'failed'
	elseif v >= q.doneAt then st = 'done'
	elseif v > 0 then st = 'active' end
	local unlocked = {}
	local steps = q.steps or {}
	for i = 1, math.min(v, #steps) do unlocked[#unlocked + 1] = steps[i] end
	local rec = { def = q, idx = idx, status = st, unlocked = unlocked, note = q.note }
	if st == 'active' and v < #steps then rec.nextText = steps[v + 1] end
	if failed then rec.failedText = q.failedText end
	return rec
end

local function buildJournalRecord(q, idx, jcache)
	local jq = findJournalQuest(q, jcache)
	local st = journalStatus(jq)
	if not ((jq ~= nil and st ~= 'none') or qualified(q)) then return nil end
	local unlocked = {}
	for _, e in ipairs(journalEntries(jq)) do
		local t, hint = journalEntryParts(q, e)
		if t ~= '' then unlocked[#unlocked + 1] = t end
		if hint then unlocked[#unlocked + 1] = hint end
	end
	return { def = q, idx = idx, status = st, unlocked = unlocked, note = q.note, journal = jq }
end

local function rebuild()
	qualCache = {}
	entryStrCache = {}
	local out = {}
	local jcache = {}
	for i, q in ipairs(QUESTS) do
		local rec
		if q.journalMatch then
			rec = buildJournalRecord(q, i, jcache)
		else
			rec = buildGlobalRecord(q, i)
		end
		if rec then out[#out + 1] = rec end
	end
	table.sort(out, function(a, b)
		local ra, rb = statusRank(a.status), statusRank(b.status)
		if ra ~= rb then return ra < rb end
		return a.idx < b.idx
	end)
	for i = #gsqListRows, 1, -1 do gsqListRows[i] = nil end
	C.rows = out
	gsqListRow = 0
	for i, r in ipairs(out) do
		gsqListRows[i] = r
		if C.sel and C.sel.def == r.def then gsqListRow = i end
	end
end

function GSQC_OnOpen()
	C.sel = nil
	rebuild()
end

function GSQC_Title() return T.title end
function GSQC_CloseText() return T.close end

function GSQC_CountText()
	local done, active, failed, none = 0, 0, 0, 0
	for _, r in ipairs(C.rows or {}) do
		if r.status == 'done' then done = done + 1
		elseif r.status == 'active' then active = active + 1
		elseif r.status == 'failed' then failed = failed + 1
		else none = none + 1 end
	end
	return string.format(T.count, #(C.rows or {}), done, active, failed, none)
end

function GSQC_ListText(row)
	local r = gsqListRows[row]
	return r and r.def.title or ''
end

local function statusName(st)
	if st == 'done' then return T.done end
	if st == 'failed' then return T.failed end
	if st == 'active' then return T.active end
	return T.not_started
end

function GSQC_StatusText(row)
	local r = gsqListRows[row]
	return r and statusName(r.status) or ''
end

function GSQC_ListSelected(row)
	local r = gsqListRows[row]
	return r ~= nil and C.sel ~= nil and r.def == C.sel.def
end

function GSQC_ListClick()
	local r = gsqListRows[gsqListRow]
	if r then C.sel = r end
end

function GSQC_DetailTitle()
	local r = C.sel
	if not r then return '' end
	return r.def.title .. '  —  ' .. statusName(r.status)
end

function GSQC_DetailText()
	local r = C.sel
	if not r then return T.select end
	local parts = {}
	for _, line in ipairs(r.unlocked or {}) do
		if line ~= '' then parts[#parts + 1] = line end
	end
	if r.status == 'failed' and r.failedText then
		parts[#parts + 1] = r.failedText
	end
	if #parts == 0 then
		parts[1] = T.none
	elseif r.status == 'active' and r.nextText then
		parts[#parts + 1] = T.next .. r.nextText
	end
	if r.note then parts[#parts + 1] = r.note end
	return table.concat(parts, '\n\n')
end

local function onStack(name)
	local ok, r = pcall(Infinity_IsMenuOnStack, name)
	return ok and (r == true or r == 1)
end

function GSQC_Open()
	rebuild()
	-- 走 SadoEE 的全页助手：游戏暂停 + 世界压暗 + 对话结束后自动抬回世界菜单之上，
	-- 离开世界时自动关闭（PSXPG，与 SadoEE 的任务书页 PSXQ 一致）
	if PSXPG_Open then
		if PSXPG_Open('GSQC_PAGE') then return end
	end
	if not onStack('GSQC_PAGE') then Infinity_PushMenu('GSQC_PAGE') end
end

function GSQC_Close()
	if PSXPG_Close then PSXPG_Close('GSQC_PAGE') return end
	if onStack('GSQC_PAGE') then Infinity_PopMenu('GSQC_PAGE') end
end

-- 对话入口检查（GSQCHRN.DLG 用；无空格、无 == ：EE/EET 编译器限制同 SadoEE） ------------
function GSQC_Installed() return true end

-- 营地生成 NPC / 保护 ---------------------------------------------------------
-- 与 SadoEE M_SQNECR.lua 的 CAMP_PEOPLE 同款：免疫伤害/死亡/各种控制，HP 最低 1。
-- EEex_GameObject_ApplyEffect 的 effectAmount 是 Parameter1、dwFlags 是 Parameter2；
-- op101（免疫某 opcode）的目标 opcode 在 Parameter2，因此必须填 dwFlags。
local GSQC_CAMP_IMMUNE_OPS = { 12, 13, 55, 134, 209, 216, 238, 211, 213, 3, 5, 24, 25, 38, 39, 40, 45, 74, 76, 78, 80,
	109, 128, 157, 175, 185, 210, 217, 241 }
local GSQC_CAMP_PEOPLE = { SQPRIEST = true, SQMERCH = true, SQCAIN = true, SQWITHER = true, SQNECRO = true, GSQCHRN = true }

-- 属性被吸到 0 会致死（IGNOREDRAINDEATH，story mode 同款免疫），对应 opcode 367。
-- 原版 MINHP1.ITM 也自带 op367 + op208 + 一揽子免疫，护符槽空闲时一并给它装上
-- （护符槽被 S!IMMUNE 等占用时不顶掉原装备）。
local function giveMinHp1(sp)
	if not (sp.m_equipment and EEex_Action_ExecuteResponseStringOnAIBaseInstantly) then return end
	local items = sp.m_equipment.m_items
	if items:get(0) then
		EEex_Sprite_SetLocalInt(sp, 'GSQCMHP', 1)
		return
	end
	if e and worldScreen then
		local ok, eng = pcall(function() return e:GetActiveEngine() end)
		if not (ok and eng == worldScreen) then return end
	end
	EEex_Action_ExecuteResponseStringOnAIBaseInstantly('CreateItem("MINHP1",1,0,0)', sp)
	EEex_Action_ExecuteResponseStringOnAIBaseInstantly('XEquipItem("MINHP1",Myself,SLOT_AMULET,EQUIP)', sp)
	EEex_Sprite_SetLocalInt(sp, 'GSQCMHP', 1)
end

local function protectNpc(sp)
	if not EEex_Sprite_GetLocalInt or not EEex_Sprite_SetLocalInt then return end
	if EEex_Sprite_GetLocalInt(sp, 'GSQCPRO') ~= 1 then
		EEex_Sprite_SetLocalInt(sp, 'GSQCPRO', 1)
		EEex_Sprite_SetLocalInt(sp, 'SQIMMUNE', 1)
		if EEex_GameObject_ApplyEffect then
			local function apply(t)
				t.sourceID, t.sourceTarget = sp.m_id, sp.m_id
				EEex_GameObject_ApplyEffect(sp, t)
			end
			apply({ effectID = 208, durationType = 9, effectAmount = 1 })
			apply({ effectID = 367, durationType = 9, dwFlags = 1 })
			for _, op in ipairs(GSQC_CAMP_IMMUNE_OPS) do
				apply({ effectID = 101, durationType = 9, dwFlags = op })
			end
		end
		if EEex_Action_ExecuteResponseStringOnAIBaseInstantly then
			EEex_Action_ExecuteResponseStringOnAIBaseInstantly('ChangeEnemyAlly(Myself,NEUTRAL)', sp)
		end
	end
	if EEex_Sprite_GetLocalInt(sp, 'GSQCMHP') ~= 1 then giveMinHp1(sp) end
end

local function present(area)
	local found = false
	for _, list in ipairs({ 'm_lVertSort', 'm_lVertSortBack' }) do
		EEex_Utility_IterateCPtrList(area[list], function(id)
			local o = EEex_GameObject_Get(id)
			if o and o.m_objectType == 49 then
				local sp = EEex_GameObject_CastUserType(o)
				local name = string.upper(sp.m_scriptName:get())
				if GSQC_CAMP_PEOPLE[name] then pcall(protectNpc, sp) end
				if name == C.RES then found = true end
			end
		end)
	end
	return found
end

SQCamp_Hooks = SQCamp_Hooks or {}
SQCamp_Hooks.gsqc = function()
	local area = EEex_Area_GetVisible()
	if not area or string.upper(area.m_resref:get()) ~= 'SQCAMP' then return end
	if present(area) then return end
	local now, key = Infinity_GetClockTicks(), EEex_UDToPtr(area)
	if SQCamp then
		if SQCamp.spawnArea ~= key or now - (SQCamp.spawnSince or now) < 3000 then return end
		if SQCamp.LeaderHere and not SQCamp.LeaderHere() then return end
	end
	if C.pending == key then return end
	C.pending = key
	if SQCamp and SQCamp_Create then
		SQCamp_Create(C.RES, C.SPOT[1], C.SPOT[2], C.SPOT[3])
	else
		local p = EEex_Sprite_GetInPortrait(0)
		if p then
			EEex_Action_ExecuteResponseStringOnAIBaseInstantly(
				string.format('CreateCreature("%s",[%d.%d],%d)', C.RES, C.SPOT[1], C.SPOT[2], C.SPOT[3]), p)
		end
	end
end

-- 若 SadoEE 的营地钩子包装（M_SQCAIN / M_SQPRST 的 SQCamp_WrapTick）在，直接用它；
-- 否则自己包一层 SQCamp_Tick（每 500ms 调 SQCamp_Hooks）。
local function wrapCampTick()
	if type(SQCamp_WrapTick) == 'function' then
		SQCamp_WrapTick()
		return
	end
	if C.tickWrapped or type(SQCamp_Tick) ~= 'function' then return end
	C.tickWrapped = true
	local orig = SQCamp_Tick
	SQCamp_Tick = function()
		local now = Infinity_GetClockTicks()
		if not C.hooksNext or now >= C.hooksNext then
			C.hooksNext = now + 500
			for _, f in pairs(SQCamp_Hooks) do pcall(f) end
		end
		return orig()
	end
end

-- 会话切换（读档 / 回主菜单）后残留页面清理：引擎不会清自定义菜单栈，
-- 残留的 GSQC_PAGE 会在新存档里继续盖着（而且关不掉）。销毁回调里只清纯 Lua 缓存，
-- 真正的 PopMenu 留到新会话初始化时做（那时界面栈是安全的）。
local function clearCache()
	C.sel = nil
	C.rows = {}
	qualCache = {}
	entryStrCache = {}
	for i = #gsqListRows, 1, -1 do gsqListRows[i] = nil end
	gsqListRow = 0
end

local function sweepStalePage()
	if onStack('GSQC_PAGE') then
		if PSXPG_Close then PSXPG_Close('GSQC_PAGE')
		else pcall(Infinity_PopMenu, 'GSQC_PAGE') end
	end
end

if not C.listenersAdded then
	C.listenersAdded = true
	if EEex_GameState_AddInitializedListener then
		EEex_GameState_AddInitializedListener(function()
			pcall(sweepStalePage)
			clearCache()
			pcall(wrapCampTick)
		end)
	end
	if EEex_GameState_AddDestroyedListener then
		EEex_GameState_AddDestroyedListener(function()
			clearCache()
		end)
	end
	if EEex_Menu_AddMainFileLoadedListener then
		EEex_Menu_AddMainFileLoadedListener(function() pcall(EEex_Menu_LoadFile, 'GSQC') end)
	end
	if EEex_Menu_AddAfterMainFileReloadedListener then
		EEex_Menu_AddAfterMainFileReloadedListener(function() pcall(EEex_Menu_LoadFile, 'GSQC') end)
	end
end
