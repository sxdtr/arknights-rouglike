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
	if peak>0.0001:heard.append(key)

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
				if zone==5:
					active().seek(active().stream.get_length()-0.07)
					await create_timer(0.32).timeout
					check(active().playing and active().get_playback_position()<1.0,"native MP3 loop")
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
	check(heard.size()==14,"all 14 tracks produce audio")
	print("Music checks: ",checks,"  Tracks decoded: ",heard.size(),"  Failures: ",failures)
	bgm.stop()
	await create_timer(0.12).timeout
	g.free()
	AudioServer.remove_bus(bus_index)
	quit(int(failures>0))
