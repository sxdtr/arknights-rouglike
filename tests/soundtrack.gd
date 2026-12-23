extends SceneTree

# Drive the normal mixer into an isolated bus on the dummy audio driver.
# Check decoded samples as well as track selection and playback continuity.
var g
var bgm
var capture=AudioEffectCapture.new()
var bus_index:int
var failures=0
var checks=0
var heard=[]

func _initialize():
	call_deferred("go")

func check(ok,note):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",note)

func press(key):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=key
	g._input(event)

func active():
	return bgm.players[bgm.target]

func verify_loop(key):
	var player=active()
	player.seek(player.stream.get_length()-0.07)
	await create_timer(0.32).timeout
	check(player.playing and player.get_playback_position()<1.0,key+" native MP3 loop")

func verify_cards():
	var menu=g.terminal.crossline
	var table=menu.battle
	var selection=active().get_stream_playback()
	press(KEY_A)
	press(KEY_A)
	check(g.terminal.MODES[g.terminal.mode]==g.terminal.CROSSLINE and active().get_stream_playback()==selection,"preview keeps terminal music")
	press(KEY_ENTER)
	check(menu.page=="intro" and bgm.current=="crossline","music starts on the rook animation")
	bgm._process(.18)
	press(KEY_ESCAPE)
	check(g.state=="terminal" and bgm.current=="selection" and active().get_stream_playback()==selection,"cancel intro reverses the fade")
	bgm._process(1)
	press(KEY_ENTER)
	await verify_track("crossline")
	var lobby=active().get_stream_playback()
	g.terminal.tick(g,menu.intro.END+.1)
	check(menu.page=="home" and active().get_stream_playback()==lobby,"intro continues on card home")
	menu.activate(g,menu.MEDALS)
	check(menu.page=="achievements" and active().get_stream_playback()==lobby,"achievement music")
	press(KEY_ESCAPE)
	menu.activate(g,menu.DECK)
	check(menu.page=="deck_editor" and active().get_stream_playback()==lobby,"deck music")
	press(KEY_ESCAPE)
	menu.activate(g,menu.PLAY)
	press(KEY_2)
	check(menu.page=="setup" and active().get_stream_playback()==lobby,"difficulty music")
	await verify_loop("crossline")
	# Seeking to the loop boundary may replace the engine's playback handle.
	lobby=active().get_stream_playback()
	press(KEY_ENTER)
	check(menu.page=="duel" and table.duel.opening and bgm.current=="crossline_battle","battle music starts with the opening hand")
	bgm._process(.18)
	press(KEY_ESCAPE)
	check(menu.page=="setup" and active().get_stream_playback()==lobby,"cancel opening reverses the fade")
	bgm._process(1)
	press(KEY_ENTER)
	await verify_track("crossline_battle")
	var battle=active().get_stream_playback()
	table.begin(g)
	if table.duel.turn==0:press(KEY_E)
	check(not table.duel.opening and table.duel.turn==1 and active().get_stream_playback()==battle,"keep music through mulligan and CPU turn")
	press(KEY_ESCAPE)
	check(table.confirm_exit and active().get_stream_playback()==battle,"exit dialog keeps battle music")
	press(KEY_ESCAPE)
	g.sync_music()
	check(not table.confirm_exit and active().get_stream_playback()==battle,"resume without restarting")
	await verify_loop("crossline_battle")
	press(KEY_ESCAPE)
	table.tap(g,Vector3i(table.LEAVE,0,0))
	check(menu.page=="setup" and bgm.current=="crossline","leaving table restores card music")
	bgm._process(1)
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	bgm._process(1)
	check(g.state=="terminal" and bgm.current=="selection" and active().playing,"exiting card mode restores terminal music")
	press(KEY_D)
	press(KEY_D)

