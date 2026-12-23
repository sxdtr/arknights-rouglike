extends SceneTree
## Run with --headless --script res://tests/crossline.gd. All writes use a unique test folder.
const Book=preload("res://scripts/crossline/decks.gd")
const Achievements=preload("res://scripts/crossline/achievements.gd")
var g
var terminal
var menu
var b
var checks=0
var failures=0
var folder="user://crossline_test_%d_%d/"%[OS.get_process_id(),Time.get_ticks_usec()]

func _initialize():call_deferred("run")

func check(ok,note):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",note)

func key(code,ctrl=false):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.ctrl_pressed=ctrl
	ev.keycode=code
	g._input(ev)

func gui_key(code,unicode=0):
	for down in [true,false]:
		var ev=InputEventKey.new()
		ev.keycode=code
		ev.physical_keycode=code
		ev.unicode=unicode
		ev.pressed=down
		root.push_input(ev,true)

func mouse(p,down,button=MOUSE_BUTTON_LEFT):
	var ev=InputEventMouseButton.new()
	ev.button_index=button
	ev.position=p+g.touch.margin
	ev.pressed=down
	g._input(ev)

func click(rect):
	var p=rect.get_center()
	mouse(p,true)
	mouse(p,false)

func touch(p,down,id=1,cancel=false):
	var ev=InputEventScreenTouch.new()
	ev.index=id
	ev.position=p+g.touch.margin
	ev.pressed=down
	ev.canceled=cancel
	g._input(ev)

func tap(r):
	touch(r.get_center(),true)
	touch(r.get_center(),false)

func swipe(a,z):
	touch(a,true)
	var ev=InputEventScreenDrag.new()
	ev.index=1
	ev.position=z+g.touch.margin
	g._input(ev)
	touch(z,false)

func data_tests():
	var book=Book.new()
	var path=folder+"book.json"
	book.read(path)
	check(book.leader=="amiya" and book.slots.size()==3 and book.active==0,"initial selection")
	check(book.sets.size()==3,"lazy hero slots")
	for hero in Book.Samples.ORIGINAL_HEROES:
		check(book.sets[hero].slots.size()==3,"three slots per hero "+hero)
		for slot in book.sets[hero].slots:check(slot.cards.is_empty(),"every slot starts empty")
	check(Book.LIMIT==40 and Book.COPIES==3 and book.pool.size()*Book.COPIES>=Book.LIMIT,"forty cards, three copies")
	check(Book.Samples.PRESET.size()==40 and book.valid_cards(Book.Samples.PRESET),"legal forty-card preset")
	check(Achievements.GOALS[1][2].contains("40"),"full-deck achievement uses the current size")
	check(book.pool.chen.detail=="近卫","Chen class label")
	check(book.pool.kaltsit.detail=="医疗","Kal'tsit class label")
	for id in book.available(0,0):
		var card=book.pool[id]
		check(card.cost>=0 and card.attack>=0 and card.health>0 and not card.effect.is_empty(),"operator face "+id)
		check(card.effect.split("\n").size()<=4,"bounded operator description "+id)
		if card.art>=0:check(card.name==book.D.HEROES[card.art][0],"existing portrait "+id)
		else:check(card.art==-3 and card.detail in preload("res://scripts/crossline/card_face.gd").INSIGNIA,"class emblem "+id)
	for i in 4:check(not book.available(i,0).is_empty(),"category "+str(i))
	check(not book.add("unknown"),"unknown cards refused")
	for i in 3:check(book.add("amiya"),"up to three copies")
	check(not book.add("amiya") and book.draft.size()==3,"fourth copy refused")
	check("amiya" not in book.available(0,1) and book.available(0,2)==["amiya"] and "amiya" not in book.available(0,3),"filters by availability and count")
	check(book.slots[0].cards.is_empty() and book.dirty,"draft independent of saved cards")
	check(book.remove("amiya") and book.stacks().amiya==2 and "amiya" in book.available(0,1),"single copy removed")
	check(not book.remove("chen"),"missing card cannot remove another stack")
	check(not book.write_slot(0,"   ") and not book.write_slot(0,"起".repeat(21)),"invalid names blocked")
	check(book.write_slot(1,"  雪夜霜华  ") and book.current.name=="雪夜霜华" and not book.dirty,"save a partial deck to slot two")
	check(book.slots[0].cards.is_empty(),"save as leaves original empty")
	check(book.add("chen") and book.write_slot(3,"远岸 02"),"append a fourth slot")
	check(book.active==3 and book.slots[1].cards.size()==2 and book.current.cards.size()==3,"independent saved arrays")
	check(book.write_slot(1,"改名","rename") and book.slots[1].name=="改名" and book.active==3 and book.slots[1].cards.size()==2,"rename alone preserves cards and active")
	check(book.switch_to("chen",0) and book.slots.size()==3 and book.draft.is_empty(),"other hero has its own slots")
	for id in book.available(0,0,[],["罗德岛","炎"]).slice(0,10):
		for i in 3:check(book.add(id),"no category limit")
	check(not book.complete and book.write_slot(0,"同袍"),"thirty cards remain a valid draft")
	var old=book.draft.duplicate()
	book.read(path)
	check(not book.read_failed and not book.complete and book.draft==old and book.current.name=="同袍","preserve old slots unchanged")
	for id in ["shu","yu","pub_guard"]:
		for i in Book.COPIES:check(book.add(id),"can extend the old 30-card deck")
	check(book.draft.size()==39 and not book.complete,"one card short of completion")
	check(book.add("gear_map") and book.complete and book.draft.size()==40,"40th card completes deck")
	check(not book.add("field_city") and book.draft.size()==40 and book.available(1,1).is_empty(),"41st card rejected")
	check(not book.valid_cards(book.draft+["field_city"]),"oversized save rejected")
	check(book.write_slot(0,"同袍"),"persist complete deck")
	var other=Book.new()
	other.read(path)
	check(not other.read_failed and other.leader=="chen" and other.complete and other.draft==book.draft,"restore leader and complete deck after restart")
	check(other.switch_to("amiya",other.sets.amiya.active) and other.active==3 and other.slots.size()==4 and other.current.name=="远岸 02","remember hero's last slot")
	check(other.switch_to("amiya",1) and other.current.name=="改名" and other.draft==["amiya","amiya"],"load by selection")
	check(other.write_slot(4,"空白","empty") and other.draft.is_empty() and other.slots.size()==5,"new blank slot")
	check(not other.write_slot(9,"错误") and not other.switch_to("missing",0),"out-of-bounds destinations")
	var mixed=Book.new()
	mixed.read("")
	var unique=(mixed.available(0,0,[],["罗德岛","公共阵营","炎","叙拉古"])+mixed.available(1,0)+mixed.available(2,0)).slice(0,Book.LIMIT)
	for i in Book.LIMIT:check(mixed.add(unique[i%unique.size()]),"mix categories without a minimum")
	check(mixed.complete and mixed.stacks().size()==unique.size(),"maximum number of distinct cards")
	var bad=Book.new()
	var invalid=folder+"invalid.json"
	var f=FileAccess.open(invalid,FileAccess.WRITE)
	f.store_string("{bad")
	f.close()
	var checksum=FileAccess.get_sha256(invalid)
	bad.read(invalid)
	check(bad.read_failed and not bad.write_slot(0,"保留") and FileAccess.get_sha256(invalid)==checksum,"corrupt data never overwritten")
	var corrupt={"version":1,"leader":"chen","sets":{"chen":Book.defaults()}}
	corrupt.sets.chen.slots[0].cards=["amiya","amiya","amiya","amiya"]
	check(not bad.valid_data(corrupt),"invalid saved copy count")
	corrupt.sets.chen.slots[0].cards=["unknown"]
	check(not bad.valid_data(corrupt),"unknown saved card protected")
	var unavailable=Book.new()
	unavailable.read(folder+"missing/nowrite.json")
	unavailable.add("chen")
	check(not unavailable.write_slot(1,"不丢失") and unavailable.draft==["chen"] and unavailable.active==0 and unavailable.slots[1].cards.is_empty(),"I/O failure retains unsaved draft")

