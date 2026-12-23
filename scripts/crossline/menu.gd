extends RefCounted
## The terminal retains the operator, difficulty and active tab while this menu is open.
const NO_HIT=-1
const MEDALS=0
const DECK=1
const PLAY=2
const BACK=3
const CODEX=4
const RECORDS=5
const SETTINGS=6
const ROW=10
# Left, right, up, down. From Start, Up goes directly to the tool strip.
const NEIGHBORS=[
	[MEDALS,PLAY,CODEX,DECK], [DECK,BACK,MEDALS,MEDALS],
	[DECK,PLAY,RECORDS,BACK], [DECK,BACK,PLAY,SETTINGS],
	[MEDALS,RECORDS,BACK,PLAY], [CODEX,SETTINGS,BACK,PLAY], [RECORDS,CODEX,BACK,PLAY]
]
const BUTTONS=[
	Rect2(38,187,256,98),Rect2(38,326,256,294),
	Rect2(886,394,352,98),Rect2(886,522,352,98),
	Rect2(886,78,136,52),Rect2(1030,78,100,52),Rect2(1138,78,100,52)
]
const LABELS=[
	["成就","Achievements"],["构筑卡组","Deck Builder"],
	["开始游戏","Start Duel"],["返回","Back"],
	["规则图鉴"],["战绩"],["设置"]
]
const RETURN=Rect2(38,34,137,56)
const Results=preload("res://scripts/crossline/records_view.gd")
var codex=preload("res://scripts/crossline/codex.gd").new()
var settings=preload("res://scripts/crossline/quick_settings.gd").new()
var art=preload("res://scripts/crossline/screen.gd").new()
var intro=preload("res://scripts/crossline/impact.gd").new()
var records=preload("res://scripts/crossline/achievements.gd").new()
var builder=preload("res://scripts/crossline/builder.gd").new()
var setup=preload("res://scripts/crossline/match_setup.gd").new()
var battle=preload("res://scripts/crossline/battle.gd").new()
var record_page=0
var deck_from_setup=false
var deck_mode=""
var page="intro"
var elapsed=0.0
var clock=0.0
var focus=PLAY
var keyboard_focus=false

var selected=0
var card_body:Font
var card_bold:Font

func highlight(g,fallback):
	return fallback if keyboard_focus else g.terminal.hover

func enter(g):
	keyboard_focus=false
	page="intro"
	elapsed=0.0
	clock=0.0
	focus=PLAY
	selected=0
	deck_from_setup=false
	intro.prepare()
	if not records.ready:records.read(records.FILE if g.pref_enabled else "")
	g.transition("crossline")

func change(g,next):
	if page=="setup" and next!="setup":
		setup.close_address()
		if next!="duel":battle.net.stop()
	if page!=next and page in ["deck_editor","codex"] and library().search!=null:library().close_search()
	page=next
	# All card pages share one game state, including the match table.
	g.sync_music()
	g.terminal.reset_pointer()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func library():
	return codex if page=="codex" else builder

func book_for(g):
	var book=builder.book
	if not book.ready:book.read(book.FILE if g.pref_enabled else "",g.D.HEROES[g.selected][4])
	return book

func prepare_match(g):
	book_for(g)
	builder.prepare_name_font(g)
	change(g,"setup")
	setup.open(battle.net)

func edit_deck(g):
	deck_from_setup=page=="setup"
	deck_mode=battle.net.mode if deck_from_setup else ""
	change(g,"deck_editor")
	builder.open(g)

func close_deck(g):
	if deck_from_setup:
		deck_from_setup=false
		prepare_match(g)
		if deck_mode!="":setup.switch_mode(g,deck_mode)
	else:
		change(g,"home")
		focus=DECK

func back(g):
	g.sound("step")
	if settings.visible:settings.close(g)
	elif page=="duel":battle.back(g)
	elif page=="deck_editor":builder.back(g)
	elif page=="codex":codex.back(g)
	elif page=="setup" and setup.choosing:setup.choosing=false
	elif page=="setup" and battle.net.mode!="":setup.switch_mode(g,"")
	elif page=="setup":
		change(g,"home")
		focus=PLAY
	elif page in ["achievements","records"]:
		focus=MEDALS if page=="achievements" else RECORDS
		change(g,"home")
	else:g.terminal.show_page(g,"terminal")

func tick(g,dt):
	if battle.net.mode!="":battle.net.tick(g)
	if DisplayServer.get_name()!="headless" and not OS.has_feature("web"):
		builder.View.Face.warm_portraits()
	if page=="intro":
		elapsed+=dt
		if elapsed>=intro.END:
			records.award(["entry"])
			change(g,"home")
	elif page=="duel":battle.tick(g,dt)
	elif page=="setup":setup.tick(g,dt)
	elif page=="deck_editor":builder.tick(g,dt)
	elif page=="codex" and codex.gallery:codex.tick(g,dt)
	if g.smooth_camera:clock+=dt

