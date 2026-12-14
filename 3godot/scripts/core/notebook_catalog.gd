class_name NotebookCatalog
extends Object
## 这一夜的 LORE 只认本次存档的旗帜。


static func evidence() -> Array[Dictionary]:
	return [
		_piece("dogtag", "军牌", "上面写着茨贝拉。", Game.has_flag(&"dogtag")),
		_piece("shovel", "短柄铲", "木头挡路的时候用它。", Game.has_flag(&"shovel")),
		_piece("key", "空屋钥匙", "右边那间是你的。", Game.has_flag(&"key")),
		_piece("map", "地图碎片", "只揭开了这一带。", Game.has_flag(&"map_outer")),
	]


static func people() -> Array[Dictionary]:
	return [
		_piece("telina", "特莉娜", "要你先进屋。军装太显眼。", Game.has_flag(&"talked")),
		_piece("haf", "哈夫", "从梯子上弹开，说胶皮焦了。", Game.has_flag(&"met_haf")),
		_piece("lorinda", "罗琳达", "在办事处看过你的衣服。", Game.has_flag(&"met_lorinda")),
		_piece("andrea", "安德莉娅", "把暖手炉留在门外。", Game.has_flag(&"pursuit")),
	]


static func records() -> Array[Dictionary]:
	var lines: Array[Dictionary] = [{"name": "这一夜", "text": objective(), "have": true}]
	if Game.has_flag(&"talked"):
		lines.append({"name": "门廊", "text": "特莉娜要你先进屋。", "have": true})
	if Game.has_flag(&"soup"):
		lines.append({"name": "壁炉", "text": "汤是热的。军大衣留在衣架上。", "have": true})
	if Game.has_flag(&"key"):
		lines.append({"name": "办事处", "text": "空屋的钥匙到了。", "have": true})
	if Game.has_flag(&"pursuit"):
		lines.append({"name": "门外", "text": "安德莉娅把暖手炉留在门外。", "have": true})
	return lines


static func memory() -> Array[Dictionary]:
	return [
		_piece("shovel", "短柄铲", "按 Q 和小刀互换。", Game.has_flag(&"shovel")),
		_piece("dash", "求生的一扑", "按空格。缺口大约这么宽。", Game.has_flag(&"chapter") or Game.has_ability(&"dash")),
		{"name": "屋顶落点", "text": "高处还差一截。", "have": false},
	]


static func objective() -> String:
	if not Game.has_flag(&"cellar_open") and not Game.has_flag(&"talked"):
		return "离开地窖。"
	if not Game.has_flag(&"talked"):
		return "朝远处的轮廓走。"
	if not Game.has_flag(&"soup"):
		return "跟着特莉娜。"
	if not Game.has_flag(&"key"):
		return "去办事处。"
	if not Game.has_flag(&"pursuit"):
		return "到空屋。"
	return "追上暖手炉。"


static func lore() -> Array[Dictionary]:
	return [
		_piece(
			"prologue",
			"伪书 · 陷阱与迷雾",
			"本故事所发生的一切都是幻想剧。\n雪落在没有名字的镇外，像有人把一页旧纸揉皱，又轻轻摊开。"
			,
			true
		),
		_piece(
			"wake",
			"霉湿的地窖",
			"石壁渗着水，霉和湿土的气味压在喉咙里。\n她醒在拆除过重装的身体里，只记得军牌上被划花的名字。"
			,
			Game.has_flag(&"chapter") or Game.has_flag(&"dogtag")
		),
		_piece(
			"snow",
			"荒芜里的安心",
			"灰白的荒野没有门，只有远处一个快要化进雾里的轮廓。\n风割着脸，她反而觉得安心，像是生来就属于荒芜。"
			,
			Game.has_flag(&"cellar_open") or Game.has_flag(&"talked")
		),
		_piece(
			"soup",
			"相逢本就是一种馈赠",
			"壁炉把屋子烘得很小，奶油蘑菇汤和面包让手指重新有了知觉。\n特莉娜说，相逢本就是一种馈赠，何必在乎回报。"
			,
			Game.has_flag(&"soup")
		),
		_piece(
			"lorinda",
			"被看过的军牌",
			"罗琳达接过军牌，看了很久，像是确定了什么。\n她没有解释，只把牌子还回来，说可以安排住处。"
			,
			Game.has_flag(&"met_lorinda")
		),
		_piece(
			"pursuit",
			"门外的暖手炉",
			"午夜里冷得骂出声，敲门的是安德莉娅和一只暖手炉。\n她说，真是一点也不像她，还是把人领回了家。"
			,
			Game.has_flag(&"pursuit")
		),
		_piece(
			"night_name",
			"这一夜叫做相逢",
			"旧吉他在墙角，暖炉轻轻响。她说我们可能几天内就会死，又改口说是玩笑。\n可她说，确实有什么在盯着这里。"
			,
			Game.has_flag(&"pursuit") and Game.has_flag(&"soup")
		),
	]


static func _piece(id: String, title: String, text: String, have: bool) -> Dictionary:
	return {"id": id, "name": title, "text": text, "have": have}
