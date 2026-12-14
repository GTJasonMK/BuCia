class_name StoryScripts
extends Object
## 从 BuCia 第一日台本迁过来的互动剧情。节点是线性 beats，菜单用 goto。


static func of(id: String) -> Dictionary:
	match id:
		"talk_telina":
			return _talk_telina()
		"drink_soup":
			return _drink_soup()
		"talk_haf":
			return _talk_haf()
		"talk_rolinda":
			return _talk_rolinda()
		"andrea_house":
			return _andrea_house()
		_:
			return {}


static func _talk_telina() -> Dictionary:
	if Game.has_flag(&"talked"):
		return _bundle("start", {
			"start": [_say("telina", "先进屋里。"), _flag("talked")],
		})
	return _bundle("start", {
		"start": [
			_say("telina", "你好，请问你是外来的吗？"),
			_say("tsibela", "我……"),
			_say("tsibela", "我不知道。"),
			_say("telina", "你看起来很...需要帮助，是遇到什么麻烦了吗？"),
			_say("tsibela", "我记不清了，我在郊外的地窖里醒来，什么都想不起来。"),
			_menu([
				{"text": "展示军牌", "to": "show_tag"},
				{"text": "不展示军牌", "to": "hide_tag"},
			]),
		],
		"show_tag": [
			_say("tsibela", "只有这个......上面写着茨贝拉，应该是我的名字。"),
			_goto("invite"),
		],
		"hide_tag": [
			_say("tsibela", "我叫茨贝拉。"),
			_goto("invite"),
		],
		"invite": [
			_say("telina", "社区很少有外来人，你大概是迷路了吧。这天气这么冷，你先跟我来暖和一下，喝点热水，有什么事我们慢慢说。"),
			_flag("talked"),
		],
	})


static func _drink_soup() -> Dictionary:
	if Game.has_flag(&"soup"):
		return _bundle("start", {
			"start": [_narr("汤是热的。外面入夜了。"), _flag("soup")],
		})
	return _bundle("start", {
		"start": [
			_narr("茨贝拉简单的洗了个澡，随后被邀请到餐桌边，便厚着脸皮开始大快朵颐。"),
			_narr("奶油蘑菇浓汤醇厚的香味顺着喉咙滑进胃里，像一团暖火缓缓化开。"),
			_say("tsibela", "呼……"),
			_say("tsibela", "（忽然觉得一切都没那么困难了。）"),
			_say("telina", "好喝吗，亲爱的？"),
			_say("tsibela", "唔嗯！"),
			_narr("嘴里还吞咽着面包，茨贝拉的模样属实有些滑稽。"),
			_say("telina", "好了好了，你不用激动的站起来。"),
			_say("telina", "现在感觉好一些了吗，亲爱的？刚刚你在雪地里的模样真是令人担忧。"),
			_say("tsibela", "完全好了，女士！"),
			_say("tsibela", "真不知道该怎么报答你，女士……"),
			_say("telina", "特丽娜。"),
			_say("tsibela", "啊，对，特丽娜小姐。"),
			_say("telina", "相逢本就是一种馈赠，何必在乎回报？"),
			_say("telina", "不过，我这里只有一张床。"),
			_say("telina", "如果你不想和我挤一张床的话，最好去社区办事处找罗琳达，她会给你安排新的住处。"),
			_menu([
				{"text": "其实挤一张床也可以", "to": "share_bed"},
				{"text": "好吧，请问办事处在哪", "to": "ask_office"},
				{"text": "谢谢，请问办事处在哪。", "to": "ask_office"},
			]),
		],
		"share_bed": [
			_say("telina", "床真的很小，我一个人也很容易不小心翻下去。"),
			_menu([
				{"text": "如果抱在一起就不会翻下床了", "to": "hug_bed"},
				{"text": "好吧，请问办事处在哪", "to": "ask_office"},
			]),
		],
		"hug_bed": [
			_say("telina", "可不要为难我了，请放心，社区有明确的条例，这种情况不会收你租金的。"),
			_say("tsibela", "好吧，请问办事处在哪"),
			_goto("ask_office"),
		],
		"ask_office": [
			_say("telina", "我带你去吧。正好我也有事。"),
			_narr("（茨贝拉下意识披上那件墨绿色的军大衣）"),
			_say("telina", "不，别穿这套，太显眼了，我这里有干净的衣服。"),
			_say("tsibela", "（不能穿军装吗？）"),
			_narr("特莉娜从衣柜里翻出好几件不成套的衣服，最后挑出两件交给茨贝拉。"),
			_say("telina", "走吧。"),
			_say("tsibela", "好。"),
			_flag("soup"),
		],
	})


