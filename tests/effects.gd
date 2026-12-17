extends SceneTree

var g
var checks=0
var failures=0
const STEP=1.0/60

func _initialize():
	call_deferred("go")

func verify(ok,note):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",note)

func room_with_boss(floor_id,operator=0):
	g.start_run(operator)
	g.depth=floor_id
	g.next_floor()
	for p in g.plan:
		if g.plan[p].exit:
			g.enter_room(p,Vector2(480,372))
			break
	if g.boss_intro>0:g._physics_process(g.boss_intro)
	g.hurt_time=0
	return g.enemies[0]

func patriot():
	var e=room_with_boss(15)
	g.strike(e,e.max*0.55,g.Damage.TRUE)
	e.stun=0
	g.boss_attack(e)
	var mark=g.warnings.back()
	verify(mark.type=="投枪" and mark.p==g.player and mark.life>1.0,"sky throw telegraph")
	g.bullets.clear()
	g.player.y+=130
	g.hazards_tick(0.55)
	verify(mark.p!=g.player and mark.time>0,"fixed sky target")
	g.hazards_tick(1.01)
	verify(g.fx.any(func(f):return f.kind=="spear" and f.p==mark.p),"fissures")
	verify(g.armor==g.max_armor,"dodge the marked circle")
	g.player=Vector2(480,372)
	g.boss_attack(e)
	var w=g.warnings.back()
	verify(w.type=="直投" and w.dir==Vector2.LEFT,"alternating straight throw")
	g.foes_tick(0.2)
	verify(e.p==w.source,"fixed launch point")
	g.hazards_tick(0.7)
	verify(g.bullets.size()==1 and g.bullets[0].style=="javelin" and g.bullets[0].p==w.source,"release on cue")
	var start=g.player
	g.hazards_tick(0.81)
	verify(is_equal_approx(g.player_stun,2.0) and g.armor==g.max_armor-3 and g.bullets.is_empty(),"swept collision and stun")
	g.state="pause"
	g._physics_process(0.75)
	verify(g.player_stun==2.0 and g.player==start,"pause freezes knockback")
	g.state="play"
	g.attack()
	g.cast(0)
	verify(g.skill_cd[0]==0 and g.bullets.is_empty() and g.attack_time==0,"stunned attack lock")
	for i in 117:g.player_tick(STEP)
	verify(g.player_stun>0 and start.x-g.player.x>220 and g.player.x>g.FIELD.position.x,"knockback and duration")
	for i in 4:g.player_tick(STEP)
	g.cast(0)
	verify(g.player_stun==0 and g.buffs[0]>0,"stun ends")
	e=room_with_boss(15)
	e.second=true
	e.step=1
	g.boss_attack(e)
	g.player.y+=130
	g.hazards_tick(0.7)
	for i in 90:g.hazards_tick(STEP)
	verify(g.wall_shake>0 and g.player_stun==0 and g.fx.any(func(f):return f.kind=="impact"),"evade and hit wall")
	g.smooth_camera=true
	g._process(STEP)
	verify(not g.position.is_zero_approx(),"camera reacts")
	g.smooth_camera=false
	g._process(STEP)
	verify(g.position.is_zero_approx(),"motion off")
	g.shield=true
	g.projectile(g.player+Vector2.LEFT*30,Vector2.RIGHT,670,17,false,g.GOLD,13)
	g.bullets.back().style="javelin"
	g.hazards_tick(0.08)
	verify(not g.shield and g.player_stun==0 and g.armor==g.max_armor,"shield blocks hit")

