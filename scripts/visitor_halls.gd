extends RefCounted

# Clockwise from Siracusa. The image paths keep unvisited halls out of VRAM.
# Lights use the same 1280 x 720 coordinates as the operator halls.
const D=preload("res://scripts/data.gd")
const ROOMS={
	"higashi": {
		"title":"东", "guide":["前往","东",""],
		"path":"res://art/menu/cabin_higashi.png",
		"operators":{D.SAGA:Vector2(386,355),D.HARUKA:Vector2(868,362),D.MIZUKI:Vector2(441,642)},
		"lights":[
			[Vector2(277,77),47,"ffbb57",0.18], [Vector2(507,112),35,"ffd486",0.18],
			[Vector2(776,112),35,"ffd486",0.18], [Vector2(467,208),26,"ffd486",0.18],
			[Vector2(291,120),70,"f5fac8",0.1], [Vector2(1088,96),21,"93fcff",0.18],
			[Vector2(80,539),25,"ffd486",0.18], [Vector2(1232,659),25,"ffd486",0.18]
		]
	},
	"ursus": {
		"title":"乌萨斯", "guide":["前往","乌萨斯",""],
		"path":"res://art/menu/cabin_ursus.png",
		"operators":{
			D.TALULAH:Vector2(256,332),D.TOSKA:Vector2(425,395),D.HELLAGUR:Vector2(757,447),
			D.DOMINION:Vector2(506,632),D.VIY:Vector2(885,627)
		},
		"lights":[
			[Vector2(232,96),46,"ffd486",0.18], [Vector2(389,93),40,"ffd486",0.18],
			[Vector2(413,205),28,"ff8932",0.28], [Vector2(501,101),22,"ffd486",0.18],
			[Vector2(776,101),22,"ffd486",0.18], [Vector2(909,96),45,"ffd486",0.18],
			[Vector2(1053,93),40,"ffd486",0.18], [Vector2(1253,440),25,"ffd486",0.18]
		]
	},
	"ursus_students": {
		"title":"乌萨斯-学生自治团", "guide":["前往","乌萨斯","学生","自治团"],
		"path":"res://art/menu/cabin_ursus_students.png",
		"operators":{D.ZIMA:Vector2(357,345),D.ROSA:Vector2(849,455)},
		"lights":[
			[Vector2(152,112),24,"ffd486",0.18], [Vector2(267,197),35,"ff7d25",0.3],
			[Vector2(405,141),39,"d9edff",0.18], [Vector2(504,112),24,"ffd486",0.18],
			[Vector2(776,112),24,"ffd486",0.18], [Vector2(640,48),44,"ffd486",0.18],
			[Vector2(907,85),29,"ffd486",0.18], [Vector2(101,592),23,"ffd486",0.18]
		]
	},
	"iberia": {
		"title":"伊比利亚", "guide":["前往","伊比","利亚"], "bright":true,
		"path":"res://art/menu/cabin_iberia.png",
		"operators":{
			D.LODESTAR:Vector2(327,352), D.IRENE:Vector2(848,363),
			D.LUMEN:Vector2(419,618), D.THORNS:Vector2(666,614)
		},
		"lights":[
			[Vector2(48,152),24,"ffd486",0.18], [Vector2(205,45),24,"aaddff",0.18],
			[Vector2(323,77),54,"fff9d3",0.18], [Vector2(432,45),24,"aaddff",0.18],
			[Vector2(504,120),24,"83f6ff",0.18], [Vector2(776,120),24,"83f6ff",0.18],
			[Vector2(965,141),81,"d3f6ff",0.12], [Vector2(1253,483),20,"ffd486",0.18]
		]
	},
	"kazimierz": {
		"title":"卡西米尔", "guide":["前往","卡西","米尔"],
		"path":"res://art/menu/cabin_kazimierz.png",
		"operators":{
			D.MLYNAR:Vector2(294,329), D.NEARL:Vector2(835,330), D.BLEMISHINE:Vector2(982,325),
			D.FLAMETAIL:Vector2(344,610), D.FARTOOTH:Vector2(505,617)
		},
		"lights":[
			[Vector2(157,179),19,"ffa648",0.18], [Vector2(309,56),44,"effaff",0.18],
			[Vector2(504,96),26,"ffd486",0.18], [Vector2(776,96),26,"ffd486",0.18],
			[Vector2(915,56),44,"effaff",0.18], [Vector2(1080,136),33,"ffd486",0.18],
			[Vector2(99,496),29,"ffd486",0.18]
		]
	},
	"columbia": {
		"title":"哥伦比亚", "guide":["前往","哥伦","比亚"],
		"path":"res://art/menu/cabin_columbia.png", "operators":{},
		"lights":[
			[Vector2(213,96),28,"ffd486",0.18], [Vector2(304,96),30,"ffd486",0.18],
			[Vector2(379,96),27,"ffd486",0.18], [Vector2(501,96),24,"ffd486",0.18],
			[Vector2(776,96),24,"ffd486",0.18], [Vector2(840,96),29,"ffd486",0.18],
			[Vector2(947,96),29,"ffd486",0.18], [Vector2(1056,96),29,"ffd486",0.18],
			[Vector2(1205,480),24,"ffd486",0.18]
		]
	},
	"karlan": {
		"title":"喀兰贸易", "guide":["前往","喀兰","贸易"],
		"path":"res://art/menu/cabin_karlan.png", "operators":{},
		"lights":[
			[Vector2(301,77),44,"dceaff",0.18], [Vector2(427,149),40,"62faff",0.18],
			[Vector2(640,24),45,"53ecff",0.18], [Vector2(504,96),26,"ffd486",0.18],
			[Vector2(776,96),26,"ffd486",0.18], [Vector2(965,163),34,"69e8ff",0.18],
			[Vector2(1083,168),27,"91edff",0.18], [Vector2(80,603),20,"ffd486",0.18]
		]
	},
	"tara": {
		"title":"塔拉", "guide":["前往","塔拉",""], "bright":true,
		"path":"res://art/menu/cabin_tara.png", "operators":{},
		"lights":[
			[Vector2(251,107),50,"ffd486",0.18], [Vector2(397,147),51,"ffe8aa",0.18],
			[Vector2(504,107),26,"ffd486",0.18], [Vector2(776,107),26,"ffd486",0.18],
			[Vector2(1029,192),32,"ff7e15",0.32], [Vector2(1128,112),29,"ffd486",0.18],
			[Vector2(1245,501),25,"ffd486",0.18]
		]
	},
	"babel": {
		"title":"巴别塔", "guide":["前往","巴别塔",""],
		"path":"res://art/menu/cabin_babel.png", "operators":{},
		"lights":[
			[Vector2(323,80),48,"fff2bd",0.18], [Vector2(307,141),63,"ff856d",0.12],
			[Vector2(467,160),21,"ffd486",0.18], [Vector2(504,96),23,"ffd486",0.18],
			[Vector2(776,96),23,"ffd486",0.18], [Vector2(837,165),20,"ffd486",0.18],
			[Vector2(979,80),50,"fff2bd",0.18], [Vector2(1253,485),21,"ffd486",0.18]
		]
	},
	"laterano": {
		"title":"拉特兰", "guide":["前往","拉特兰",""],
		"path":"res://art/menu/cabin_laterano.png", "operators":{},
		"lights":[
			[Vector2(277,120),36,"ffd486",0.18], [Vector2(317,72),58,"fffbd7",0.18],
			[Vector2(501,96),22,"ffd486",0.18], [Vector2(640,43),52,"ffd486",0.18],
			[Vector2(779,96),22,"ffd486",0.18], [Vector2(979,80),64,"fffbdc",0.18],
			[Vector2(933,187),33,"a4fff4",0.18], [Vector2(51,360),30,"ffd486",0.18]
		]
	},
	"glasgow": {
		"title":"格拉斯哥帮", "guide":["前往","格拉","斯哥帮"],
		"path":"res://art/menu/cabin_glasgow.png", "operators":{},
		"lights":[
			[Vector2(200,77),40,"ffd486",0.18], [Vector2(304,77),37,"ffd486",0.18],
			[Vector2(405,77),38,"ffd486",0.18], [Vector2(504,99),23,"ffd486",0.18],
			[Vector2(776,99),23,"ffd486",0.18], [Vector2(885,77),41,"ffd486",0.18],
			[Vector2(973,77),41,"ffd486",0.18], [Vector2(1083,77),41,"ffd486",0.18],
			[Vector2(1227,315),23,"ffd486",0.18]
		]
	},
	"hunters": {
		"title":"深海猎人", "guide":["前往","深海","猎人"],
		"path":"res://art/menu/cabin_hunters.png", "operators":{},
		"lights":[
			[Vector2(208,77),30,"97e9ff",0.18], [Vector2(299,77),38,"97e9ff",0.18],
			[Vector2(272,157),34,"41dfff",0.18], [Vector2(368,184),29,"41dfff",0.18],
			[Vector2(640,37),48,"adfbff",0.18], [Vector2(893,77),40,"99f1ff",0.18],
			[Vector2(1059,125),28,"6cedff",0.18], [Vector2(1125,155),22,"71cfff",0.18],
			[Vector2(91,603),23,"8aeaff",0.18]
		]
	},
	"minos": {
		"title":"米诺斯", "guide":["前往","米诺斯",""], "bright":true,
		"path":"res://art/menu/cabin_minos.png", "operators":{},
		"lights":[
			[Vector2(195,120),50,"fff2bc",0.18], [Vector2(296,69),32,"ffd486",0.18],
			[Vector2(504,107),23,"ffd486",0.18], [Vector2(640,64),38,"ffd486",0.18],
			[Vector2(776,107),23,"ffd486",0.18], [Vector2(971,101),69,"fff4ce",0.18],
			[Vector2(1203,480),22,"ffd486",0.18]
		]
	},
	"victoria": {
		"title":"维多利亚", "guide":["前往","维多","利亚"],
		"path":"res://art/menu/cabin_victoria.png", "operators":{},
		"lights":[
			[Vector2(232,99),22,"ffd486",0.18], [Vector2(323,125),55,"ff8d44",0.18],
			[Vector2(504,104),27,"ffd486",0.18], [Vector2(776,104),27,"ffd486",0.18],
			[Vector2(880,101),27,"ffd486",0.18], [Vector2(1021,152),44,"ffb53c",0.18],
			[Vector2(1219,360),30,"ffd486",0.18], [Vector2(640,43),49,"ffd486",0.18]
		]
	},
	"leithanien": {
		"title":"莱塔尼亚", "guide":["前往","莱塔","尼亚"],
		"path":"res://art/menu/cabin_leithanien.png", "operators":{},
		"lights":[
			[Vector2(192,77),26,"ff875e",0.18], [Vector2(365,107),39,"ffd486",0.18],
			[Vector2(504,99),20,"ff3344",0.18], [Vector2(776,99),20,"ff3344",0.18],
			[Vector2(915,107),41,"ffd486",0.18], [Vector2(1003,173),22,"ffa846",0.18],
			[Vector2(99,416),28,"ffd486",0.18]
		]
	},
	"rhine": {
		"title":"莱茵生命", "guide":["前往","莱茵","生命"], "bright":true,
		"path":"res://art/menu/cabin_rhine.png", "operators":{},
		"lights":[
			[Vector2(64,160),23,"74efff",0.18], [Vector2(304,77),56,"fff7df",0.18],
			[Vector2(189,179),23,"61f7ed",0.18], [Vector2(501,99),21,"ff9b21",0.18],
			[Vector2(776,99),21,"ff9b21",0.18], [Vector2(893,157),28,"baffdb",0.18],
			[Vector2(1083,117),46,"ffae42",0.18], [Vector2(1227,157),21,"78edff",0.18]
		]
	},
	"sargon": {
		"title":"萨尔贡", "guide":["前往","萨尔贡",""], "bright":true,
		"path":"res://art/menu/cabin_sargon.png", "operators":{},
		"lights":[
			[Vector2(221,91),36,"ffd486",0.18], [Vector2(312,91),36,"ffd486",0.18],
			[Vector2(421,184),29,"ff6823",0.28], [Vector2(504,99),22,"ffd486",0.18],
			[Vector2(776,99),22,"ffd486",0.18], [Vector2(976,93),41,"ffd486",0.18],
			[Vector2(1064,136),60,"d5ff8e",0.1], [Vector2(53,312),28,"ffd486",0.18]
		]
	},
	"sami": {
		"title":"萨米", "guide":["前往","萨米",""],
		"path":"res://art/menu/cabin_sami.png", "operators":{},
		"lights":[
			[Vector2(189,69),30,"ffd486",0.18], [Vector2(323,69),28,"ffd486",0.18],
			[Vector2(432,69),29,"ffd486",0.18], [Vector2(504,104),23,"ffd486",0.18],
			[Vector2(776,104),23,"ffd486",0.18], [Vector2(904,181),48,"ff8b29",0.29],
			[Vector2(976,69),30,"ffd486",0.18], [Vector2(1077,69),31,"ffd486",0.18],
			[Vector2(96,587),21,"ffd486",0.18]
		]
	},
	"kjerag": {
		"title":"谢拉格", "guide":["前往","谢拉格",""],
		"path":"res://art/menu/cabin_kjerag.png", "operators":{},
		"lights":[
			[Vector2(187,93),25,"ffd486",0.18], [Vector2(323,187),42,"ffac33",0.27],
			[Vector2(400,131),56,"b2deff",0.18], [Vector2(504,104),30,"ffd486",0.18],
			[Vector2(776,104),30,"ffd486",0.18], [Vector2(901,125),42,"b2deff",0.18],
			[Vector2(1141,160),22,"ffd486",0.18], [Vector2(1237,496),24,"ffd486",0.18]
		]
	},
	"aegir": {
		"title":"阿戈尔", "guide":["前往","阿戈尔",""],
		"path":"res://art/menu/cabin_aegir.png", "operators":{},
		"lights":[
			[Vector2(48,45),24,"79ecff",0.18], [Vector2(323,125),47,"57ccff",0.18],
			[Vector2(501,101),26,"40dfff",0.18], [Vector2(640,69),45,"c9ffff",0.18],
			[Vector2(773,101),26,"40dfff",0.18], [Vector2(1019,115),24,"86eeff",0.18],
			[Vector2(93,573),30,"68dfff",0.18], [Vector2(1235,528),25,"6ceeff",0.18]
		]
	},
	"rimbilliton": {
		"title":"雷姆必拓", "guide":["前往","雷姆","必拓"], "bright":true,
		"path":"res://art/menu/cabin_rimbilliton.png", "operators":{},
		"lights":[
			[Vector2(157,141),28,"ffd486",0.18], [Vector2(251,189),24,"ff8027",0.26],
			[Vector2(363,123),51,"ffd486",0.18], [Vector2(504,104),28,"ffd486",0.18],
			[Vector2(776,104),28,"ffd486",0.18], [Vector2(949,125),51,"ffd486",0.18],
			[Vector2(1061,147),27,"ffd486",0.18], [Vector2(1211,400),22,"ffd486",0.18]
		]
	},
	"blacksteel": {
		"title":"黑钢国际", "guide":["前往","黑钢","国际"],
		"path":"res://art/menu/cabin_blacksteel.png", "operators":{},
		"lights":[
			[Vector2(203,77),33,"fffcea",0.18], [Vector2(304,77),40,"e2efff",0.18],
			[Vector2(408,77),30,"d2eaff",0.18], [Vector2(504,96),23,"ffae20",0.18],
			[Vector2(776,96),23,"ffae20",0.18], [Vector2(864,157),25,"9de2ff",0.18],
			[Vector2(963,77),39,"e3efff",0.18], [Vector2(1080,77),35,"ffffff",0.18],
			[Vector2(1259,485),18,"ffd486",0.18]
		]
	}
}