func title_tests():
	check(g.state=="title" and g.TITLE_ACTIONS==["开始游戏","继续游戏","设置","退出游戏"],"four title actions only")
	for i in [0,2,3]:
		check(g.hit(g.title_button(i).get_center())==i,"title button hit area")
	key(KEY_C)
	key(KEY_C,true)
	check(g.state=="title" and g.menu_item==0,"no direct card shortcut")
	key(KEY_DOWN)
	check(g.menu_item==2,"keyboard skips disabled continue to settings")
	key(KEY_UP)
	check(g.menu_item==0,"up skips disabled continue to start")
	key(KEY_UP)
	check(g.menu_item==3,"wrap to last title action")
	key(KEY_DOWN)
	check(g.menu_item==0 and menu.records.total()==0 and g.checkpoint.data.is_empty(),"title navigation leaves saves and medals untouched")

func entry_tests():
	g.selected=g.D.TEXAS
	g.smooth_camera=false
	terminal.open(g)
	check(terminal.MODES==[terminal.NORMAL,terminal.CONTRACT,terminal.JOINT,terminal.CROSSLINE,terminal.PRACTICE],"five modes in order")
	for i in terminal.TABS.size():check(terminal.hit(g,terminal.TABS[i].get_center())==terminal.MODES[i],"tab hit area")
	key(KEY_A)
	check(terminal.mode==4,"last tab is training")
	key(KEY_A)
	check(terminal.mode==3,"left of training")
	key(KEY_A)
	check(terminal.mode==2,"right of joint")
	click(terminal.CROSSLINE_TAB)
	check(terminal.mode==3 and g.state=="terminal","preview selected")
	click(terminal.DEPLOY)
	check(g.state=="crossline" and menu.page=="intro","launch through poster")
	terminal.tick(g,.71)
	key(KEY_ENTER)
	click(menu.BUTTONS[menu.DECK])
	check(menu.page=="intro" and menu.records.total()==0,"intro blocks click through")
	key(KEY_ESCAPE)
	check(g.state=="terminal" and terminal.mode==3 and menu.records.total()==0,"cancel does not award entry")
	click(terminal.CROSSLINE_TAB)
	terminal.tick(g,menu.intro.END+.03)
	check(menu.page=="home" and menu.records.unlocked(0) and menu.records.total()==1,"finish intro once")
	check(menu.clock==0.0,"reduced motion stops ambient animation")
	g.smooth_camera=true
	terminal.tick(g,.1)
	check(menu.clock>.09,"ambient motion enabled")
	var u=menu.setup
	point(menu.BUTTONS[menu.DECK].get_center())
	check(menu.highlight(g,menu.focus)==menu.DECK,"hover deck")
	point(Vector2(633,414))
	check(menu.highlight(g,menu.focus)==menu.NO_HIT,"empty space clears highlight")
	key(KEY_LEFT)
	check(menu.highlight(g,menu.focus)==menu.DECK,"explicit keyboard navigation")
	point(Vector2(633,414))
	check(menu.highlight(g,menu.focus)==menu.NO_HIT,"pointer clears keyboard highlight")
	click(menu.BUTTONS[menu.PLAY])
	check(menu.page=="setup" and u.level==u.AI.EASY and menu.battle.duel.sides.is_empty(),"setup before coin flip, easy by default")
	for i in [1,2]:
		tap(u.mode_box(i))
		check(menu.page=="setup" and menu.hit(u.mode_box(i).get_center())==u.MODES[i],"online slot active")
		check(menu.battle.net.mode==["","lan","join"][i],"selected room mode")
	tap(u.mode_box(0))
	check(menu.battle.net.mode=="" and not u.typing(),"return solo closes room and address field")
	point(u.rank_box(3).get_center())
	terminal.tick(g,.2)
	check(u.level==0 and u.lifts[3]>0 and u.lifts[3]<1,"hover is not a difficulty choice")
	swipe(u.rank_box(0).get_center(),u.rank_box(1).get_center())
	check(u.level==0,"dragging across cards cancels tap")
	var pos=u.rank_box(3).get_center()
	touch(pos,true)
	touch(pos,false,1,true)
	check(u.level==0,"cancelled touch cannot select a level")
	for i in 4:
		if i%2:tap(u.rank_box(i))
		else:click(u.rank_box(i))
		terminal.tick(g,.3)
		check(menu.page=="setup" and u.level==i and u.lifts[i]==1 and not menu.battle.duel.sides,"all tiers wait for confirmation")
	key(KEY_D)
	check(u.level==u.AI.EASY,"wrap to easy")
	key(KEY_LEFT)
	check(u.level==u.AI.DESPERATE,"wrap to last")
	key(KEY_3)
	check(u.level==u.AI.DANGER,"numeric difficulty shortcut")
	click(u.DECK_BOX)
	check(menu.page=="deck_editor","edit deck from lobby")
	click(b.card_box(0))
	click(b.RETURN)
	check(b.modal=="leave" and b.book.dirty,"guard lobby deck edits")
	click(b.DROP)
	check(menu.page=="setup" and u.level==u.AI.DANGER and not b.book.dirty,"return to chosen difficulty after editing")
	g.smooth_camera=false
	key(KEY_2)
	check(u.level==u.AI.HARD and u.lifts==[0.0,1.0,0.0,0.0],"reduced motion changes immediately")
	g.smooth_camera=true
	key(KEY_ENTER)
	check(menu.page=="duel" and menu.battle.preset and menu.battle.duel.opening,"open CPU table with a sample when deck is incomplete")
	check(menu.battle.difficulty==u.AI.HARD,"selected tier reaches battle")
	click(menu.battle.EXIT_BOX)
	check(menu.page=="setup" and u.level==u.AI.HARD,"change level before starting without counting a match")
	key(KEY_ESCAPE)
	check(menu.page=="home" and menu.records.total()==1,"leaving the opening is not a match")
	click(menu.BUTTONS[menu.MEDALS])
	click(menu.row_box(3))
	check(menu.page=="achievements" and menu.selected==3,"can inspect locked goals")
	key(KEY_ESCAPE)
	key(KEY_S)
	key(KEY_ENTER)
	check(menu.page=="deck_editor" and b.book.leader=="amiya" and g.selected==g.D.TEXAS,"keyboard reaches builder without changing regular operator")