static func row_box(i):
	return Rect2(546,141+82*i,655,72)

func hit(p):
	if settings.visible:return settings.hit(p)
	if page=="records":return BACK if RETURN.has_point(p) else Results.hit(p)
	if page=="codex":return codex.hit(p)
	if page=="deck_editor":return builder.hit(p)
	if page=="setup":return setup.hit(p)
	if page=="home":
		for i in BUTTONS.size():
			if BUTTONS[i].has_point(p):return i
	elif page=="achievements":
		if RETURN.has_point(p):return BACK
		for i in records.GOALS.size():
			if row_box(i).has_point(p):return ROW+i
	return NO_HIT

func activate(g,id):
	if page=="intro" or id==NO_HIT:return
	if page=="records" and id in [Results.PREV,Results.NEXT]:
		record_page=posmod(record_page+(-1 if id==Results.PREV else 1),maxi(1,ceili(Results.ranked(records).size()/3.0)))
		return
	if settings.visible:
		settings.activate(g,id)
		return
	if page=="setup":
		setup.activate(g,id)
		return
	if page in ["codex","deck_editor"]:
		library().activate(g,id)
		return
	if id==BACK:
		back(g)
		return
	if page=="achievements":
		if id>=ROW and id<ROW+records.GOALS.size():
			selected=id-ROW
			focus=id
			g.sound("step")
		return
	g.sound("step")
	focus=id
	match id:
		MEDALS:
			change(g,"achievements")
			focus=ROW+selected
		DECK:edit_deck(g)
		PLAY:prepare_match(g)
		CODEX:
			change(g,"codex")
			codex.open(g)
		RECORDS:
			record_page=0
			change(g,"records")
			focus=BACK
		SETTINGS:settings.open(g)

func key(g,code,dx,dy):
	keyboard_focus=dx!=0 or dy!=0 or code==KEY_TAB
	g.terminal.hover=NO_HIT
	if settings.visible:
		settings.key(g,code,dx,dy)
		return
	if page=="duel":
		battle.key(g,code)
		return
	if page in ["codex","deck_editor"]:
		library().key(g,code,dx,dy)
		return
	if code==KEY_ESCAPE:
		back(g)
		return
	if page=="intro":return
	if code==KEY_HOME:
		setup.close_address()
		battle.net.stop()
		g.terminal.show_page(g,"title")
		return
	if page=="setup":
		setup.key(g,code,dx,dy)
		return
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_J,KEY_SPACE]:
		activate(g,focus)
		return
	if page=="records" and (dx or dy):activate(g,Results.PREV if dx+dy<0 else Results.NEXT)
	if page=="records" or not (dx or dy or code==KEY_TAB):return
	if page=="home":
		if code==KEY_TAB:focus=(focus+1)%BUTTONS.size()
		elif dx:focus=NEIGHBORS[focus][0 if dx<0 else 1]
		else:focus=NEIGHBORS[focus][2 if dy<0 else 3]
	else:
		if dx<0:focus=BACK
		elif dx>0:focus=ROW+selected
		elif code==KEY_TAB and focus==ROW+records.GOALS.size()-1:focus=BACK
		else:
			var step=dy if dy else 1
			selected=posmod(selected+step,records.GOALS.size()) if focus!=BACK else (0 if step>0 else records.GOALS.size()-1)
			focus=ROW+selected
	g.sound("step")

# Embedded UI subsets predate many of the cards. Reuse the full name font
# as a fallback only while drawing the card pages, without editing the
# shared Font resources used by other modes.
func draw(g):
	var body=g.font
	var strong=g.bold
	if page in ["codex","records"] or (body is FontVariation and page in ["home","intro","setup","duel","deck_editor"]):
		if card_body==null:
			var fonts:Array[Font]=[load("res://art/crossline/NotoSansSC-Names.ttf")]
			card_body=body.duplicate()
			card_bold=strong.duplicate()
			card_body.fallbacks=fonts
			card_bold.fallbacks=fonts
		g.font=card_body
		g.bold=card_bold
	if page=="intro":
		if elapsed>=intro.REVEAL:art.home(g,self)
		intro.draw(g,elapsed)
	elif page=="achievements":art.achievements(g,self)
	elif page=="records":Results.draw(g,self)
	elif page=="setup":setup.draw(g,self)
	elif page=="duel":battle.draw(g)
	elif page in ["codex","deck_editor"]:library().draw(g)
	else:art.home(g,self)
	if settings.visible:settings.draw(g)
	g.font=body
	g.bold=strong
