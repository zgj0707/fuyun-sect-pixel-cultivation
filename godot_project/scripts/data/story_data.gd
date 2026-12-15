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
	}
]

static func get_story(story_id: String) -> Dictionary:
	for s in STORIES:
		if str(s.id) == story_id:
			return s
	return STORIES[0]
