extends RefCounted

const BRIDGE := {
	"name": "溪谷栈桥", "terrain": "翡翠河谷 · 木桥", "cash": 200, "interval": 1.05, "length": 18,
	"route": [Vector2(48,270), Vector2(265,270), Vector2(265,121), Vector2(570,121),
		Vector2(570,258), Vector2(914,258)],
	"slots": [Vector2(122,202), Vector2(216,205), Vector2(332,207), Vector2(359,67),
		Vector2(550,62), Vector2(627,191), Vector2(739,325), Vector2(846,189)],
	"waves": [[5,3,2,0], [6,3,2,0], [6,3,2,1], [6,4,2,1], [5,4,3,2],
		[6,4,3,2], [5,4,4,3], [5,5,4,3], [5,5,4,4]],
}

const MIST := {
	"name": "雾谷回廊", "terrain": "青雾水潭 · 石阶", "cash": 210, "interval": 0.90, "length": 17,
	"route": [Vector2(44,310), Vector2(226,310), Vector2(226,196), Vector2(530,196),
		Vector2(530,315), Vector2(899,315)],
	"slots": [Vector2(114,253), Vector2(166,206), Vector2(287,269), Vector2(394,136),
		Vector2(464,254), Vector2(591,267), Vector2(738,374), Vector2(850,246)],
	"waves": [[5,3,2,2,0], [6,3,2,2,0], [6,3,2,2,1], [5,3,3,2,2], [5,4,3,2,2],
		[5,4,3,3,2], [5,4,3,3,3], [5,4,4,3,3], [4,5,4,3,4], [4,5,4,4,4]],
}

const MOON := {
	"name": "月下蕉仓", "terrain": "月潭坡地 · 蕉仓", "cash": 220, "interval": 0.80, "length": 16,
	"route": [Vector2(48,266), Vector2(349,266), Vector2(349,171), Vector2(697,171),
		Vector2(697,244), Vector2(904,244)],
	"slots": [Vector2(114,195), Vector2(255,204), Vector2(284,321), Vector2(408,228),
		Vector2(501,112), Vector2(605,232), Vector2(762,312), Vector2(853,179)],
	"waves": [[5,3,3,2,1], [5,3,3,2,2], [5,4,3,2,2], [6,4,3,2,2], [5,4,3,3,3],
		[5,4,4,3,3], [5,4,4,3,4], [5,5,4,3,4], [5,5,4,4,4], [5,5,4,4,4,1]],
}
