extends "res://tests/crossline.gd"
## Run with --headless --script res://tests/crossline_home.gd.
## All three saves are redirected before entering Crossline.

func legacy_stats():
	var path=folder+"medals.cfg"
	var old=ConfigFile.new()
	for id in ["entry","deck","cpu"]:old.set_value("progress",id,1)
	old.set_value("progress","matches",7)
	old.set_value("extra","untouched","keep")
	check(old.save(path)==OK,"legacy fixture")
	var hash_before=FileAccess.get_sha256(path)
	var stats=Achievements.new()
	stats.read(path)
	check(stats.count==[1,1,1,0,0,7] and stats.total()==3,"legacy goals preserved")
	check(stats.games==0 and stats.wins==0 and stats.level_wins==[0,0,0,0],"capped progress never fabricates lifetime totals")
	check(stats.recent.is_empty() and stats.highest()=="暂无","empty history")
	for id in Book.LEADERS:
		check(stats.leaders[id]=={"games":0,"wins":0},"zero player stats for "+id)
	check(FileAccess.get_sha256(path)==hash_before,"old file not rewritten on read")
	old.set_value("records","games",2)
	old.set_value("records","wins",3)
	old.set_value("records","level_wins",[1,-3,"abc"])
	old.set_value("records","leaders",{"amiya":{"games":1},"chen":false})
	old.set_value("records","recent",[22,{},{"time":"invalid","level":4}])
	old.save(folder+"partial.cfg")
	stats.read(folder+"partial.cfg")
	check(stats.games==2 and stats.wins==2 and stats.level_wins==[1,0,0,0],"partial counters clamped")
	check(stats.leaders.amiya.games==1 and stats.leaders.amiya.wins==0 and stats.recent.is_empty(),"partial records safe")
	stats.read("")
	check(stats.games==0 and stats.leaders.amiya.games==0 and stats.total()==0,"reload starts clean")

func navigation():
	check(menu.page=="home" and menu.focus==menu.PLAY,"settles on Start Duel")
	check(menu.LABELS.slice(0,4).map(func(row):return row[1])==["Achievements","Deck Builder","Start Duel","Back"],"home subtitles")
	var seen=[]
	for i in menu.BUTTONS.size():
		var id=menu.focus
		check(id not in seen and menu.hit(menu.BUTTONS[id].get_center())==id,"Tab and hit agree "+str(i))
		seen.append(id)
		key(KEY_TAB)
	check(seen.size()==7 and menu.focus==menu.PLAY,"all seven items in one Tab cycle")
	key(KEY_UP)
	check(menu.focus==menu.RECORDS,"up to history")
	key(KEY_RIGHT)
	check(menu.focus==menu.SETTINGS,"right to mixer")
	key(KEY_LEFT)
	key(KEY_SPACE)
	check(menu.page=="records" and menu.focus==menu.BACK,"Space opens history")
	key(KEY_J)
	check(menu.page=="home" and menu.focus==menu.RECORDS,"J restores history focus")
	key(KEY_LEFT)
	key(KEY_LEFT)
	check(menu.focus==menu.MEDALS,"left to medals")
	key(KEY_DOWN)
	check(menu.focus==menu.DECK,"down to deck")
	key(KEY_RIGHT)
	check(menu.focus==menu.BACK,"right to return")
	key(KEY_UP)
	key(KEY_UP)
	key(KEY_LEFT)
	key(KEY_ENTER)
	check(menu.page=="codex" and not menu.codex.gallery,"Enter opens manual")
	key(KEY_DOWN)
	for i in range(1,4):
		key(KEY_DOWN)
		check(menu.codex.chapter==i,"keyboard chapter "+str(i))
	key(KEY_ESCAPE)
	check(menu.page=="home" and menu.focus==menu.CODEX,"Esc restores manual focus")
	for edge in [Vector2(1280,720),Vector2(1480,720),Vector2(1280,840)]:
		menu.art.prepare_grid(edge)
		var inside=true
		var faded=true
		var brightest=0.0
		for line in menu.art.grid_lines:
			for i in line[0].size():
				var p=line[0][i]
				var alpha=line[1][i].a
				inside=inside and p.x>=321 and p.y>=315 and p.x<=edge.x+.01 and p.y<=edge.y+.01
				faded=faded and alpha<=.09*smoothstep(320,440,p.x)+.0001
				brightest=maxf(brightest,alpha)
		check(inside and faded and brightest>.06 and brightest<=.09,"board fade and clip "+str(edge))

