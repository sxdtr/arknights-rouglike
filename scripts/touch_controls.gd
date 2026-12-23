extends "res://scripts/touch_layout.gd"

const TRAVEL=63.0
const DEAD_ZONE=10.0
const KEYS=[KEY_J,KEY_U,KEY_I,KEY_O,KEY_SHIFT]
const PAUSE=Rect2(1190,5,72,60)
const MAP=Rect2(880,0,310,70)
const PAUSE_SETTINGS=Rect2(1038,72,150,56)
const PAUSE_PAGE=Rect2(1054,256,100,182)
const CENTER_HIT=Rect2(541,277,198,207)
const LIST=Rect2(640,300,414,278)
const PAUSE_OPTIONS=[Rect2(96,636,262,66),Rect2(386,636,214,66),Rect2(628,636,228,66),Rect2(884,636,300,66)]
const CANCEL=Rect2(374,428,242,74)
const CONFIRM=Rect2(664,428,242,74)
const PICK=Rect2(488,611,304,73)
const LEAVE=Rect2(250,611,204,73)
const MOUSE_ID=-2
const NONE=-1

var enabled:=OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")
var stick_id:=NONE
var stick_center:=STICK
var move:=Vector2.ZERO
var knob:=Vector2.ZERO
var held:Dictionary={} # Finger -> index into KEYS. Only J repeats.
var tap_id:=NONE
var origin:=Vector2.ZERO
var scroll_start:=0
var tap_valid:=false
var shop_target:=NONE
var shop_cost:=0

func reset():
	stick_id=NONE
	move=Vector2.ZERO
	knob=Vector2.ZERO
	held.clear()
	tap_id=NONE
	tap_valid=false

func pressed(index:int) -> bool:
	for id in held:
		if held[id]==index:return true
	return false

static func card(i:int) -> Rect2:
	return Rect2(129+i*348,260,326,246)

func button_at(p:Vector2) -> int:
	for i in CENTERS.size():
		if p.distance_to(center_at(i))<=hit_radius(i):return i
	return NONE

static func slot_rect(anchor:Vector2) -> Rect2:
	return Rect2(anchor-Vector2(52,67),Vector2(104,115))

static func door_rect(anchor:Vector2) -> Rect2:
	# Side door panels extend outwards from the edge of the floor.
	if anchor.x!=640:
		var offset=Vector2(12*signf(anchor.x-640),0)
		return Rect2(anchor+offset-Vector2(30,51),Vector2(60,102))
	var half=Vector2(54,36)
	return Rect2(anchor-half,2.0*half)

func update_stick(p:Vector2):
	knob=((p-stick_center)/scale_at(MOVE)).limit_length(TRAVEL)
	var amount=clampf((knob.length()-DEAD_ZONE)/(TRAVEL-DEAD_ZONE),0.0,1.0)
	move=knob.normalized()*amount

func handle(g,event:InputEvent) -> bool:
	if event is InputEventScreenTouch:
		enabled=true
		if event.canceled:release(g,event.index,event.position,true)
		elif event.pressed:press(g,event.index,event.position)
		else:release(g,event.index,event.position,false)
		return true
	if event is InputEventScreenDrag:
		drag(g,event.index,event.position)
		return true
	# A physical mouse may also use shop offers without enabling the touch HUD.
	if not enabled and not (g.state=="play" and g.room.kind=="shop"):return false
	# Keep real mouse navigation on hybrid devices and allow --touch previews.
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return true
	if g.state not in ["play","deck","reward","event","pause","abandon"]:return false
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:press(g,MOUSE_ID,event.position)
		else:release(g,MOUSE_ID,event.position,false)
		return true
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		drag(g,MOUSE_ID,event.position)
		return true
	return false

func press(g,id:int,p:Vector2):
	if id==stick_id or id==tap_id or held.has(id):return
	if g.hall_slide>0 and g.hit(p)!=g.HIT_BACK:return
	if enabled and not g.replace_prompt and g.state in ["deck","play"]:
		if g.state=="play":
			if g.training.active and g.training.RESET.has_point(p):
				g.route_action(KEY_E)
				return
			if PAUSE.grow(4).has_point(p) or MAP.has_point(p):
				g.route_action(KEY_TAB)
				return
			var slot=button_at(p)
			if slot>=0:
				if not pressed(slot) and not g.skill_locked(slot-1):
					held[id]=slot
					g.route_action(KEYS[slot])
				return
		var center=base(g.state=="deck")
		if center.distance_to(p)<=hit_radius(MOVE,g.state=="deck"):
			if stick_id==NONE:
				stick_id=id
				stick_center=center
				update_stick(p)
			return
	# A single independent tap may be pending while moving or holding J.
	# Purchases, destructive confirmations and menu choices commit on release.
	if tap_id!=NONE:return
	tap_id=id
	origin=p
	tap_valid=true
	if g.state=="play" and g.room.kind=="shop":
		shop_target=g.Shop.focus(g)
		shop_cost=g.refresh_price()
	if g.results.visible:
		g.results.press(p)
		g.results.update_pointer(p)
	elif g.state=="pause":
		scroll_start=g.pause_scroll
	elif g.state=="settings" and g.hit(p) in g.Settings.VOLUMES:
		g.click(p)

