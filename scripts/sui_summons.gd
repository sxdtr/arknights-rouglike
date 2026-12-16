extends "res://scripts/sui_base.gd"

# Small spirits are autonomous allies. Their positions and attack beats belong
# to this room and never refer to an enemy from the previous one.
var spirits=[]

func spirit(g,kind,p,ttl):
	return {"kind":kind,"p":g.clamp_pos(p,22),"life":ttl,"cd":0.25,"pose":0.0,
		"face":g.facing,"walk":false,"travel":0.0,"appear":0.36}

func summon_scale(g):
	return maxf(0.35,1.0+g.rstats.get("summon",0.0))

func animate(g,dt):
	for j in range(spirits.size()-1,-1,-1):
		var s=spirits[j]
		s.life-=dt
		if s.life<=0.00001:
			g.add_effect("ink",s.p,g.tint,39,0.23)
			spirits.remove_at(j)
			continue
		s.appear=maxf(0.0,s.appear-dt)
		s.cd=maxf(0.0,s.cd-dt)
		s.pose=maxf(0.0,s.pose-dt)
		var target=g.nearest(s.p)
		if s.has("focus"):
			if s.focus.hp>0 and g.enemies.has(s.focus):target=s.focus
			else:s.erase("focus")
		var ranged=s.kind=="xiaoyao"
		var dest=g.player+Vector2((j-1)*60,48)
		var reach=22.0
		if target!=null:
			dest=target.p
			reach=target.r+(158 if ranged else (51 if s.kind=="xianjing" else 43))
		var before=s.p
		var gap=s.p.distance_to(dest)
		if absf((dest-s.p).x)>3:s.face=1 if dest.x>s.p.x else -1
		if target!=null and not ranged:
			# Hold the near flank. Enemies advance between ticks, so staying
			# still once in range would let them walk through the silhouette.
			var side=-1 if dest.x>s.p.x else 1
			if dest.x<g.FIELD.position.x+reach:side=1
			if dest.x>g.FIELD.end.x-reach:side=-1
			var direction=dest.direction_to(s.p)
			var y=clampf(direction.y,-0.54,0.54)
			# When an enemy is close to the caster, leave the hand and blade
			# readable instead of parking on top of the operator.
			if dest.distance_to(g.player)<171 and (dest.x-g.player.x)*side<0:
				y=0.94 if dest.y>g.player.y+17 else -0.94
			var anchor=dest+Vector2(side,y).normalized()*reach
			s.p=s.p.move_toward(anchor,dt*308.0)
		elif gap>reach:
			s.p=s.p.move_toward(dest,minf(gap-reach,dt*308.0))
		# Offset co-located companions without affecting their owner's position.
		for other in spirits:
			if is_same(s,other):continue
			if s.p.distance_to(other.p)<39:
				s.p+=(other.p.direction_to(s.p) if other.p!=s.p else Vector2.UP)*95*dt
		s.p=g.clamp_pos(s.p,22)
		s.walk=s.p.distance_to(before)>0.05
		s.travel+=s.p.distance_to(before)
		if target!=null and s.cd<=0 and s.p.distance_to(dest)<=reach+12 and s.appear<=0.12:
			s.pose=0.32
			bite(g,s,target)

func bite(_g,_s,_target):pass