func faction_guide_tests():
	var c=menu.codex
	var guide=c.Guide
	var ids=[]
	var font=load("res://art/crossline/NotoSansSC-Names.ttf")
	var letters={}
	click(menu.BUTTONS[menu.CODEX])
	tap(c.chapter_box(c.Manual.FACTIONS))
	check(c.chapter==c.Manual.FACTIONS and not c.gallery and not c.search.visible,"open faction guide")
	key(KEY_RIGHT)
	check(c.focus==guide.FIRST,"enter faction grid")
	key(KEY_DOWN)
	key(KEY_RIGHT)
	check(c.faction_index==guide.COLS+1 and c.focus==guide.FIRST+c.faction_index,"move by row and column")
	key(KEY_V)
	key(KEY_RIGHT)
	check(c.modal=="preview" and c.preview_index==1 and not c.search.visible,"cycle the two examples")
	key(KEY_ESCAPE)
	check(c.focus==guide.FIRST+c.faction_index and not c.search.visible,"preview restores faction focus")
	key(KEY_TAB)
	key(KEY_TAB)
	key(KEY_ENTER)
	check(c.modal=="preview" and c.preview_index==1,"keyboard opens second example")
	key(KEY_V)
	key(KEY_UP)
	check(c.focus==guide.FIRST+c.faction_index,"return to grid")
	for i in guide.ENTRIES.size():
		var row=guide.ENTRIES[i]
		var label=row.name
		check(label in Book.FACTIONS and label not in ids,"unique faction "+label)
		ids.append(label)
		check(row.steps.size()==3 and row.style!="" and row.types!="","strategy and card types "+label)
		for text in row.steps+[label,row.style,row.types]:
			check(not text.is_empty(),"guide text "+label)
			for ch in text:
				if ch.unicode_at(0)>127:letters[ch]=true
		for text in row.steps:
			check(c.View.Face.fit_text(font,text,501,18)>=16,"readable step "+label)
		tap(guide.faction_box(i))
		check(c.faction_index==i and c.focus==guide.FIRST+i,"select "+label)
		check(row.cards.size()==2 and row.cards[0]!=row.cards[1],"two examples "+label)
		for j in 2:
			var id=row.cards[j]
			var card=c.book.pool.get(id,{})
			check(id in menu.builder.book.pool and card.get("faction",label)==label,"matching example "+id)
			if j==0:check(card.get("faction","")==label,"featured operator "+label)
			click(guide.example_box(j))
			check(c.modal=="preview" and c.previews[c.preview_index]==id,"enlarge "+id)
			tap(c.PREVIEW)
			check(c.modal=="" and not c.search.visible and c.faction_index==i,"close "+id)
	check(ids.size()==Book.FACTIONS.size(),"guide covers every faction")
	for ch in letters:check(font.has_char(ch.unicode_at(0)),"guide glyph "+ch)
	tap(c.TOP[1])
	c.factions=["炎"]
	c.costs=[4]
	c.refresh()
	var before=c.available.duplicate()
	tap(c.TOP[0])
	check(c.chapter==c.Manual.FACTIONS and c.faction_index==ids.size()-1,"preserve manual selection")
	tap(guide.example_box(0))
	key(KEY_ESCAPE)
	tap(c.TOP[1])
	check(c.search.visible and c.available==before and c.factions==["炎"] and c.costs==[4],"manual preserves filtered results")
	tap(c.TOP[0])
	tap(c.chapter_box(0))
	check(c.hit(guide.example_box(0).get_center())==-1,"examples inactive outside guide")
	key(KEY_ESCAPE)
	check(menu.page=="home" and not c.book.ready,"guide remains read-only")

