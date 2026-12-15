extends RefCounted
## 修仙剧情库：4 章主线里程碑 + 4 位红颜仙缘故事（支持左右立绘对照与修仙抉择分支）

const STORIES := [
	{
		"id": "story_prologue",
		"title": "浮云残灯",
		"category": "主线",
		"bg": "bg_story_sect",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_story_elder",
		"lines": [
			{"side": "right", "speaker": "守山老祖", "text": "山门灵脉日渐枯竭，赤阳宗与血煞门虎视眈眈，浮云宗香火已到生死存亡之秋。"},
			{"side": "left", "speaker": "掌门", "text": "弟子既承掌门令印，自当率同门重开山门、收徒传道，绝不令祖师基业断绝于我手。"},
			{"side": "right", "speaker": "守山老祖", "text": "好志气。前山尚余几名忠心外门弟子与两卷残缺古阵，你欲以何道立宗破局？"}
		],
		"choices": [
			{
				"label": "以剑立宗 淬炼青锋破强敌 (灵石 +120 悟道点 +1)",
				"reward": {"stones": 120, "skill_points": 1, "dao_heart": 5}
			},
			{
				"label": "以丹养脉 广积灵草稳道基 (九叶灵草×2 修为 +60)",
				"reward": {"item_id": "spirit_herb", "item_cnt": 2, "qi": 60, "dao_heart": 5}
			}
		]
	},
	{
		"id": "story_vein",
		"title": "灵脉初开",
		"category": "主线",
		"bg": "bg_story_sect",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_story_elder",
		"lines": [
			{"side": "left", "speaker": "掌门", "text": "黑风岭妖狼已散，落霞灵脉泉眼重见天日，天地灵气较山门更胜三分。"},
			{"side": "right", "speaker": "守山老祖", "text": "此乃昔年祖师亲手点化的灵眼。若能以符阵锁住地气，日后宗门灵石与修为便有了源头活水。"},
			{"side": "left", "speaker": "掌门", "text": "弟子这就亲手布下护脉阵盘，让山门弟子轮番驻守吐纳。"}
		],
		"choices": [
			{
				"label": "聚灵归宗 充盈山门库藏 (灵石 +150 修为 +50)",
				"reward": {"stones": 150, "qi": 50}
			},
			{
				"label": "铭刻阵道 参悟地脉玄机 (悟道残页 +1 道心 +8)",
				"reward": {"dao_pages": 1, "dao_heart": 8}
			}
		]
	},
	{
		"id": "story_tower_intro",
		"title": "镇妖初鸣",
		"category": "主线",
		"bg": "bg_story_tower",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_story_elder",
		"lines": [
			{"side": "right", "speaker": "守山老祖", "text": "这座九层镇妖古塔自太古流传至今，每层皆有天道法则烙印，三层、六层与九层更有妖王坐镇。"},
			{"side": "left", "speaker": "掌门", "text": "塔内虽险，却藏有失传的悟道残页与同心玉佩，正是我宗弟子锤炼战阵的绝佳试炼。"},
			{"side": "right", "speaker": "守山老祖", "text": "切记量力而行，若遇险阻随时可携宝撤离，保住道心与弟子方能细水长流。"}
		],
		"choices": [
			{
				"label": "立誓破关 誓夺镇塔奇珍 (道心 +10 灵石 +100)",
				"reward": {"dao_heart": 10, "stones": 100}
			},
			{
				"label": "先备古符 以策万全前行 (悟道残页 +1 修为 +40)",
				"reward": {"dao_pages": 1, "qi": 40}
			}
		]
	},
	{
		"id": "story_rival",
		"title": "赤阳问剑",
		"category": "主线",
		"bg": "bg_story_sect",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_story_rival",
		"lines": [
			{"side": "right", "speaker": "赤阳少主", "text": "浮云宗不过是个没落山门，也敢染指落霞灵脉与上古剑冢？识相的便早早让出半壁山场。"},
			{"side": "left", "speaker": "掌门", "text": "天地灵脉有德者居之，赤阳宗恃强凌弱，莫非真当浮云山门无人不成？"},
			{"side": "right", "speaker": "赤阳少主", "text": "好一张利嘴！且看你这新晋掌门，在斗法台前能接得住我几道赤阳剑诀！"}
		],
		"choices": [
			{
				"label": "剑意凛然 誓与赤阳宗周旋到底 (声望 +5 道心 +10)",
				"reward": {"reputation": 5, "dao_heart": 10}
			},
			{
				"label": "敛息备战 暗中提升宗门底蕴 (修为 +90 灵石 +80)",
				"reward": {"qi": 90, "stones": 80}
			}
		]
	},
	{
		"id": "story_su_qingli",
		"title": "冷月孤剑",
		"category": "红颜",
		"beauty_id": "su_qingli",
		"bg": "bg_story_sect",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_su_qingli",
		"lines": [
			{"side": "right", "speaker": "苏清璃", "text": "夜色凉如水，你却还在演武台练剑。剑修最忌心浮气躁，你的剑意太急了。"},
			{"side": "left", "speaker": "掌门", "text": "强敌环伺，不得不争朝夕。倒是苏师妹这一式冷月横空，比三日前又精进了几分。"},
			{"side": "right", "speaker": "苏清璃", "text": "若不嫌弃，今后斗法由我为你压阵。剑锋所指，生死同行便是。"}
		],
		"choices": [
			{
				"label": "以剑相赠 许下同门护道之约 (苏清璃好感 +25 悟道点 +1)",
				"reward": {"beauty_id": "su_qingli", "affinity": 25, "skill_points": 1}
			},
			{
				"label": "月下对练 印证双剑合璧之法 (苏清璃好感 +20 修为 +80)",
				"reward": {"beauty_id": "su_qingli", "affinity": 20, "qi": 80}
			}
		]
	},
	{
		"id": "story_yun_zhi",
		"title": "青囊百草",
		"category": "红颜",
		"beauty_id": "yun_zhi",
		"bg": "bg_story_sect",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_yun_zhi",
		"lines": [
			{"side": "right", "speaker": "云芷", "text": "这几日药圃新育的九叶灵草长势极好，我按古方配了一炉回春丹，快趁温热收下吧。"},
			{"side": "left", "speaker": "掌门", "text": "宗门弟子征战伤损全赖云芷姑娘妙手回春，连炼丹阁的火候都比往日温润了许多。"},
			{"side": "right", "speaker": "云芷", "text": "只要你在前方守住山门，我便在后方替你护住每一位弟子的性命。"}
		],
		"choices": [
			{
				"label": "同采灵草 共研丹道玄机 (云芷好感 +25 九叶灵草×2)",
				"reward": {"beauty_id": "yun_zhi", "affinity": 25, "item_id": "spirit_herb", "item_cnt": 2}
			},
			{
				"label": "倾心相叙 温养疲惫道心 (云芷好感 +20 道心 +14)",
				"reward": {"beauty_id": "yun_zhi", "affinity": 20, "dao_heart": 14}
			}
		]
	},
	{
		"id": "story_lin_wanzhao",
		"title": "星盘推演",
		"category": "红颜",
		"beauty_id": "lin_wanzhao",
		"bg": "bg_story_tower",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_lin_wanzhao",
		"lines": [
			{"side": "right", "speaker": "林晚照", "text": "镇妖古塔第三层的星象阵眼已被你破开，周天星轨正与我手中罗盘共振。"},
			{"side": "left", "speaker": "掌门", "text": "天机阁阵道果真玄妙，若能融入我宗五大古阵，日后斗法灵力调度必将游刃有余。"},
			{"side": "right", "speaker": "林晚照", "text": "天机不可轻泄，却愿为你一人推演命盘。今后的漫漫仙途，请多指教了。"}
		],
		"choices": [
			{
				"label": "共参星阵 领悟周天灵脉变化 (林晚照好感 +25 悟道残页 +1)",
				"reward": {"beauty_id": "lin_wanzhao", "affinity": 25, "dao_pages": 1}
			},
			{
				"label": "静观星海 凝练自身神识修为 (林晚照好感 +20 修为 +100)",
				"reward": {"beauty_id": "lin_wanzhao", "affinity": 20, "qi": 100}
			}
		]
	},
	{
		"id": "story_bai_yaoyao",
		"title": "青丘旧梦",
		"category": "红颜",
		"beauty_id": "bai_yaoyao",
		"bg": "bg_story_tower",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_bai_yaoyao",
		"lines": [
			{"side": "right", "speaker": "白夭夭", "text": "哼，人族修士总是端着一副正经架子，倒是有趣得很。这枚同心玉佩，你可还认得？"},
			{"side": "left", "speaker": "掌门", "text": "青丘灵契岂敢忘怀。有夭夭姑娘的九尾真火相助，再凶戾的魔修妖阵也敢闯上一闯。"},
			{"side": "right", "speaker": "白夭夭", "text": "算你识相！从今往后，谁敢伤浮云宗一根毫毛，先问过我青丘狐火答不答应。"}
		],
		"choices": [
			{
				"label": "执手立契 永结青丘同心之好 (白夭夭好感 +25 灵石 +180)",
				"reward": {"beauty_id": "bai_yaoyao", "affinity": 25, "stones": 180}
			},
			{
				"label": "同淬狐火 精进战场爆发之力 (白夭夭好感 +20 悟道点 +1)",
				"reward": {"beauty_id": "bai_yaoyao", "affinity": 20, "skill_points": 1}
			}
		]
	},
	{
		"id": "story_meet_su_qingli",
		"title": "寒潭初遇剑仙",
		"category": "红颜相识",
		"beauty_meet_id": "su_qingli",
		"bg": "bg_story_sect",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_su_qingli",
		"lines": [
			{"side": "right", "speaker": "苏清璃", "text": "青云峰外魔雾渐浓，尔等浮云宗弟子倒还有几分剑骨气节。"},
			{"side": "left", "speaker": "掌门", "text": "原来是青云冷月剑仙驾临。浮云宗虽处微末，却绝不向妖邪低头。"},
			{"side": "right", "speaker": "苏清璃", "text": "既如此，待你宗门战力大成之际，备剑礼相邀，我自愿入浮云宗并肩御敌。"}
		],
		"choices": [
			{"label": "以礼相敬 铭记剑仙之约 (灵石 +80)", "reward": {"stones": 80, "dao_heart": 4}},
			{"label": "请教剑意 受益匪浅 (修为 +50)", "reward": {"qi": 50}}
		]
	},
	{
		"id": "story_bond_su_qingli",
		"title": "冷月同心大典",
		"category": "红颜同心",
		"beauty_bond_id": "su_qingli",
		"bg": "bg_story_sect",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_su_qingli_bonded",
		"lines": [
			{"side": "right", "speaker": "苏清璃", "text": "昔日只道剑道孤清，如今与你并肩听松看云，方知红尘亦有不负卿之道。"},
			{"side": "left", "speaker": "掌门", "text": "清璃换上这身凤钗仙袍，更胜九天明月。今日便以宗门古阵为证，永结同心。"}
		],
		"choices": [
			{"label": "执剑誓约 觉醒道侣盛装与共鸣 (苏清璃好感 +30 悟道点 +1)", "reward": {"beauty_id": "su_qingli", "affinity": 30, "skill_points": 1}}
		]
	},
	{
		"id": "story_meet_yun_zhi",
		"title": "百草谷初逢",
		"category": "红颜相识",
		"beauty_meet_id": "yun_zhi",
		"bg": "bg_story_sect",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_yun_zhi",
		"lines": [
			{"side": "right", "speaker": "云芷", "text": "山门弟子征战伤损频仍，单靠寻常金疮药可不够，需得山门丹火长明才行。"},
			{"side": "left", "speaker": "掌门", "text": "云芷姑娘丹道通神，我宗定当扩建炼丹阁、勤修丹道，再请姑娘入宗主持百草园。"}
		],
		"choices": [
			{"label": "获赠初见灵草 谢过圣女指点 (九叶灵草×1)", "reward": {"item_id": "spirit_herb", "item_cnt": 1}},
			{"label": "记下丹方要诀 稳固心神 (道心 +6)", "reward": {"dao_heart": 6}}
		]
	},
	{
		"id": "story_bond_yun_zhi",
		"title": "青莲同心誓",
		"category": "红颜同心",
		"beauty_bond_id": "yun_zhi",
		"bg": "bg_story_sect",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_yun_zhi_bonded",
		"lines": [
			{"side": "right", "speaker": "云芷", "text": "百草园的并蒂青莲今夜绽放了，换上这身霞帔，往后浮云宗便是我的家。"},
			{"side": "left", "speaker": "掌门", "text": "得妻如此，山门弟子皆有福泽。"}
		],
		"choices": [
			{"label": "同心共誓 觉醒圣女盛装 (云芷好感 +30 悟道残页 +1)", "reward": {"beauty_id": "yun_zhi", "affinity": 30, "dao_pages": 1}}
		]
	},
	{
		"id": "story_meet_lin_wanzhao",
		"title": "古塔星象初会",
		"category": "红颜相识",
		"beauty_meet_id": "lin_wanzhao",
		"bg": "bg_story_tower",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_lin_wanzhao",
		"lines": [
			{"side": "right", "speaker": "林晚照", "text": "镇妖古塔星轨紊乱，非破至第四层不可重定天机罗盘。你若能破塔而出，我便随你入宗。"},
			{"side": "left", "speaker": "掌门", "text": "一言为定，待我破开四层妖阵再来迎请姑娘。"}
		],
		"choices": [
			{"label": "领受星盘指引 (灵石 +90)", "reward": {"stones": 90}},
			{"label": "参悟阵纹奥秘 (修为 +55)", "reward": {"qi": 55}}
		]
	},
	{
		"id": "story_bond_lin_wanzhao",
		"title": "星河共命盘",
		"category": "红颜同心",
		"beauty_bond_id": "lin_wanzhao",
		"bg": "bg_story_tower",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_lin_wanzhao_bonded",
		"lines": [
			{"side": "right", "speaker": "林晚照", "text": "星盘推演千万遍，原来命定之人就在浮云山巅。这身星冠华服，只为你一人而着。"},
			{"side": "left", "speaker": "掌门", "text": "星河为证，共赴长生大道。"}
		],
		"choices": [
			{"label": "星辉同心 觉醒星冠盛装 (林晚照好感 +30 悟道残页 +1)", "reward": {"beauty_id": "lin_wanzhao", "affinity": 30, "dao_pages": 1}}
		]
	},
	{
		"id": "story_meet_bai_yaoyao",
		"title": "青丘迷雾逢狐",
		"category": "红颜相识",
		"beauty_meet_id": "bai_yaoyao",
		"bg": "bg_story_tower",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_bai_yaoyao",
		"lines": [
			{"side": "right", "speaker": "白夭夭", "text": "小道长修为还浅，可别急着招惹青丘灵契呀。等你筑基有成、集齐三枚同心玉佩再来找我吧！"},
			{"side": "left", "speaker": "掌门", "text": "定不负姑娘之约。"}
		],
		"choices": [
			{"label": "收下青丘小礼 (灵石 +100)", "reward": {"stones": 100}},
			{"label": "稳守灵台清明 (道心 +8)", "reward": {"dao_heart": 8}}
		]
	},
	{
		"id": "story_bond_bai_yaoyao",
		"title": "红莲九尾誓",
		"category": "红颜同心",
		"beauty_bond_id": "bai_yaoyao",
		"bg": "bg_story_tower",
		"left_portrait": "portrait_male",
		"right_portrait": "portrait_bai_yaoyao_bonded",
		"lines": [
			{"side": "right", "speaker": "白夭夭", "text": "九尾盛装穿起来可真费神，不过看在你这么有诚意的份上，以后本姑娘可就赖在浮云宗不走啦！"},
			{"side": "left", "speaker": "掌门", "text": "求之不得，有夭夭同行，何惧九霄风波。"}
		],
		"choices": [
			{"label": "永结青丘同心 觉醒九尾盛装 (白夭夭好感 +30 悟道点 +1)", "reward": {"beauty_id": "bai_yaoyao", "affinity": 30, "skill_points": 1}}
		]
	}
]

static func get_story(story_id: String) -> Dictionary:
	for s in STORIES:
		if str(s.id) == story_id:
			return s
	return STORIES[0]
