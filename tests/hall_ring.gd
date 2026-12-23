extends SceneTree

const ROUTE=["yan","lungmen","rhodes","penguin","siracusa",
	"higashi","ursus","ursus_students","iberia","kazimierz","columbia","karlan",
	"tara","babel","laterano","glasgow","hunters","minos","victoria","leithanien",
	"rhine","sargon","sami","kjerag","aegir","rimbilliton","blacksteel"]
var g
var failures=0
var checks=0

func _initialize():
	call_deferred("run")

func check(value,what):
	checks+=1
	if not value:
		printerr("FAIL: ",what," in ",g.hall)
		failures+=1

func press(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func tap(p):
	for down in [true,false]:
		var event=InputEventScreenTouch.new()
		event.position=p
		event.index=1
		event.pressed=down
		g._input(event)

func check_room(index):
	var id=ROUTE[index]
	var rooms=g.Halls.ROOMS
	var room=rooms[id]
	check(g.hall==id and g.guides_visible(),"expected "+id)
	check(room.links=={-1:ROUTE[index-1],1:ROUTE[(index+1)%ROUTE.size()]},"two neighbours")
	var texture=g.hall_texture(id)
	check(texture!=null and texture.get_size()==Vector2(1672,941),"texture size")
	check(g.visitor_art.size()<=2,"bounded texture cache")
	check(not room.lights.is_empty(),"ambient lights")
	for light in room.lights:
		check(g.SCREEN.has_point(light[0]) and light[1]>0 and light[3]>0,"visible light")
	var cursor=id
	for j in 13:
		if cursor==g.Halls.HOME:break
		cursor=rooms[cursor].links[g.Halls.return_side(cursor)]
	check(cursor==g.Halls.HOME,"short return path")
	for side in [-1,1]:
		var lines=g.Halls.guide_lines(id,side)
		var area=g.Halls.guide_rect(side,id)
		for j in lines.size():
			if lines[j].is_empty():continue
			var center=g.Halls.text_center(side,j,id)
			check(area.has_point(center) and g.hit(center)==(g.HIT_LEFT if side<0 else g.HIT_RIGHT),"guide text")
	if id=="higashi":
		check(g.roster().keys()==range(22,25) and g.selected==g.D.SAGA,"Higashi residents")
		press(KEY_S)
		check(g.selected==g.D.HARUKA,"select Haruka")
	elif id=="ursus":
		check(g.roster().keys()==range(25,30) and g.selected==g.D.TALULAH,"five Ursus residents")
		press(KEY_S)
		check(g.selected==g.D.TOSKA,"select Toska")
	elif id=="ursus_students":
		check(g.roster().keys()==[g.D.ZIMA,g.D.ROSA] and g.selected==g.D.ZIMA,"Student Union residents")
		press(KEY_S)
		check(g.selected==g.D.ROSA,"select Rosa")
		check(g.roster()[g.D.ZIMA]==Vector2(357,345) and g.roster()[g.D.ROSA]==Vector2(849,455),"student floor anchors")
		for touch in [false,true]:
			g.touch.enabled=touch
			var point=g.roster()[g.D.ZIMA]-Vector2(0,56)
			if touch:tap(point)
			else:g.click(point)
			g.tick_camera(1)
			check(g.state=="profile" and g.selected==g.D.ZIMA,"student profile")
			for j in [1,0]:
				var box=g.profile_arrow(j)
				check(g.hit(box.get_center())==j+1 and g.hit([g.PREV,g.NEXT][j].get_center())==-1,"student controls clear weapon")
				if touch:tap(box.get_center())
				else:g.click(box.get_center())
				g.tick_camera(1)
				check(g.selected==[g.D.ZIMA,g.D.ROSA][j],"cycle students")
			press(KEY_ESCAPE)
			g.tick_camera(1)
			check(g.state=="select" and g.hall=="ursus_students","return to students")
		g.touch.enabled=false
	elif id in ["iberia","kazimierz"]:
		var spots=[Vector2(327,352),Vector2(848,363),Vector2(419,618),Vector2(666,614)]
		var start=g.D.LODESTAR
		if id=="kazimierz":
			start=g.D.MLYNAR
			spots=[Vector2(294,329),Vector2(835,330),Vector2(982,325),Vector2(344,610),Vector2(505,617)]
		check(g.roster().keys()==range(start,start+spots.size()) and g.selected==start,id+" resident order")
		for j in spots.size():
			var hero=start+j
			check(g.roster()[hero]==spots[j],"marked deck anchor "+str(j))
			press(KEY_1+j)
			g.tick_camera(1)
			check(g.selected==hero and g.state=="profile",id+" keyboard "+str(j))
			press(KEY_ESCAPE)
			g.tick_camera(1)
			g.touch.enabled=j%2==1
			if g.touch.enabled:tap(spots[j]-Vector2.DOWN*56)
			else:g.click(spots[j]-Vector2.DOWN*56)
			g.tick_camera(1)
			check(g.state=="profile" and g.selected==hero,"open profile "+str(j))
			press(KEY_ESCAPE)
			g.tick_camera(1)
			g.touch.enabled=false
	elif index>=10:
		check(g.roster().is_empty() and g.selected==-1,"no additional operators")
		press(KEY_ENTER)
		press(KEY_1)
		press(KEY_W)
		check(g.state=="select" and g.selected==-1,"no phantom selection")

func click_close():
	var event=InputEventMouseButton.new()
	event.position=g.CROSS.get_center()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	g._input(event)
	event.pressed=false
	g._input(event)

func check_close(id,sliding):
	# Exit with identical camera and touch state, including rooms with no residents.
	for control in ["Esc","mouse","touch","system"]:
		g.smooth_camera=sliding
		g.touch.enabled=control=="touch"
		g.title_action(0)
		g.hall=id if not sliding else g.Halls.ROOMS[id].links[-1]
		g.selected=g.hall_selection()
		if sliding:
			press(KEY_D)
			g._process(0.04)
			check(g.hall_slide>0 and g.hit(g.passage_sign(-1).get_center())==-1,"only close enabled during pan")
		check(g.state=="select" and g.hall==id and g.hit(g.CROSS.get_center())==g.HIT_BACK,"visible close target")
		match control:
			"Esc":press(KEY_ESCAPE)
			"mouse":click_close()
			"touch":tap(g.CROSS.get_center())
			"system":g._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(g.state=="title" and g.hall==id and g.menu_item==0,control+" closes in one step")
		check(g.hall_slide==0 and g.focus==0 and g.opening==0 and g.hover==-1 and g.pending_pointer.x<0,control+" resets navigation")
		g._process(0.5)
		check(g.state=="title" and g.hall==id,control+" no deferred hall switch")
	g.touch.enabled=false

func run():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	g.set_process(false)
	g.set_physics_process(false)
	g.checkpoint.path=""
	g.muted=true
	g.smooth_camera=false
	g.title_action(0)
	g.opening=0
	check(g.Halls.ROOMS.keys()==ROUTE,"complete ordered route")
	var home=ROUTE.find(g.Halls.HOME)
	for i in ROUTE.size():
		check_room((home+i)%ROUTE.size())
		press(KEY_D)
	check(g.hall==g.Halls.HOME and g.selected==0,"one clockwise lap")
	g.touch.enabled=true
	g.smooth_camera=true
	for i in ROUTE.size():
		var prev=g.hall
		tap(g.passage_sign(-1).get_center())
		check(g.previous_hall==prev and g.hall_slide>0 and not g.guides_visible(),"touch slide")
		g._process(0.5)
		check(g.hall==ROUTE[posmod(home-i-1,ROUTE.size())],"counterclockwise lap")
	g.touch.enabled=false
	g.smooth_camera=false
	press(KEY_1)
	g.tick_camera(1)
	press(KEY_ENTER)
	g.tick_camera(1)
	for i in ROUTE.size():
		g.deck_pos=Vector2(1115,464)
		press(KEY_E)
		check(g.hall==ROUTE[(home+i+1)%ROUTE.size()] and g.selected==0 and g.near_passage()==0,"visitor entry")
		g.deck_pos=Vector2(640,265)
		press(KEY_E)
		check(g.state=="terminal" and g.selected==0,"door opens mode terminal")
		press(KEY_ESCAPE)
		check(g.state=="deck","terminal returns to visitor")
	g.back()
	press(KEY_A)
	press(KEY_A)
	press(KEY_A)
	g.click(g.CROSS.get_center())
	check(g.state=="title","visitor hall closes directly")
	for id in ROUTE:
		check_close(id,false)
		check_close(id,true)
	g.title_action(0)
	check(g.hall==g.Halls.HOME and g.state=="select","fresh start still opens Rhodes")
	print("Hall ring checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