func verify_contract():
	var terminal=g.terminal
	var selection=active().get_stream_playback()
	var opened=g.cc.opened
	press(KEY_D)
	g.cc.opened=false
	press(KEY_ENTER)
	check(g.state=="terminal" and active().get_stream_playback()==selection,"locked contract keeps terminal music")
	g.cc.opened=true
	press(KEY_ENTER)
	check(g.state=="cc_theme","contract theme")
	await verify_track("cc_lobby")
	await verify_loop("cc_lobby")
	var lobby=active().get_stream_playback()
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	press(KEY_ENTER)
	check(g.state=="cc_tree" and active().get_stream_playback()==lobby,"contract selection keeps lobby music")
	terminal.activate(g,terminal.START)
	bgm._process(1)
	check(g.cc.active and bgm.current=="theme_5_boss","contract switches to combat")
	g._physics_process(g.BOSS_INTRO_TIME)
	g.hp=0
	g._physics_process(0.016)
	bgm._process(1)
	check(g.state=="cc_result" and bgm.current=="cc_lobby","contract results restore lobby music")
	lobby=active().get_stream_playback()
	press(KEY_ESCAPE)
	check(g.state=="cc_tree" and active().get_stream_playback()==lobby,"contract results to terms")
	terminal.activate(g,terminal.START)
	press(KEY_ESCAPE)
	press(KEY_R)
	press(KEY_ENTER)
	check(g.state=="cc_tree" and bgm.current=="cc_lobby","abandon contract restores lobby music")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	bgm._process(1)
	check(g.state=="terminal" and bgm.current=="selection","leaving contract restores terminal music")
	g.cc.opened=opened
	press(KEY_A)

func verify_joint():
	var party=g.joint
	press(KEY_D)
	press(KEY_D)
	check(bgm.current=="selection","joint preview keeps terminal music")
	press(KEY_ENTER)
	check(g.state=="joint" and party.page=="cover","joint action lobby")
	await verify_track("joint_lobby")
	await verify_loop("joint_lobby")
	var lobby=active().get_stream_playback()
	party.activate("play")
	party.activate("radar3")
	check(party.page=="address" and active().get_stream_playback()==lobby,"join form keeps lobby music")
	party.back()
	party.activate("radar0")
	check(party.page=="wheel" and active().get_stream_playback()==lobby,"host form keeps lobby music")
	# Prepare two seats locally without opening a network listener.
	party.net.seat=1
	party.locked_level=0
	party.picked[0]=0
	party.picked[1]=2
	party.ready[1]=true
	party.go("room")
	check(party.can_start() and active().get_stream_playback()==lobby,"joint room keeps lobby music")
	party.launch()
	bgm._process(1)
	check(party.page=="fight" and bgm.current=="theme_1_field","joint field switches to area music")
	party.finish({"cleared":0,"depth":1,"win":false,"rows":[]})
	bgm._process(1)
	check(party.page=="result" and bgm.current=="joint_lobby","joint results restore lobby music")
	lobby=active().get_stream_playback()
	party.activate("finish")
	check(party.page=="radar" and active().get_stream_playback()==lobby,"results to joint lobby without restart")
	press(KEY_ESCAPE)
	press(KEY_ESCAPE)
	bgm._process(1)
	check(g.state=="terminal" and bgm.current=="selection","leaving joint action restores terminal music")
	press(KEY_A)
	press(KEY_A)

func verify_track(key):
	bgm._process(1.0)
	var player=active()
	check(bgm.current==key and player.playing,key+" selected")
	check(not bgm.players[1-bgm.target].playing,key+" fade completed")
	if not player.stream:
		check(false,key+" stream loaded")
		return
	check(player.stream.resource_path=="res://audio/music/%s.mp3"%key,key+" resource")
	check(player.stream is AudioStreamMP3 and player.stream.loop and player.stream.get_length()>60,key+" loop and duration")
	check(is_equal_approx(player.volume_db+bgm.LUFS[key],bgm.TARGET_LUFS),key+" volume trim")
	player.seek(24.0)
	await create_timer(0.065).timeout
	capture.clear_buffer()
	await create_timer(0.135).timeout
	var samples=capture.get_buffer(capture.get_frames_available())
	var peak=0.0
	for frame in samples:peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	check(samples.size()>256 and peak>0.0001,key+" decoded audio")
	if peak>0.0001 and player.stream.resource_path=="res://audio/music/%s.mp3"%key:heard.append(key)