func drag(g,id:int,p:Vector2):
	if id==stick_id:
		update_stick(p)
		return
	if held.has(id):
		var slot=held[id]
		if center_at(slot).distance_to(p)>radius_at(slot)+28:held.erase(id)
		return
	if id!=tap_id:return
	if p.distance_to(origin)>28.0:tap_valid=false
	if g.results.visible:
		var motion=InputEventMouseMotion.new()
		motion.position=p
		g.results.handle_input(motion)
	elif g.state=="pause" and not g.pause_skills and LIST.has_point(origin):
		var end=g.pause_scroll_limit(g.pause_item_counts().size())
		g.pause_scroll=clampi(scroll_start+roundi((origin.y-p.y)/31.0),0,end)
	elif g.state=="settings" and g.dragging>=0:
		g.slide_volume(p.x)

func release(g,id:int,p:Vector2,canceled:bool):
	if id==stick_id:
		stick_id=NONE
		move=Vector2.ZERO
		knob=Vector2.ZERO
		return
	if held.erase(id):return
	if id!=tap_id:return
	tap_id=NONE
	if g.results.visible:
		var up=InputEventMouseButton.new()
		up.button_index=MOUSE_BUTTON_LEFT
		up.position=p if not canceled else Vector2(-1,-1)
		g.result_action(up)
		return
	if g.dragging>=0:
		g.finish_drag()
		return
	if canceled or not tap_valid or p.distance_to(origin)>28.0:return
	if g.hall_slide>0 and g.hit(p)!=g.HIT_BACK:return
	match g.state:
		"deck":
			if tapped(DECK_DOOR,p):
				if g.near_door():g.open_modes()
				else:g.toast("请先靠近出击舱门")
			else:g.click(p)
		"play":interact_at(g,p)
		"reward","event":
			for i in 3:
				if tapped(card(i),p):
					g.choice=i
					g.sound("step")
					return
			if tapped(PICK,p):g.route_action(KEY_ENTER)
			elif g.state=="event" and tapped(LEAVE,p):g.route_action(KEY_ESCAPE)
		"pause":
			if tapped(PAUSE_PAGE,p):
				g.flip_pause_page()
				return
			if tapped(PAUSE_SETTINGS,p):
				g.open_settings()
				return
			for i in PAUSE_OPTIONS.size():
				if tapped(PAUSE_OPTIONS[i],p):
					g.route_action([KEY_Q,KEY_M,KEY_R,KEY_ENTER][i])
					return
		"abandon":
			if tapped(CANCEL,p):g.route_action(KEY_ESCAPE)
			elif tapped(CONFIRM,p):g.route_action(KEY_ENTER)
		_:
			if g.hit(origin)==g.hit(p):g.click(p)

func tapped(box:Rect2,p:Vector2) -> bool:
	return box.has_point(origin) and box.has_point(p)

func interact_at(g,p:Vector2):
	if g.action_locked() or not g.room.cleared:return
	if g.room.kind=="shop":
		# The player may move while holding the shared purchase/refresh button.
		if shop_target!=g.Shop.focus(g) or shop_cost!=g.refresh_price():return
		if shop_target!=NONE and tapped(g.Shop.ACTION.grow(9),p):
			g.interact()
			return
		if tapped(g.Shop.MERCHANT_HIT,p):
			if shop_target==g.Shop.REFRESH:g.interact()
			else:g.toast("请先靠近坎诺特")
			return
		for i in g.room.stock.size():
			if not tapped(slot_rect(g.Shop.SLOTS[i]),p):continue
			if g.room.stock[i]==g.Shop.SOLD:return
			if i==shop_target:g.interact()
			else:g.toast("请先靠近这件商品")
			return
		if not enabled:return
	elif g.can_interact() and tapped(CENTER_HIT,p):
		if g.nearby():g.interact()
		else:g.toast("请先靠近目标")
		return
	for i in 4:
		var door=g.DOORS[i]
		if not tapped(door_rect(door),p):continue
		if g.cell+g.Plan.DIRS[i] not in g.plan:return
		if g.player.distance_to(door)<108:g.cross_door(i)
		else:g.toast("请先靠近房门")
		return