func catalog_tests():
	var c=menu.codex
	var book=menu.builder.book
	book.draft=["amiya"]
	check(book.write_slot(0,"保留卡组"),"seed a deck slot")
	book.draft.append("chen")
	var before=FileAccess.get_sha256(folder+"interface.json")
	var prior=book.sets.duplicate(true)
	click(menu.BUTTONS[menu.CODEX])
	for i in c.Manual.TITLES.size():
		click(c.chapter_box(i))
		check(c.chapter==i,"manual chapter "+str(i))
	check(c.Manual.TERMS.size()==10 and c.Manual.MATRIX.size()==4,"glossary and combat matrix")
	click(c.TOP[1])
	check(c.gallery and c.search.visible and not c.book.ready,"catalog has no editable save")
	var ids=[]
	for i in range(5):
		click(c.group_box(i))
		ids.append_array(c.available)
		check(c.available.size()>0,"populated category "+str(i))
		for id in c.available:
			var valid=id in Book.Samples.GENERATED if i==4 else id in book.pool and book.pool[id].category==i
			check(valid,"correct catalog entry "+id)
		click(c.card_box(0))
		check(c.modal=="preview" and c.previews[c.preview_index]==c.available[0],"open full card")
		for id in c.available:
			check(c.previews[c.preview_index]==id and not c.book.pool[id].effect.is_empty(),"preview with complete effect "+id)
			key(KEY_RIGHT)
		check(c.preview_index==0,"full-card navigation wraps in category")
		key(KEY_ESCAPE)
	check(ids.size()==book.pool.size()+Book.Samples.GENERATED.size() and book.pool.size()==667,"all collectible and generated cards")
	click(c.group_box(0))
	mouse(c.grid.get_center(),true,MOUSE_BUTTON_WHEEL_DOWN)
	check(c.top>0,"wheel scrolls")
	swipe(Vector2(470,588),Vector2(470,332))
	check(c.top>300 and c.modal=="","swipe cannot open a card")
	swipe(c.thumb().get_center(),Vector2(c.track.position.x,100))
	check(c.top==0,"scroll thumb returns to first row")
	point(c.card_box(2).get_center())
	key(KEY_V)
	check(c.modal=="preview" and c.preview_index==2,"V follows the hovered tile")
	key(KEY_RIGHT)
	check(c.preview_index==3,"next full card")
	key(KEY_V)
	var p=c.card_box(1).get_center()
	touch(p,true)
	terminal.tick(g,.46)
	touch(p,false)
	check(c.modal=="preview" and c.preview_index==1,"hold consumes the release")
	tap(c.PREVIEW)
	key(KEY_S,true)
	check(c.modal=="","no save command in gallery")
	tap(c.FILTER_BOX)
	var panel=c.panel
	check(panel.catalog and not panel.boxes.has(c.OPTION) and Book.FACTIONS.size()==28,"view-only filter")
	for i in Book.FACTIONS.size():
		var box=panel.boxes[panel.GROUP+1+i]
		tap(box)
		var group=Book.FACTIONS[i]
		var count=0
		for card in book.pool.values():
			if card.category==0 and card.faction==group:count+=1
		check(panel.factions==[group] and panel.counts==[count],"faction "+group)
		tap(box)
	tap(panel.boxes[panel.GROUP+1+Book.FACTIONS.find("炎")])
	tap(panel.boxes[panel.FEE+5])
	tap(panel.boxes[c.CONFIRM])
	check(c.costs==[4] and c.factions==["炎"] and not c.available.is_empty(),"combine faction and cost")
	for id in c.available:
		check(book.pool[id].faction=="炎" and book.pool[id].cost==4,"joint filter "+id)
	tap(c.RESET_FILTERS)
	key(KEY_F,true)
	gui_key(KEY_UNKNOWN,0x963b)
	gui_key(KEY_UNKNOWN,0x6321)
	gui_key(KEY_ENTER)
	check(c.query=="阻挡" and c.available.any(func(id):return book.pool[id].name=="星熊") and c.focus==c.ADD,"IME keyword search")
	key(KEY_J)
	check(c.modal=="preview" and not c.search.visible,"keyboard opens preview")
	key(KEY_ESCAPE)
	tap(c.search_area)
	gui_key(KEY_M,109)
	check(c.searching() and not g.muted,"search does not toggle mute")
	key(KEY_ESCAPE)
	c.clear_search(g)
	tap(c.group_box(1))
	key(KEY_F)
	check(panel.boxes.has(panel.GROUP) and not panel.boxes.has(c.OPTION),"equipment filter includes factions")
	tap(panel.boxes[panel.FEE+2])
	tap(panel.boxes[c.CANCEL])
	check(c.costs.is_empty(),"cancel discards temporary filter")
	c.search.text="陈"
	c.search_changed("陈",g)
	check("chen" in c.matches_by_tab[0],"name search across tabs")
	c.search.text="无此卡牌XYZ"
	c.search_changed(c.search.text,g)
	key(KEY_V)
	check(c.available.is_empty() and c.modal=="","empty results stay safe")
	for keyword in ["冻结","灼烧","沉默"]:
		c.search.text=keyword
		c.search_changed(keyword,g)
		check(not c.available.is_empty(),"special effect alias "+keyword)
	for entry in c.Manual.TERMS:
		c.search.text=entry[0]
		c.search_changed(entry[0],g)
		check(not c.available.is_empty(),"search glossary keyword "+entry[0])
	tap(c.TOP[0])
	check(not c.search.visible and not c.gallery,"manual hides the native editor")
	tap(menu.RETURN)
	check(menu.page=="home" and menu.focus==menu.CODEX,"touch returns to home")
	check(book.draft==["amiya","chen"] and book.sets==prior and before==FileAccess.get_sha256(folder+"interface.json"),"preview, keyboard and filters cannot mutate the player's draft or file")
	check(not c.book.ready and c.book.draft.is_empty() and menu.builder.search==null,"no editable book opened")