func filter_tests():
	var panel=b.panel
	var book=b.book
	var seen={}
	for group in Book.FACTIONS:
		seen[group]=true
		check(not book.available(0,0,[],[group]).is_empty(),"has operators "+group)
	check(seen.size()==28 and Book.FACTIONS.size()==28,"28 distinct factions")
	check(seen.has("公共阵营") and seen.has("罗德岛") and not seen.has("罗德岛-精英干员"),"public is separate from Rhodes Island")
	check(book.available(0,0,[],["罗德岛"]).slice(0,2)==["amiya","kaltsit"] and book.available(0,0,[],["罗德岛"]).size()==89,"Rhodes Island keeps both operators")
	for id in book.pool:
		var card=book.pool[id]
		check(card.faction in seen,"known faction "+id)
		check(id in book.available(card.category,0,[card.cost],[],card.name),"find by exact name and cost "+id)
	check(book.available(0,0,[4],["炎"]," 陈 ")==["chen"],"combined filters")
	check(book.available(0,0,[4],["罗德岛"],"凯　尔")==["kaltsit"],"partial name and full-width spaces")
	check(book.available(0,0,[3],["炎"],"陈").is_empty(),"cost must match")
	check(book.available(0,0,[4],["罗德岛"],"陈").is_empty(),"faction must match")
	check(book.available(0,0,[],[],"阻挡").is_empty(),"name only, not ability")
	check(book.available(3,0,[2],["塔拉"],"龙门").is_empty(),"fields respect faction")
	check(book.available(1,0,[],["炎"]).size()==2 and book.available(2,0,[],["炎"]).size()==2,"equipment and arts respect faction")
	key(KEY_F)
	check(b.modal=="filter" and not b.search.visible and panel.boxes.has(panel.GROUP),"filter hides native search")
	key(KEY_PAGEUP)
	key(KEY_RIGHT)
	check(b.option==panel.FEE+1,"cost keyboard navigation")
	key(KEY_DOWN)
	check(b.option>=panel.GROUP and b.option<panel.RESET,"navigate to factions")
	for i in Book.FACTIONS.size():
		var id=panel.GROUP+i+1
		check(b.hit(panel.boxes[id].get_center())==id,"faction hit test "+Book.FACTIONS[i])
		click(panel.boxes[id])
		check(panel.factions==[Book.FACTIONS[i]] and panel.counts[0]==book.available(0,0,[],panel.factions).size(),"faction selection "+Book.FACTIONS[i])
		click(panel.boxes[id])
	for i in Book.MAX_COST+1:
		click(panel.boxes[panel.FEE+i+1])
		check(panel.costs==[i] and panel.counts[0]==book.available(0,0,[i]).size(),"cost selection "+str(i))
		click(panel.boxes[panel.FEE+i+1])
	var common=panel.GROUP+1+Book.FACTIONS.find("公共阵营")
	click(panel.boxes[common])
	check(panel.factions==["公共阵营"] and panel.counts[0]==4,"four public operators")
	click(panel.boxes[panel.GROUP])
	check(panel.factions.is_empty() and panel.counts[0]==420,"reset factions from header")
	for id in panel.boxes:
		for other in panel.boxes:
			if id<other and panel.boxes[id].intersects(panel.boxes[other]):check(false,"filter buttons overlap")
	click(panel.boxes[panel.GROUP+1+Book.FACTIONS.find("炎")])
	click(panel.boxes[panel.FEE+5])
	check(panel.counts[0]==14 and not b.has_filters(),"live count before apply")
	click(panel.boxes[panel.GROUP+1])
	click(panel.boxes[panel.FEE+4])
	check(panel.counts[0]==55 and panel.costs==[3,4],"union within group")
	click(panel.boxes[b.CONFIRM])
	check(b.has_filters() and b.available.size()==55 and b.search.visible,"apply multiple groups")
	click(b.FUNNEL)
	click(panel.boxes[panel.RESET])
	click(panel.boxes[b.CANCEL])
	check(b.available.size()==55 and b.costs==[3,4] and b.factions.size()==2,"cancel reset preserves active selections")
	click(b.tab_box(1))
	click(b.FUNNEL)
	check(panel.boxes.has(panel.GROUP) and panel.counts[0]==book.available(1,0,[3,4],b.factions).size(),"equipment filter")
	click(panel.boxes[panel.FEE])
	click(panel.boxes[b.CONFIRM])
	check(b.available.size()==4 and b.has_filters(),"factions remain active on gear")
	click(b.tab_box(0))
	check(b.has_filters() and b.available.size()==131 and b.costs.is_empty(),"operator-only selection survives tab changes")
	click(b.RESET_BOX)
	check(not b.has_filters() and b.available.size()==420,"clear filters")
	key(KEY_F,true)
	check(b.searching(),"Ctrl+F focuses search")
	gui_key(KEY_UNKNOWN,0x9648)
	await process_frame
	check(b.query=="陈" and b.available[0]=="chen" and b.matches_by_tab[0].size()==3,"Chinese name entry")
	gui_key(KEY_ENTER)
	check(not b.typing() and b.focus==b.ADD and book.draft.is_empty(),"search submit selects without adding")
	click(b.FUNNEL)
	click(panel.boxes[panel.GROUP+Book.FACTIONS.size()])
	check(panel.counts[0]==0,"empty faction")
	click(panel.boxes[b.CONFIRM])
	check(b.query=="陈" and b.available.is_empty(),"query and filter together")
	click(b.RESET_BOX)
	check(b.query=="陈" and b.available==book.available(0,0,[],[],"陈"),"clearing filters preserves name")
	click(b.SEARCH_CLEAR)
	click(b.SEARCH_BOX)
	gui_key(KEY_UNKNOWN,0x9f99)
	gui_key(KEY_UNKNOWN,0x95e8)
	await process_frame
	check(b.query=="龙门" and b.category==3 and b.available.size()==2 and b.matches_by_tab[0].is_empty(),"search across tabs")
	key(KEY_ESCAPE)
	check(menu.page=="deck_editor" and not b.typing() and b.query=="龙门","Escape exits field only")
	click(b.tab_box(0))
	check(b.available.is_empty() and b.category==0,"explicit tab choice stays")
	click(b.SEARCH_CLEAR)
	key(KEY_SLASH)
	gui_key(KEY_M,109)
	await process_frame
	check(b.query=="m" and g.muted and b.available==b.book.available(b.category,0,[],[],"m") and "gear_tactical_shield" not in b.matches_by_tab[1],"search cannot trigger game shortcuts")
	click(b.SEARCH_CLEAR)
	click(b.tab_box(0))
	check(b.query.is_empty() and b.matches_by_tab.is_empty() and b.available.size()==420 and not book.dirty,"leave a clean draft")
	key(KEY_SLASH)
	gui_key(KEY_UNKNOWN,0x51ef)
	gui_key(KEY_ENTER)
	check(b.available.size()==3 and b.available[0]=="kaltsit" and b.focus==b.ADD and not b.searching(),"same-frame Enter uses committed text")
	await process_frame
	check(b.focus==b.ADD and not book.dirty,"deferred change cannot undo selection")
	click(b.SEARCH_CLEAR)

