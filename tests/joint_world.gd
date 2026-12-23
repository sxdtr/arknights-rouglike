extends SceneTree
const World=preload("res://scripts/joint/world.gd")
const Codec=preload("res://scripts/joint/codec.gd")
const D=preload("res://scripts/data.gd")
var errors=0
var biggest=0
var encoder=Codec.new()
var decoder=Codec.new()
func check(ok,label):
	if not ok:
		errors+=1
		printerr("FAIL ",label)

func _initialize():
	call_deferred("run")

func run():
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.muted=true
	for first in range(0,D.HEROES.size(),4):
		# Rotate through the beginning to exercise a partial last row too.
		var roster=[]
		for j in 4:roster.append((first+j)%D.HEROES.size())
		var world=World.new()
		world.begin(roster,8,g.tier_pools)
		var a=world.members[1]
		var b=world.members[2]
		var c=world.members[3]
		var d=world.members[4]
		check(a.enemies.size()>=5 and is_same(a.enemies,b.enemies) and is_same(c.bullets,d.bullets),"shared mobs")
		check(a.difficulty.level==8 and b.difficulty.level==8 and not is_same(a.plan,b.plan),"independent loot")
		var old=a.player
		var tail=d.player
		for step in 172:
			for id in world.members:
				var cmd={"epoch":world.epoch,"x":1 if id==1 else 0,"fire":id!=1}
				if step in [5,55,110]:
					cmd.action="skill"
					cmd.n=[5,55,110].find(step)
				world.input(id,cmd)
			world.tick(1.0/60)
			if step==3:check(a.player!=old and tail==d.player,"independent movement")
			if step%11==0:
				var packed=Codec.encode(encoder.capture(world))
				biggest=maxi(biggest,packed.size())
				var frame=Codec.decode(packed)
				check(decoder.valid(frame,roster,2),"roundtrip "+str(roster))
				if not frame.is_empty():
					Codec.assign_values(g,Codec.COMMON,frame.data)
					for id in frame.team:
						decoder.project(g,frame.team[id])
						check(g.selected==roster[id-1] and g.player.is_equal_approx(world.members[id].player),"projection")
		c.hp=0
		b.player=c.player
		world.tick(0.016)
		if not a.room.cleared:
			b.freeze_left=0
			b.player_stun=0
			b.interact()
			world.tick_aid(5.0)
			b.player+=Vector2(110,0)
			world.tick_aid(0.1)
			check(c.hp==0 and b.helping==0 and b.aid_time==0,"rescue cancelled")
			b.player=c.player
			b.interact()
			for j in 419:world.tick_aid(1.0/60.0)
			check(c.hp==0 and b.rescues==0,"no early revival")
			world.tick_aid(1.0/60.0)
			check(c.hp>0 and b.rescues==1,"7 second rescue")
		for e in a.enemies:e.hp=0
		world.tick(0.016)
		check(a.room.cleared and b.room.cleared and c.hp>0,"squad clear")
		a.release_input()
		var cell=a.cell
		for i in 4:
			if a.plan.has(cell+a.Plan.DIRS[i]):
				a.player=a.DOORS[i]
				b.player=a.player
				b.door_delay=0.0
				b.cross_door(i)
				world.tick(0.016)
				check(a.cell==cell,"guest door denied")
				a.door_delay=0.0
				a.cross_door(i)
				world.tick(0.016)
				check(a.cell!=cell and a.cell==b.cell,"host door")
				break
		world.depart(2)
		check(not world.members.has(2),"leave")
		for f in world.members.values():f.hp=0
		world.tick(0.016)
		check(world.result=="lost","team defeat")
		world.close()
	g.free()
	print("CO-OP combat | ",D.HEROES.size()," operators, largest frame ",biggest," bytes, ",errors," failures")
	quit(int(errors>0))