static func _talk_haf() -> Dictionary:
	if Game.has_flag(&"met_haf"):
		return _bundle("start", {
			"start": [
				_say("hafu", "报修单里还有地方短路。胶皮焦了，我抓紧去看。"),
				_flag("met_haf"),
			],
		})
	return _bundle("start", {
		"start": [
			_narr("不知哪里传来一声怪叫，男人触电般从路灯底下跳起来。"),
			_say("tsibela", "嗯...不好意思先生，您没事吧？"),
			_say("hafu", "靠，我还以为是梯子滑了，吓我一跳。"),
			_say("telina", "咳咳。"),
			_say("hafu", "啊，不好意思特莉娜女士，我刚刚在修路灯，太专注了。"),
			_say("hafu", "您旁边这位是？"),
			_say("telina", "茨贝拉是新来的，别吓着她。"),
			_say("hafu", "……"),
			_say("telina", "茨贝拉，这位是哈夫，负责社区的电力系统。"),
			_narr("茨贝拉正要打招呼，哈夫却只是匆匆点了点头，眼神有些躲闪。"),
			_say("hafu", "我工作还差一点没做完，报修单里有个地方好像短路了，我抓紧过去看看。"),
			_say("telina", "小心点，时间不早了，明天再做也来得及。"),
			_say("hafu", "明天...还有明天的工作。"),
			_say("hafu", "很多线路虽然没破损，但胶皮多少也有焦化或者粘连，我会一根根把它们重新梳理好的。"),
			_say("telina", "好吧，那就辛苦你了。"),
			_narr("哈夫没有回头，匆匆离开了。"),
			_flag("met_haf"),
		],
	})


static func _talk_rolinda() -> Dictionary:
	if Game.has_flag(&"key"):
		return _bundle("start", {
			"start": [
				_say("rolinda", "空屋的钥匙你拿好。右边那间是你的。"),
				_flag("met_lorinda"),
			],
		})
	if not Game.has_flag(&"soup"):
		return _bundle("start", {
			"start": [
				_say("rolinda", "她是谁？"),
				_narr("罗琳达还在看你的衣服。"),
				_flag("met_lorinda"),
			],
		})
	return _bundle("start", {
		"start": [
			_say("telina", "罗琳达，我来啦~"),
			_narr("桌前的女人身着西装，金色的狼尾发甩在身后，此刻正伏于案前。"),
			_say("rolinda", "晚上好，娜娜，以及——"),
			_say("rolinda", "她是谁？"),
			_say("telina", "这位是茨贝拉，我看她在镇子附近徘徊，状况不是很好，就把她接进来了。"),
			_say("telina", "她失忆了，可能是创伤性的。我想先留她在这暂住，你安排一下呗。"),
			_say("rolinda", "（叹气）"),
			_say("telina", "诶呀好啦好啦，我的罗琳达，帮帮忙吧，我也不是空手来的。"),
			_say("telina", "你最爱吃的果仁蜂蜜蛋糕——我从市区回来时特意为你带的。"),
			_say("rolinda", "……"),
			_say("rolinda", "好吧，那我就加加班。"),
			_say("rolinda", "先喝口水吧，我们慢慢来。"),
			_menu([
				{"text": "（喝水）谢谢", "to": "record"},
				{"text": "谢谢，我还不渴", "to": "record"},
			]),
		],
		"record": [
			_say("rolinda", "让我记录一下……你是在哪醒来的？"),
			_say("tsibela", "一个地窖里，就在社区边上，大概五公里的位置。"),
			_say("rolinda", "你失忆了？那你现在还记得什么？"),
			_say("tsibela", "我以前应该是士兵，因为我醒来时身上是军装，还戴着个刻了名字的军牌……我的名字就是从军牌上知道的。"),
			_say("rolinda", "军牌？拿给我看看。"),
			_narr("她接过军牌，在灯光下细细查验着。过了一会，把军牌还给了我。"),
			_say("rolinda", "我可以给你安排暂住的地方。"),
			_say("rolinda", "特丽娜，社区还有空置的房子吗？必须要完全空着的。"),
			_say("telina", "我记得…安德莉亚门口那个房子是空的，水电都通，家具也有。"),
			_say("rolinda", "行，那我备案一下。"),
			_say("rolinda", "茨贝拉，你还记得你小时候的事吗？比如在哪里长大的？"),
			_say("tsibela", "......唔"),
			_say("tsibela", "可能是，旷野吧？"),
			_say("rolinda", "可能是家乡在战争被摧毁了所以应征入伍，有应激创伤。"),
			_say("telina", "走吧，我带你过去。"),
			_say("tsibela", "谢谢。"),
			_say("rolinda", "不用谢，这是我的工作，分内之事"),
			_flag("met_lorinda"),
			_flag("key"),
		],
	})