func builder_tests():
	var p=b.card_box(0).get_center()
	mouse(p,true)
	terminal.tick(g,b.HOLD_TIME+.01)
	mouse(p,false)
	check(b.modal=="preview" and b.previews[0]=="amiya" and b.book.draft.is_empty(),"hold to view without adding")
	click(b.PREVIEW_LEFT)
	check(b.preview_index==b.available.size()-1,"inspect previous wraps")
	key(KEY_RIGHT)
	check(b.preview_index==0,"keyboard cycles inside preview")
	mouse(p,true,MOUSE_BUTTON_WHEEL_DOWN)
	check(b.preview_index==1 and b.top==0,"wheel does not scroll the library behind the preview")
	click(b.PREVIEW)
	check(b.modal=="" and b.book.draft.is_empty(),"dismiss without adding")
	b.choose_card(3)
	key(KEY_V)
	check(b.modal=="preview" and b.previews[b.preview_index]=="texas","inspect focused card")
	key(KEY_ESCAPE)
	check(b.modal=="" and b.focus==b.ADD+3,"restore keyboard focus")
	for i in 3:click(b.card_box(0))
	click(b.card_box(0))
	check(b.book.draft.size()==3 and b.stacks.amiya==3 and b.duration>0,"copy limit in UI")
	click(b.stack_box(0))
	check(b.stacks.amiya==2,"equipped strip removes one")
	click(b.FUNNEL)
	click(b.panel.boxes[b.OPTION+2])
	click(b.panel.boxes[b.CONFIRM])
	check(b.available==["amiya"] and b.filter==2,"filter equipped")
	key(KEY_V)
	check(b.modal=="preview" and b.previews==["amiya"],"inspect filtered cards only")
	key(KEY_V)
	click(b.tab_box(1))
	check(b.available.is_empty() and b.stacks.amiya==2,"tab does not remove cards")
	click(b.FUNNEL)
	click(b.panel.boxes[b.OPTION])
	click(b.panel.boxes[b.CONFIRM])
	click(b.card_box(0))
	check(b.book.draft.size()==3 and b.ids.size()==2,"mixed draft")
	mouse(b.stack_box(0).get_center(),true)
	terminal.tick(g,b.HOLD_TIME+.1)
	mouse(b.stack_box(0).get_center(),false)
	check(b.modal=="preview" and b.previews==["amiya"] and b.stacks.amiya==2,"inspect equipped operators without removing")
	click(b.PREVIEW)
	for i in b.available.size():
		b.choose_card(i)
		key(KEY_V)
		var gear=b.book.pool[b.available[i]]
		check(b.modal=="preview" and b.previews[b.preview_index]==b.available[i],"preview each piece of equipment")
		check(gear.effect.contains("+%d"%gear.attack) and gear.durability>0 and gear.effect.split("\n").size()<=4,"equipment effects fit the card")
		key(KEY_ESCAPE)
	touch(b.stack_box(1).get_center(),true)
	terminal.tick(g,b.HOLD_TIME+.01)
	touch(b.stack_box(1).get_center(),false)
	check(b.modal=="preview" and b.previews==[b.available[0]] and b.book.draft.size()==3,"hold equipped gear without removing it")
	click(b.PREVIEW)
	for category in [2,3]:
		click(b.tab_box(category))
		b.choose_card(1)
		key(KEY_V)
		check(b.modal=="preview" and b.previews==b.available and b.preview_index==1,"inspect field or art without adding")
		key(KEY_ENTER)
		click(b.card_box(0))
		touch(b.stack_box(2).get_center(),true)
		terminal.tick(g,b.HOLD_TIME+.01)
		touch(b.stack_box(2).get_center(),false)
		check(b.modal=="preview" and b.previews==[b.available[0]],"equipped art or field opens matching previews")
		key(KEY_ESCAPE)
		click(b.stack_box(2))
		check(b.book.draft.size()==3,"enlargement never changes draft")
	click(b.tab_box(1))
	click(b.SAVE_BOX)
	check(b.modal=="save" and b.visible_slots()==3 and b.book.current.cards.is_empty(),"save always asks first")
	click(b.slot_box(1))
	check(b.modal=="name" and b.target==1 and b.edit.visible,"edit destination name")
	var muted=g.muted
	key(KEY_M)
	key(KEY_J)
	key(KEY_A)
	check(b.modal=="name" and g.muted==muted and b.book.draft.size()==3,"typing does not trigger shortcuts")
	b.edit.text="   "
	click(b.SUBMIT_BOX)
	check(b.modal=="name" and b.duration>0 and b.book.active==0,"name validation does not dismiss editor")
	b.edit.text="初试"
	b.edit.text_submitted.emit(b.edit.text)
	check(b.modal=="" and b.book.current.name=="初试" and b.book.active==1 and not b.book.dirty and not b.edit.visible,"submit through keyboard signal")
	check(menu.records.total()==1,"a draft does not unlock full-deck medal")
	click(b.CHOOSER)
	click(b.pencil(1))
	b.edit.text="起航"
	click(b.SUBMIT_BOX)
	check(b.modal=="switch" and b.book.current.name=="起航" and b.book.draft.size()==3,"rename from switcher")
	click(b.slot_box(0))
	check(b.book.active==0 and b.book.draft.is_empty(),"load slot one")
	click(b.card_box(4))
	click(b.SAVE_BOX)
	click(b.slot_box(1))
	check(b.overwrite(),"warn before overwriting a different non-empty slot")
	click(b.EDIT_CANCEL)
	check(b.modal=="save" and b.book.slots[1].cards.size()==3,"cancel keeps original target")
	click(b.CREATE_BOX)
	b.edit.text="临时支援"
	click(b.SUBMIT_BOX)
	check(b.book.active==3 and b.book.slots.size()==4 and b.book.draft.size()==1 and b.book.slots[0].cards.is_empty(),"save as new, preserve source")
	click(b.card_box(1))
	click(b.PORTRAIT)
	click(b.picker.chips.boxes[b.Picker.GROUP+b.picker.groups.find("炎")])
	click(b.leader_box(1))
	check(b.modal=="leave" and b.book.leader=="amiya","protect unsaved leader switch")
	click(b.STAY)
	check(b.modal=="" and b.book.dirty and b.book.draft.size()==2,"cancel preserves draft")
	click(b.PORTRAIT)
	click(b.picker.chips.boxes[b.Picker.GROUP+b.picker.groups.find("炎")])
	click(b.leader_box(1))
	click(b.KEEP)
	click(b.slot_box(3))
	click(b.SUBMIT_BOX)
	check(b.book.leader=="chen" and b.book.slots.size()==3 and b.book.draft.is_empty() and b.book.sets.amiya.slots[3].cards.size()==2,"save then switch leader")
	click(b.card_box(1))
	click(b.CHOOSER)
	click(b.slot_box(1))
	click(b.DROP)
	check(b.book.active==1 and b.book.draft.is_empty(),"discard before switching slots")
	click(b.card_box(1))
	click(b.RETURN)
	click(b.KEEP)
	click(b.SLOT_CANCEL)
	check(b.modal=="leave" and b.book.dirty,"return to pending confirmation from save dialog")
	click(b.STAY)
	mouse(b.GRID.get_center(),true,MOUSE_BUTTON_RIGHT)
	click(b.DROP)
	check(menu.page=="home" and not b.book.dirty and not b.search.visible,"right-click back with discard hides search")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	data_tests()
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	g.pref_enabled=false
	terminal=g.terminal
	menu=terminal.crossline
	b=menu.builder
	menu.records.read(folder+"medals.cfg")
	b.book.read(folder+"interface.json")
	title_tests()
	entry_tests()
	await filter_tests()
	builder_tests()
	native_input_tests()
	await touch_tests()
	var record=Achievements.new()
	record.read(folder+"medals.cfg")
	check(record.total()==2 and record.unlocked(0) and record.unlocked(1),"permanent achievements reflect real events")
	battle_tests()
	check(g.selected==g.D.TEXAS and not g.training.active and not g.cc.active and not g.replace_prompt,"operator and gameplay state preserved")
	for file in ["book.json","invalid.json","medals.cfg","interface.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder+file))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("Crossline assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))