func go():
	bus_index=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus_index,"MusicTest")
	capture.buffer_length=1.0
	AudioServer.add_bus_effect(bus_index,capture)
	g=load("res://scenes/main.tscn").instantiate()
	bgm=g.music
	bgm.playback_enabled=true
	root.add_child(g)
	g.set_physics_process(false)
	g.pref_enabled=false
	g.muted=true
	g.rng.seed=8866
	for player in bgm.players:player.bus="MusicTest"
	await verify_track("title")
	var original=active().get_stream_playback()
	g.title_action(2)
	g.adjust(0,0,0)
	check(bgm.level==0 and active().volume_linear<0.00001,"music off")
	g.adjust(0,0,8)
	g.back()
	check(active().get_stream_playback()==original,"settings continuous")
	g.title_action(0)
	bgm._process(0.18)
	check(bgm.players.all(func(p):return p.playing and p.volume_linear>0.001),"crossfade")
	g.adjust(0,0,0)
	check(bgm.players.all(func(p):return p.volume_linear<0.00001),"both channels muted")
	g.adjust(0,0,8)
	g.back()
	check(bgm.current=="title" and active().get_stream_playback()==original,"reverse fade")
	g.title_action(0)
	await verify_track("selection")
	original=active().get_stream_playback()
	press(KEY_A)
	g._process(0.5)
	check(g.hall=="lungmen" and active().get_stream_playback()==original,"Lungmen continues selection music")
	press(KEY_A)
	g._process(0.5)
	check(g.hall=="yan" and active().get_stream_playback()==original,"Yan continues selection music")
	press(KEY_D)
	g._process(0.5)
	check(g.hall=="lungmen" and active().get_stream_playback()==original,"Yan return keeps selection music")
	press(KEY_D)
	g._process(0.5)
	check(g.hall==g.Halls.HOME and active().get_stream_playback()==original,"east passage keeps selection music")
	press(KEY_D)
	g._process(0.5)
	check(g.hall=="penguin" and active().get_stream_playback()==original,"safehouse continues selection music")
	press(KEY_D)
	g._process(0.5)
	check(g.hall=="siracusa" and active().get_stream_playback()==original,"Siracusa continues selection music")
	press(KEY_A)
	g._process(0.5)
	check(g.hall=="penguin" and active().get_stream_playback()==original,"workshop return keeps selection music")
	press(KEY_A)
	g._process(0.5)
	check(g.hall==g.Halls.HOME and active().get_stream_playback()==original,"return to ship keeps selection music")
	g.profile(2)
	g.deploy()
	check(active().get_stream_playback()==original,"same music throughout deck")
	g.deck_pos=g.DOOR
	press(KEY_E)
	check(g.state=="terminal" and active().get_stream_playback()==original,"continuous through mode choice")
	await verify_cards()
	await verify_contract()
	await verify_joint()
	press(KEY_ENTER)
	check(g.state=="play" and g.depth==1,"entry")
	for zone in 6:
		var theme="theme_%d_"%(zone+1)
		check(g.zone==zone and g.depth==zone*3+1,"theme entry")
		await verify_track(theme+"field")
		original=active().get_stream_playback()
		for stage in [1,2,3]:
			check(g.D.floor_in_theme(g.depth)==stage and g.zone==zone,"stage")
			var dest
			for p in g.plan:
				if g.plan[p].exit:
					dest=p
				else:
					g.enter_room(p,g.CENTER)
					if g.room.kind=="shop":
						g.player=g.Shop.SLOTS[0]
						g.hp=g.max_hp-1
						g.coins=g.shop_price(0)
						press(KEY_E)
						check(g.state=="play" and g.room.stock[0]==g.Shop.SOLD and g.coins==0,"purchase keeps exploration active")
					check(active().get_stream_playback()==original,"ordinary rooms keep playing")
			g.enter_room(dest,g.CENTER)
			if stage<3:
				check(g.room.kind=="exit" and active().get_stream_playback()==original,"ordinary exit")
				g.interact()
			else:
				check(g.room.kind=="boss" and not g.can_interact(),"boss locked")
				await verify_track(theme+"boss")
				var playing=active().get_stream_playback()
				press(KEY_TAB)
				press(KEY_ESCAPE)
				check(active().get_stream_playback()==playing,"pause continuity")
				if zone==5:await verify_loop(theme+"boss")
				g._physics_process(g.BOSS_INTRO_TIME)
				for e in g.enemies:g.strike(e,99999,g.Damage.TRUE)
				g._physics_process(0.016)
				check(g.state=="reward" and bgm.current==theme+"field","clear returns to field")
				g.confirm_option()
				g.enter_room(dest,g.CENTER)
				check(bgm.current==theme+"field","cleared boss room")
				g.interact()
	check(g.state=="win" and g.depth==18,"18-floor finish")
	press(KEY_ENTER)
	check(bgm.current=="selection","results to deck")
	g.back()
	check(bgm.current=="title","deck to title")
	check(heard.size()==bgm.LUFS.size(),"all registered tracks produce audio")
	print("Music checks: ",checks,"  Tracks decoded: ",heard.size(),"  Failures: ",failures)
	bgm.stop()
	await create_timer(0.12).timeout
	g.free()
	AudioServer.remove_bus(bus_index)
	quit(int(failures>0))
