extends RefCounted

const BRIDGE := {
	"name": "溪谷栈桥", "terrain": "双桥折返", "cash": 200, "interval": 1.05,
	"route": [Vector2(59,228), Vector2(233,226), Vector2(322,146), Vector2(648,150),
		Vector2(733,191), Vector2(755,262), Vector2(685,351), Vector2(342,356),
		Vector2(239,401), Vector2(83,398)],
	"slots": [Vector2(122,202), Vector2(216,205), Vector2(332,207), Vector2(359,67),
		Vector2(550,62), Vector2(627,191), Vector2(739,325), Vector2(846,189)],
	"waves": [[5,3,2,0], [6,3,2,0], [6,3,2,1], [6,4,2,1], [5,4,3,2],
		[6,4,3,2], [5,4,4,3], [5,5,4,3], [5,5,4,4]],
}

const MIST := {
	"name": "雾谷回廊", "terrain": "环潭回廊", "cash": 210, "interval": 0.90,
	"route": [Vector2(59,247), Vector2(201,271), Vector2(305,375), Vector2(493,399),
		Vector2(698,386), Vector2(841,343), Vector2(881,262), Vector2(875,176),
		Vector2(808,123), Vector2(634,121), Vector2(503,153), Vector2(353,225), Vector2(296,223)],
	"slots": [Vector2(114,253), Vector2(166,206), Vector2(287,269), Vector2(394,136),
		Vector2(464,254), Vector2(591,267), Vector2(738,374), Vector2(850,246)],
	"waves": [[5,3,2,2,0], [6,3,2,2,0], [6,3,2,2,1], [5,3,3,2,2], [5,4,3,2,2],
		[5,4,3,3,2], [5,4,3,3,3], [5,4,4,3,3], [4,5,4,3,4], [4,5,4,4,4]],
}

const MOON := {
	"name": "月下蕉仓", "terrain": "月潭连环急弯", "cash": 220, "interval": 0.80,
	"route": [Vector2(59,157), Vector2(228,154), Vector2(317,223), Vector2(506,222),
		Vector2(532,147), Vector2(655,132), Vector2(716,186), Vector2(663,271),
		Vector2(513,319), Vector2(540,379), Vector2(710,367), Vector2(902,296)],
	"slots": [Vector2(114,195), Vector2(255,204), Vector2(284,321), Vector2(408,228),
		Vector2(501,112), Vector2(605,232), Vector2(762,312), Vector2(853,179)],
	"waves": [[5,3,3,2,1], [5,3,3,2,2], [5,4,3,2,2], [6,4,3,2,2], [5,4,3,3,3],
		[5,4,4,3,3], [5,4,4,3,4], [5,5,4,3,4], [5,5,4,4,4], [5,5,4,4,4,1]],
}