func native_input_tests():
	click(menu.BUTTONS[menu.DECK])
	click(b.card_box(1))
	key(KEY_S,true)
	gui_key(KEY_ENTER)
	check(b.modal=="name" and b.typing(),"destination Enter cannot also submit the newly focused name")
	if b.typing():
		gui_key(KEY_M,109)
		gui_key(KEY_A,97)
		gui_key(KEY_UNKNOWN,0x591c)
		gui_key(KEY_UNKNOWN,0x822a)
		check(b.edit.text=="ma夜航" and g.muted,"keyboard text goes to the native field")
		gui_key(KEY_ENTER)
		check(b.modal=="" and b.book.current.name=="ma夜航" and b.book.current.cards==["chen"],"native Enter commits one save")
	b.book.switch_to("chen",0)
	if b.book.draft.is_empty():click(b.RETURN)
	else:
		b.book.switch_to("chen",2)
		click(b.RETURN)

func touch_tests():
	g.touch.enabled=true
	g.touch.margin=Vector2(133,21)
	tap(menu.BUTTONS[menu.DECK])
	check(menu.page=="deck_editor" and b.book.leader=="chen","touch coordinates compensate for margins")
	tap(b.SEARCH_BOX)
	check(b.searching(),"touch focuses search with margins")
	gui_key(KEY_UNKNOWN,0x9648)
	await process_frame
	tap(b.FUNNEL)
	tap(b.panel.boxes[b.panel.GROUP+1+Book.FACTIONS.find("炎")])
	tap(b.panel.boxes[b.panel.FEE+5])
	tap(b.panel.boxes[b.CONFIRM])
	check(b.available==["chen"] and b.has_filters() and not b.searching(),"touch combines fee, faction and search")
	tap(b.SEARCH_CLEAR)
	tap(b.RESET_BOX)
	check(b.available.size()==420 and not b.book.dirty,"touch clears search and filters")
	var pos=b.card_box(0).get_center()
	touch(pos,true)
	touch(pos,true,2)
	touch(pos,false,2)
	touch(pos,false,1,true)
	check(b.book.draft.is_empty(),"ignore extra and cancelled touches")
	touch(pos,true)
	terminal.tick(g,b.HOLD_TIME+.01)
	touch(pos,false)
	check(b.modal=="preview" and b.book.draft.is_empty(),"touch hold is read-only")
	tap(b.PREVIEW)
	swipe(pos,pos-Vector2(0,b.max_top()+45))
	terminal.tick(g,b.HOLD_TIME+.01)
	check(b.modal=="" and b.top==b.max_top() and b.top>0 and b.book.draft.is_empty(),"swipe library without adding a card")
	var tip=b.thumb().get_center()
	swipe(tip,tip-Vector2.DOWN*b.TRACK.size.y)
	check(b.top==0 and b.book.draft.is_empty(),"drag thumb to top")
	mouse(pos,true,MOUSE_BUTTON_WHEEL_DOWN)
	check(b.top>0,"scroll wheel")
	mouse(pos,true,MOUSE_BUTTON_WHEEL_UP)
	for i in [0,1,2,3,5,6]:
		b.choose_card(i)
		for j in 3:tap(b.card_box(i))
	for i in [1,2]:
		tap(b.tab_box(i))
		for k in 2:
			for j in 3:tap(b.card_box(k))
	check(not b.book.complete and b.book.draft.size()==30 and menu.records.total()==1,"30 cards do not unlock the new goal")
	for k in range(2,5):
		for j in 3:tap(b.card_box(k))
	check(not b.book.complete and b.book.draft.size()==39,"room for one more card")
	tap(b.card_box(5))
	check(b.book.complete and b.page==2 and b.displayed()==2,"40 across three categories, reveal last page")
	tap(b.tab_box(3))
	tap(b.card_box(3))
	check(b.book.draft.size()==40 and b.ids.size()==14 and b.duration>0,"cannot add while full")
	tap(b.PREVIOUS)
	check(b.page==1,"page back")
	swipe(Vector2(536,152),Vector2(368,152))
	check(b.page==2 and b.book.complete,"swipe the top row does not remove")
	tap(b.stack_box(0))
	tap(b.card_box(3))
	check(b.book.complete and b.ids.size()==15 and b.book.draft.back()=="field_underground","all four categories")
	tap(b.SAVE_BOX)
	tap(b.CREATE_BOX)
	b.edit.text="全域作战"
	tap(b.SUBMIT_BOX)
	check(b.book.slots.size()==4 and b.book.current.name=="全域作战" and menu.records.total()==2,"new full deck unlocked medal")
	for i in 4:
		tap(b.CHOOSER)
		tap(b.CREATE_BOX)
		tap(b.SUBMIT_BOX)
	check(b.book.slots.size()==8 and b.book.active==7 and b.book.draft.is_empty(),"append past visible slots")
	tap(b.CHOOSER)
	check(b.first==3,"reveal active slot")
	swipe(b.SLOT_LIST.get_center(),b.SLOT_LIST.get_center()+Vector2(0,140))
	check(b.first==1 and b.modal=="switch","drag long slot list")
	tap(b.slot_box(2))
	check(b.book.active==3 and b.book.current.name=="全域作战" and b.book.complete,"recover saved deck after scroll")
	tap(b.PORTRAIT)
	tap(b.picker.chips.boxes[b.Picker.GROUP])
	tap(b.leader_box(2))
	check(b.book.slots.size()==3 and b.book.leader=="kaltsit" and not b.book.dirty,"independent third leader")
	tap(b.card_box(1))
	key(KEY_S,true)
	check(b.modal=="save","save shortcut opens picker")
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(b.target==1 and b.modal=="name","keyboard chooses destination")
	b.edit.release_focus()
	tap(b.FIELD)
	check(b.typing(),"touch restores keyboard focus after dismissal")
	key(KEY_ESCAPE)
	check(b.modal=="save" and not b.edit.visible,"escape from name editing")
	key(KEY_ESCAPE)
	key(KEY_HOME)
	check(b.modal=="leave" and g.state=="crossline","home key cannot lose changes")
	key(KEY_ESCAPE)
	g.back()
	check(b.modal=="leave","platform back button guards draft")
	tap(b.DROP)
	check(menu.page=="home","go back to menu")
	tap(menu.BUTTONS[menu.BACK])
	check(g.state=="terminal" and terminal.mode==3,"return to correct mode")
	key(KEY_ENTER)
	terminal.tick(g,4.0)
	check(menu.page=="home" and menu.records.count[0]==1,"re-enter without duplicating medals")
	key(KEY_ESCAPE)
	check(g.state=="terminal","escape menu")