func attacks():
	g.start_run(0)
	var e=g.enemies[0]
	e.kind=1
	g.foe_attack(e)
	verify(not g.bullets.is_empty() and g.bullets.all(func(b):return b.style=="arrow"),"archer")
	for pair in [[9,"arrow"],[12,"ice"],[18,"fire"]]:
		e=room_with_boss(pair[0])
		g.boss_attack(e)
		verify(not g.bullets.is_empty() and g.bullets.all(func(b):return b.style==pair[1]),pair[1])
		g.bullets.clear()
		g.hazards_tick(1.5)
		if pair[0]!=9:
			var style="shatter" if pair[0]==12 else "inferno"
			verify(g.fx.any(func(f):return f.kind==style),style)
	e=room_with_boss(3,1)
	g.aim=Vector2.RIGHT
	verify(g.in_slash(g.player+Vector2.RIGHT*91,0) and not g.in_slash(g.player+Vector2.RIGHT*92,0),"80 percent reach")
	var half=acos(-0.22)-deg_to_rad(45.0)
	verify(g.in_slash(g.player+Vector2.from_angle(half-0.01)*60,0) and not g.in_slash(g.player+Vector2.from_angle(half+0.01)*60,0),"90 degrees narrower")
	for offset in [Vector2(70,0),Vector2(-70,0),Vector2(0,70),Vector2(110,0)]:
		g.projectile(g.player+offset,Vector2.LEFT,200,1,false,g.RED)
	g.projectile(g.player+Vector2(60,0),Vector2.RIGHT,200,1,true,g.WHITE)
	g.attack()
	verify(g.bullets.size()==4 and g.bullets.back().ally and not g.bullets.any(func(b):return b.p==g.player+Vector2(70,0)),"clear only front enemy shots")
	e.p=g.player+Vector2.RIGHT*(171+e.r+1)
	g.cast(0)
	verify(e.stun==0 and g.skill_cd[0]==0,"out of reach does not start cooldown")
	e.p.x-=2
	g.cast(0)
	verify(e.stun==2 and g.skill_cd[0]==10,"extended sheath reach and cooldown")
	g.cast(1)
	verify(g.fx.any(func(f):return f.kind=="lane"),"blade lane")
	g.cast(2)
	for i in 56:g.special_tick(STEP)
	verify(g.fx.filter(func(f):return f.kind=="cut").size()==9 and g.fx.any(func(f):return f.kind=="finisher"),"nine cuts and one finisher")
	e=room_with_boss(3,2)
	g.cast(1)
	for i in 9:g._physics_process(STEP)
	verify(g.eye_history.is_empty(),"no red trail under coordination")
	g.cast(2)
	for i in 15:g._physics_process(STEP)
	verify(g.eye_history.size()==11 and g.eye_history[0]!=g.eye_history[10],"moving eye trail")
	g.buffs[2]=0.001
	g._physics_process(STEP)
	verify(g.eye_history.is_empty() and not g.mon.is_empty(),"aura remains after meltdown expires")
	g.start_run(0)
	g.cast(1)
	verify(g.amiya_cast>0,"sigil active")
	g._physics_process(STEP)
	g.enter_room(g.cell,g.CENTER)
	verify(g.amiya_cast==0 and g.eye_history.is_empty() and g.wall_shake==0,"clear transient effects")

func economy():
	g.start_run(1)
	g.room.stock=[-1,0,0,0,0,0]
	var t0=g.D.item_tier(0)
	var base0=g.D.TIER_BASE_PRICES[t0]
	verify(g.coins==10 and g.shop_price(1)==base0 and g.shop_price(0)==4,"initial economy")
	var previous=[0,0]
	for i in range(1,19):
		g.depth=i
		var next=[g.shop_price(1),g.shop_price(0)]
		verify(next[0]==base0+i-1 and next[1]>=previous[1] and next[0]==g.shop_price(5),"relic price rises every floor")
		previous=next
	verify(previous==[base0+17,8],"final prices")
	for tier in 5:
		g.room.stock[1]=g.tier_pools[tier][0]
		verify(g.shop_price(1)==g.D.TIER_BASE_PRICES[tier]+17,"floor 18 tier "+str(tier))
		g.rstats.discount=0.2
		verify(g.shop_price(1)==roundi((g.D.TIER_BASE_PRICES[tier]+17)*0.8),"discount after floor premium")
		g.rstats.discount=0.0
	g.hp=g.max_hp-3
	for roll in 100:g.box_reward(g.CENTER,roll)
	verify(g.coins==20 and g.hp==g.max_hp-1 and g.fx.filter(func(f):return f.kind=="medkit").size()==1,"10 coin and 1 medical outcomes per 100")
	g.box_reward(g.CENTER,0)
	verify(g.hp==g.max_hp,"no overheal")
	for i in g.BOX_LAYOUTS.size():
		g.room.layout=i
		g.enter_room(g.cell,g.CENTER)
		verify(g.crates.size()>=8 and g.crates.all(func(p):return p.distance_to(g.player)>86),"more boxes with clear spawn")
	var box=g.crates[0]
	g.break_box(box)
	var seed_after=g.rng.state
	g.break_box(box)
	verify(box not in g.crates and seed_after==g.rng.state,"single roll per destruction")
	for p in g.plan:
		if g.plan[p].kind=="shop":
			g.enter_room(p,g.CENTER)
			break
	var shop_cell=g.cell
	verify(g.room.stock.size()==6 and g.room.stock[0]==-1,"one medkit and five relics")
	for i in g.room.stock.size():
		var id=g.room.stock[i]
		verify(g.room.stock.count(id)==1 and (i==0 or id>=0),"stock is distinct")
		g.player=g.Shop.SLOTS[i]
		verify(g.Shop.nearest_slot(g)==i,"each display owns its interaction position")
	g.room.stock[1]=0
	var price=g.shop_price(1)
	var med=g.shop_price(0)
	g.coins=price+med-1
	g.player=g.Shop.SLOTS[1]+Vector2.RIGHT*(g.Shop.REACH+1)
	g.interact()
	verify(g.room.stock[1]==0 and g.coins==price+med-1,"out of reach")
	g.player=g.Shop.SLOTS[1]
	g.interact()
	verify(g.coins==med-1 and g.room.stock[1]==-2 and g.state=="play","late item price")
	g.player=g.Shop.SLOTS[0]
	g.hp-=2
	g.interact()
	verify(g.coins==med-1 and g.hp==g.max_hp-2 and g.room.stock[0]==-1,"insufficient funds")
	g.coins+=1
	g.hp=g.max_hp
	g.interact()
	verify(g.coins==med and g.room.stock[0]==-1,"full health keeps the medkit")
	g.hp-=2
	g.interact()
	verify(g.coins==0 and g.hp==g.max_hp and g.room.stock[0]==-2,"late medkit price")
	var after=g.room.stock.duplicate()
	g.enter_room(Vector2i.ZERO,g.CENTER)
	g.enter_room(shop_cell,g.CENTER)
	verify(g.room.stock==after,"re-entry retains sales and unsold relics")
	var rand_before=g.rng.state
	g.coins=2
	g.interact()
	verify(g.coins==2 and g.room.stock==after and g.refresh_price()==3 and g.rng.state==rand_before,"failed refresh costs nothing and rolls nothing")
	g.coins=12
	g.rstats.discount=0.5
	for fee in [3,4,5]:
		var before=g.coins
		g.interact()
		verify(g.coins==before-fee and g.refresh_price()==fee+1,"fixed refresh fee and next price")
		verify(g.room.stock[0]==g.Shop.SOLD and g.room.stock.size()==6,"medkit stays sold and five slots refill")
		for id in g.room.stock.slice(1):
			verify(id>=0 and id not in after and id not in g.inventory and g.room.stock.count(id)==1,"fresh unique unowned relic")
		after=g.room.stock.duplicate()
		g.enter_room(Vector2i.ZERO,g.CENTER)
		g.enter_room(shop_cell,g.CENTER)
		verify(g.room.stock==after and g.refresh_price()==fee+1,"revisiting keeps price and display")
	g.depth=2
	g.next_floor()
	for p in g.plan:
		if g.plan[p].kind=="shop":
			g.enter_room(p,g.CENTER)
			break
	verify(g.refresh_price()==3 and g.room.stock[0]==g.Shop.MEDKIT,"new floor starts at three and restocks medkit")