func mix_tests():
	var box=menu.settings
	g.pref_enabled=true
	tap(menu.BUTTONS[menu.SETTINGS])
	check(box.visible and menu.page=="home" and menu.hit(menu.BUTTONS[menu.PLAY].get_center())==box.OUTSIDE,"modal intercepts home clicks")
	key(KEY_LEFT)
	check(g.master_level==9.5 and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(0)),.95),"keyboard controls live output")
	key(KEY_TAB)
	key(KEY_LEFT)
	check(g.music_level==7.5 and g.music.level==7.5,"music level immediately applied")
	var p=Vector2(box.FIRST,box.row(0).get_center().y)
	mouse(p,true)
	check(AudioServer.is_bus_mute(0),"slider zero mutes")
	point(p+Vector2(box.LENGTH*.64,0))
	check(not AudioServer.is_bus_mute(0) and is_equal_approx(g.master_level,6.4),"mouse drag adjusts the mixer in real time")
	mouse(p+Vector2(box.LENGTH*.64,0),false)
	p.y=box.row(1).get_center().y
	swipe(p,p+Vector2(box.LENGTH*.44,0))
	p.y=box.row(2).get_center().y
	swipe(p,p+Vector2(box.LENGTH*.21,0))
	check(g.dragging<0 and is_equal_approx(g.music_level,4.4) and is_equal_approx(g.effects_level,2.1),"touch drag ends and commits both channels")
	tap(box.row(3))
	var time=menu.clock
	terminal.tick(g,.25)
	check(not g.smooth_camera and menu.clock==time,"motion switch freezes animation")
	key(KEY_ESCAPE)
	check(not box.visible and menu.focus==menu.SETTINGS,"Escape closes settings only")
	g.smooth_camera=true
	g.master_level=10
	g.effects_level=8
	g.music_level=8
	g.load_preferences()
	check(not g.pref_error and not g.smooth_camera and is_equal_approx(g.master_level,6.4) and is_equal_approx(g.music_level,4.4) and is_equal_approx(g.effects_level,2.1),"shared preferences round trip")
	key(KEY_J)
	tap(menu.BUTTONS[menu.PLAY])
	check(not box.visible and menu.page=="home","outside touch closes without activating Start Duel")
	click(menu.BUTTONS[menu.SETTINGS])
	mouse(p,true)
	key(KEY_ESCAPE)
	mouse(p,false)
	check(not box.visible and g.dragging<0 and terminal.drag_id==-99,"Escape during drag cleans up")
	click(menu.BUTTONS[menu.SETTINGS])
	click(box.X_BOX)
	check(not box.visible and menu.page=="home","close control works")
	g.pref_enabled=false