# The policy chooses a legal intention for the human seat. It has to execute
# it through the same hit areas, touch margins and clicks as a real player.
func input_move(t,m,n):
	if m.type=="end":
		if n%2:key(KEY_E)
		else:click(t.BUTTON)
		return
	var from_box=t.SKILL_BOX
	var to_box=t.unit_box(t.duel.target_side(0,m.target),m.target) if m.target>=0 else t.USE_BOX
	if m.type=="attack":from_box=t.unit_box(0,m.source)
	if m.type=="play":
		var s=t.duel.sides[0]
		var card=t.duel.cards[s.hand[m.index]]
		t.reveal(t.HAND_ROW,m.index)
		from_box=t.row_box(t.HAND_ROW,m.index)
		if card.category==2 and m.target>=0:
			swipe(from_box.get_center(),t.lane(0).get_center())
			check(t.aiming,"choose the target after dropping an offensive art")
			tap(to_box)
			return
		if card.category in [1,3]:
			to_box=t.slot(t.GEAR,0,m.get("replace",s.gear.size())) if card.category==1 else t.slot(t.FIELD,0)
			swipe(from_box.get_center(),to_box.get_center())
			return
		if m.target<0 and n%3!=0:
			match card.category:
				0:to_box=t.lane(0)
				2:to_box=t.slot(t.TRAP,0,s.traps.size()) if card.trap else t.lane(0)
	if n%3==1 and to_box!=t.USE_BOX:swipe(from_box.get_center(),to_box.get_center())
	else:
		click(from_box)
		if n%2:tap(to_box)
		else:click(to_box)