func treasure():
	g.start_run(0)
	for p in g.plan:
		if g.plan[p].kind=="treasure":
			g.enter_room(p,g.CENTER)
			break
	g.rng.seed=21945
	var amounts={}
	var cash=0
	for i in 512:
		g.inventory.clear()
		g.room.used=false
		g.coins=0
		g.fx.clear()
		g.interact()
		if g.state=="play":
			cash+=1
			amounts[g.coins]=true
			verify(g.coins>=8 and g.coins<=15 and g.inventory.is_empty() and g.options.is_empty(),"cash chest is always 8 to 15")
		else:
			verify(g.state=="reward" and g.options.size()==3 and g.inventory.is_empty() and g.coins==0,"three choices before any pickup")
			for id in g.options:verify(g.options.count(id)==1,"distinct chest choices")
			g.choice=i%3
			var selected=g.options[g.choice]
			g.confirm_option()
			g.confirm_option()
			verify(g.state=="play" and g.options.is_empty() and g.inventory==[selected],"only selected collectible awarded once")
		var after=g.rng.state
		g.interact()
		verify(g.room.used and g.rng.state==after,"second interaction does not reroll")
	verify(amounts.size()==8 and cash>=216 and cash<=296,"both treasure outcomes and all eight coin amounts")
	print("Cash chests: ",cash," / 512")

func elite_reward():
	g.start_run(1)
	g.room.kind="elite"
	g.room.stock=[-1,5,6,7,8,9]
	g.inventory=[1,2,3]
	g.enemies.clear()
	var pos=g.cell
	g._physics_process(STEP)
	verify(g.room.cleared and g.state=="reward" and g.coins==17 and g.choice==0,"elite coins delivered before choice")
	verify(g.options.size()==3 and g.inventory==[1,2,3],"elite presents three cards")
	for id in g.options:
		verify(id not in g.inventory and id not in g.room.stock and g.options.count(id)==1,"elite excludes owned and displayed relics")
	var time=g.run_time
	g.game_key(KEY_ESCAPE)
	g._physics_process(STEP)
	verify(g.state=="reward" and time==g.run_time,"reward cannot be dismissed and freezes combat")
	g.game_key(KEY_LEFT)
	var selected=g.options[2]
	g.game_key(KEY_E)
	verify(g.state=="play" and g.options.is_empty() and g.inventory==[1,2,3,selected],"third elite card by keyboard")
	var cash=g.coins
	g.enter_room(pos,g.CENTER)
	g._physics_process(STEP)
	verify(g.state=="play" and g.coins==cash and g.inventory.size()==4,"cleared elite never rolls again")

func go():
	g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.rng.seed=3495
	patriot()
	attacks()
	economy()
	treasure()
	elite_reward()
	print("Effects and economy checks: ",checks,"  Failures: ",failures)
	quit(int(failures>0))