func history_tests():
	var game=menu.battle
	var d=game.duel
	# Quit a live duel, then finish twelve more via real end-of-turn resolution.
	game.open(g,60)
	game.begin(g)
	key(KEY_ESCAPE)
	click(game.QUIT_YES)
	check(menu.page=="setup" and menu.records.games==0,"abandoned duel is not a result")
	key(KEY_ESCAPE)
	for i in 12:
		var leader=Book.LEADERS[i%3]
		b.book.switch_to(leader,0)
		menu.setup.level=i%4
		game.open(g,61+i)
		game.begin(g)
		var winner=0 if i<8 else 1
		d.turn=winner
		for seat in d.sides:
			seat.deck.clear()
			seat.hp=1
			seat.turns=i+1
		game.commit(g,d.PASS)
		check(d.winner==winner and game.logged,"fatigue finishes "+str(i))
		game.tick(g,.9)
		game.commit(g,d.PASS)
		check(menu.records.games==i+1 and menu.records.recent.front().rounds==i+2,"exactly one record per finish")
		game.back(g)
	var stats=Achievements.new()
	stats.read(folder+"medals.cfg")
	check(not menu.records.save_failed and stats.count==[1,1,1,0,0,10],"achievement cap independent of lifetime")
	check(stats.games==12 and stats.wins==8 and stats.level_wins==[2,2,2,2] and stats.highest()=="绝境","four difficulties persisted")
	for i in 3:
		var leader=Book.LEADERS[i]
		check(stats.leaders[leader].games==4 and stats.leaders[leader].wins==(3 if i<2 else 2),"leader "+leader)
	check(stats.recent.size()==10,"ten most recent")
	for i in stats.recent.size():
		var row=stats.recent[i]
		check(row.leader==Book.LEADERS[(11-i)%3] and row.level==(11-i)%4 and row.rounds==13-i and row.time.length()==16 and row.result==("loss" if i<4 else "win"),"newest first "+str(i))
	check(stats.config.get_value("extra","untouched","")=="keep","migration preserves unrelated entries")
	tap(menu.BUTTONS[menu.RECORDS])
	check(menu.page=="records" and menu.records.recent==stats.recent,"touch opens current history")
	tap(menu.RETURN)
	check(menu.page=="home","records return")
	# An unfinished match cannot affect counters. A draw counts as a game only.
	var draws=Achievements.new()
	var test_duel=game.Rules.new()
	var preset=Book.Samples.PRESET
	test_duel.start(["amiya","chen"],[preset,preset],42)
	draws.match_finished("cpu",false,test_duel,1)
	check(draws.games==0 and draws.recent.is_empty(),"unresolved opening ignored")
	test_duel.mulligan(0,[])
	test_duel.mulligan(1,[])
	for seat in test_duel.sides:seat.hp=0
	test_duel.settle()
	draws.match_finished("cpu",false,test_duel,1)
	check(draws.games==1 and draws.wins==0 and draws.recent[0].result=="draw" and draws.highest()=="暂无","draw counted once without a victory")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	legacy_stats()
	g=load("res://scenes/main.tscn").instantiate()
	g.prefs_path=folder+"settings.cfg"
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.pref_enabled=false
	g.muted=false
	g.apply_output()
	g.music.playback_enabled=true
	g.selected=0
	terminal=g.terminal
	menu=terminal.crossline
	b=menu.builder
	menu.records.read(folder+"medals.cfg")
	b.book.read(folder+"interface.json")
	terminal.open(g)
	menu.enter(g)
	terminal.tick(g,3.6)
	var channel=g.music.players[g.music.target]
	var playback=channel.get_stream_playback()
	navigation()
	faction_guide_tests()
	catalog_tests()
	mix_tests()
	check(g.music.current=="crossline" and channel.playing and playback!=null and channel.get_stream_playback()==playback,"tool pages keep one continuous track")
	g.music.stop()
	g.music.playback_enabled=false
	g.muted=true
	history_tests()
	key(KEY_ESCAPE)
	check(g.state=="terminal","Escape exits home")
	g.queue_free()
	await process_frame
	for file in ["partial.cfg","medals.cfg","interface.json","settings.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(folder+file))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("Crossline home assertions: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