func battle_tests():
	menu.records.read("")
	b.book.read("")
	key(KEY_ENTER)
	terminal.tick(g,4)
	var t=menu.battle
	var d=t.duel
	b.book.draft=t.Samples.PRESET.duplicate()
	b.book.draft[b.book.draft.find("lin")]="field_tower"
	check(b.book.write_slot(1,"全程测试"),"custom battle deck")
	var saved=b.book.current.cards.duplicate()
	click(menu.BUTTONS[menu.PLAY])
	var lobby=menu.setup
	click(lobby.rank_box(3))
	tap(lobby.START_BOX)
	check(not t.preset and t.deck_name=="全程测试" and "field_tower" in d.sides[0].deck+d.sides[0].hand,"use active saved deck")
	for seat in d.sides:check(seat.hand.size()==5 and seat.deck.size()==35,"custom and CPU decks each start with 40")
	check(t.difficulty==3 and d.sides[0].hp==30 and d.sides[1].hp==30,"desperate uses the same starting values")
	click(t.START_BOX)
	click(t.EXIT_BOX)
	var frozen=d.sides.duplicate(true)
	terminal.tick(g,3.0)
	check(t.confirm_exit and frozen==d.sides,"confirm exit blocks both sides")
	tap(t.QUIT_NO)
	check(not t.confirm_exit and menu.page=="duel","cancel exit")
	key(KEY_ESCAPE)
	click(t.QUIT_YES)
	check(menu.page=="setup" and lobby.level==3 and menu.records.count[5]==0,"abandon preserves level and does not count")
	spell_controls(t)
	var results=[0,0,0]
	var total=0
	for i in 12:
		if i>0:b.book.switch_to(Book.LEADERS[i%3],0)
		if menu.page=="home":click(menu.BUTTONS[menu.PLAY])
		tap(lobby.rank_box(i%4))
		check(menu.page=="setup" and lobby.level==i%4,"select difficulty before each trial")
		t.open(g,61+i)
		check(t.difficulty==i%4,"battle snapshots the selected level")
		click(t.opening_box(1))
		check(d.opening and t.swaps==[1],"select one opening card")
		var swap=d.sides[0].deck.back()
		tap(t.START_BOX)
		check(not d.opening and d.sides[0].hand[1]==swap and d.sides[d.turn].mana==3,"opening through UI")
		var steps=0
		while d.winner==-1 and steps<400:
			var snap=d.sides.duplicate(true)
			if d.turn==1:
				terminal.tick(g,1.2)
				check(t.card_at(Vector3i(t.TRAP,1,0))=="","opponent trap stays face down")
			else:
				var move=t.CPU.pick(d.observation(0),d.cards)
				input_move(t,move,steps)
				if snap==d.sides:
					check(false,"UI failed for %s, selection %s, hover %s, hand %s"%[move,t.selected,t.hover,snap[0].hand])
					return
			steps+=1
		var completed=mini(i+1,menu.records.GOALS[5][3])
		check(d.winner in [0,1,2] and menu.records.count[5]==completed,"every game terminates and advances the goal up to its cap")
		if d.winner<0:return
		results[d.winner]+=1
		total+=steps
		terminal.tick(g,4)
		check(menu.records.count[5]==completed and menu.records.unlocked(2)==(results[0]>0),"victory achievement follows completed games")
		if i==0 or i==3:
			click(t.RESULT_AGAIN)
			check(d.opening and t.swaps.is_empty() and t.difficulty==i%4,"rematch keeps difficulty and clears swaps")
			if i==0:check(b.book.current.cards==saved,"rematch leaves saved deck intact")
			key(KEY_ESCAPE)
			check(menu.page=="setup" and lobby.level==i%4,"rematch back to lobby")
			key(KEY_ESCAPE)
		elif i==1:
			tap(t.RESULT_LEVEL)
			check(menu.page=="setup" and lobby.level==i%4,"switch level from results")
			click(lobby.RETURN)
		else:click(t.RESULT_HOME)
		check(menu.page=="home" and menu.focus==menu.PLAY,"return after battle")
	print("Full UI matches ",results," / actions ",total)
	key(KEY_ESCAPE)