static func _andrea_house() -> Dictionary:
	if Game.has_flag(&"pursuit"):
		return _bundle("start", {
			"start": [_narr("安德莉娅把暖手炉留在门外。追出去。")],
		})
	return _bundle("start", {
		"start": [
			_narr("半小时后，屋子里的陈设变得井然有序。低沉的女声：“拿着，茨贝拉。”"),
			_say("tsibela", "谢谢……"),
			_say("tsibela", "等等，你是谁？你什么时候在这的！"),
			_say("tsibela", "你应该就是安德莉亚了吧，特丽娜提起过你。"),
			_say("andrea", "你…不认识我？"),
			_say("tsibela", "抱歉，我失忆了，我们以前认识吗？"),
			_say("andrea", "应该是我认错了，你长得很像我之前的战友。"),
			_say("andrea", "她没有你这么有礼貌，第一次见面就把我揍到泥巴里面。"),
			_say("tsibela", "你是从前线退下来的士兵吗？"),
			_say("andrea", "算是吧。"),
			_menu([
				{"text": "出示军服", "to": "show_coat"},
				{"text": "出示军牌", "to": "show_tag"},
			]),
		],
		"show_coat": [
			_say("tsibela", "你认识这套衣服吗，它是我醒来就穿在身上的，可是身份标识都被撕去了。"),
			_say("andrea", "只是很常见的通勤服，现在网购就能买到二手的。"),
			_goto("leave"),
		],
		"show_tag": [
			_say("tsibela", "这种军牌是你的队伍用的吗？上面划痕太重只有名字。"),
			_say("andrea", "我没有军牌，它遗失在前线了。"),
			_goto("leave"),
		],
		"leave": [
			_say("tsibela", "好吧…如果你想起什么，请务必告诉我。"),
			_say("andrea", "嗯，等我想起来再说。"),
			_narr("安德莉亚旋即推门离去。午夜，茨贝拉被严寒冻得瑟瑟发抖。"),
			_narr("吱的一声，门被打开。一丝光亮透进来。"),
			_say("tsibela", "特丽娜？"),
			_say("andrea", "……"),
			_say("tsibela", "安德莉亚，我就知道你最好了，不要走。"),
			_say("andrea", "呵。"),
			_narr("安德莉亚的冷笑并非毫无原因——茨贝拉正紧紧盯着她怀中的暖手炉。"),
			_say("andrea", "我家有采暖，要来吗？"),
			_say("tsibela", "你知道的，我一直都觉得你是天大的好人。"),
			_say("andrea", "我说，如果你再这样缩着，那我可就走了。"),
			_say("tsibela", "别，我马上穿衣服。等等我！"),
			_flag("pursuit"),
		],
	})


static func _bundle(start: String, nodes: Dictionary) -> Dictionary:
	return {"start": start, "nodes": nodes}


static func _say(who: String, text: String) -> Dictionary:
	return {"who": who, "text": text}


static func _narr(text: String) -> Dictionary:
	return {"who": "", "text": text}


static func _menu(options: Array) -> Dictionary:
	return {"kind": "menu", "options": options}


static func _flag(id: String) -> Dictionary:
	return {"kind": "flag", "id": id}


static func _goto(to: String) -> Dictionary:
	return {"kind": "goto", "to": to}