func point(p):
	var ev=InputEventMouseMotion.new()
	ev.position=p+g.touch.margin
	g._input(ev)

func spell_controls(t):
	t.open(g,10)
	click(t.START_BOX)
	var d=t.duel
	d.turn=0
	var me=d.sides[0]
	var foe=d.sides[1]
	me.hand=["skill_overload","skill_chant","skill_shadow","field_ring"]
	me.mana=10
	foe.traps=["skill_thorns"]
	var enemy=d.summon(1,"hoshiguma")
	var hidden=d.summon(1,"lin")
	t.refresh_moves()
	var hand=t.row_box(t.HAND_ROW,0)
	point(hand.get_center())
	check(t.inspecting() and t.card_at(t.hover)=="skill_overload","public art hover")
	click(hand)
	point(Vector2(269,330))
	check(not t.inspecting() and t.selected.x==t.HAND,"moving away hides panel without cancelling selection")
	key(KEY_ESCAPE)
	var actor=t.unit_box(1,enemy.uid)
	swipe(hand.get_center(),actor.get_center())
	check(t.aiming and me.mana==10 and enemy.hp==10 and me.hand.size()==4,"drop on enemy only starts aiming")
	click(t.leader_box(1))
	check(t.aiming and t.note_time>0 and me.mana==10 and foe.hp==30,"protected leader refuses a spell and targeting continues")
	tap(t.unit_box(1,hidden.uid))
	check(t.aiming and me.mana==10 and hidden.hp==3,"stealth is not a valid spell target")
	tap(t.USE_BOX)
	check(not t.aiming and me.hand.size()==4 and me.mana==10,"cancel targeting is free")
	mouse(hand.get_center(),true)
	point(t.lane(0).get_center())
	mouse(t.lane(0).get_center(),false)
	check(t.aiming and me.mana==10 and foe.hp==30,"mouse release cannot pick a default victim")
	click(actor)
	check(not t.aiming and me.mana==7 and me.hand.size()==3 and enemy.hp==6 and foe.hp==30,"selected enemy takes damage exactly once")
	check(not t.inspecting(),"no automatic panel for the last play")
	var left=me.deck.size()
	swipe(t.row_box(t.HAND_ROW,0).get_center(),t.lane(0).get_center())
	check(me.mana==5 and me.deck.size()==left-2 and me.hand.size()==4 and not t.aiming,"untargeted art resolves on drop")
	var source=t.row_box(t.HAND_ROW,0).get_center()
	swipe(source,t.lane(0).get_center())
	check(me.traps.is_empty() and me.mana==5,"trap cannot fire as a normal art")
	swipe(source,t.slot(t.TRAP,0).get_center())
	check(me.traps==["skill_shadow"] and me.mana==3,"trap pays on placement")
	point(t.slot(t.TRAP,0).get_center())
	check(t.inspecting() and t.card_at(t.hover)=="skill_shadow","owner can inspect own trap")
	point(t.slot(t.TRAP,1).get_center())
	check(not t.inspecting() and t.card_at(t.hover)=="","enemy trap never opens the panel")
	point(Vector2(650,33))
	check(not t.inspecting(),"opposing hand is private")
	swipe(t.row_box(t.HAND_ROW,0).get_center(),t.slot(t.FIELD,0).get_center())
	point(t.slot(t.FIELD,0).get_center())
	check(t.inspecting() and t.card_at(t.hover)=="field_ring" and me.field.left==3,"field on board can be inspected")
	point(Vector2(1100,115))
	check(not t.inspecting(),"panel hides on mouse exit")
	mouse(t.row_box(t.HAND_ROW,0).get_center(),true)
	point(t.lane(0).get_center())
	terminal.reset_pointer()
	check(t.pointer_id==-99 and not t.dragging and t.selected==t.NONE,"focus loss clears a pending drag")
	mouse(t.lane(0).get_center(),false)
	check(me.mana==1,"stale release does not spend a card")
	me.hand=["skill_overload"]
	me.mana=6
	t.refresh_moves()
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(t.aiming and t.hover.x==t.UNIT and t.hover.z==enemy.uid,"keyboard target skips both hidden and protected actors")
	key(KEY_ENTER)
	check(enemy.hp==2 and me.mana==3 and me.hand.is_empty(),"keyboard confirms a targeted spell")
	click(t.SKILL_BOX)
	click(actor)
	check(foe.units==[hidden] and t.choices(Vector3i(t.SKILL,0,0)).is_empty(),"skill can finish an ordinary enemy")
	me.hand=["gear_ring"]
	me.mana=3
	foe.gear=[{"id":"gear_mask","left":1}]
	t.refresh_moves()
	var gear=t.row_box(t.HAND_ROW,0).get_center()
	point(gear)
	check(t.inspecting() and t.card_at(t.hover)=="gear_ring","inspect a held weapon")
	swipe(gear,t.slot(t.GEAR,0).get_center())
	point(t.slot(t.GEAR,0).get_center())
	check(t.inspecting() and t.card_at(t.hover)=="gear_ring" and me.gear[0].left==3,"inspect after equipping")
	point(t.slot(t.GEAR,1).get_center())
	check(t.inspecting() and t.card_at(t.hover)=="gear_mask" and foe.gear[0].left==1,"inspect opposing gear with one use left")
	point(t.slot(t.GEAR,1,1).get_center())
	check(not t.inspecting(),"empty gear slot never retains the last description")
	key(KEY_ESCAPE)
	click(t.QUIT_YES)
