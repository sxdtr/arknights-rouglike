extends RefCounted

# Keep both pages in the right half. The map and bottom controls stay in place.
const LEFT=650
const WIDTH=390
const COLUMN=200
const CHEVRON=[Vector2(-24,-50),Vector2(-9,-50),Vector2(26,0),Vector2(-9,50),
	Vector2(-24,50),Vector2(11,0),Vector2(-24,-50)]

static func draw(g):
	if g.pause_skills:skills(g)
	else:overview(g)
	page_arrow(g)

static func overview(g):
	var charges=g.revive_charges_left()
	var rev_tag="   ·   复苏 ×%d"%charges if charges>0 else ""
	g.label("当前角色    /    "+g.hero[0]+rev_tag,LEFT,109,23,g.tint,true)
	var lines=[
		"攻击力   %d"%roundi(g.attack_power()),"攻速   %s"%g.signed_pct(g.attack_rate()-1.0),
		"技能伤害   %s"%g.signed_pct(g.skill_dmg_scale()-1.0),"技能充能   %s"%g.signed_pct(g.haste_scale()-1.0),
		"护甲回复   %s"%g.signed_pct(g.armor_regen_scale()-1.0),"移速   %s"%g.signed_pct(g.speed_scale()-1.0),
		"穿透   "+g.percent_text(g.penetration()),"击败敌人   %d"%g.kills
	]
	for i in lines.size():
		g.label(lines[i],LEFT+(i%2)*COLUMN,157+floori(i/2.0)*34,18,g.WHITE)
	var counts=g.pause_item_counts()
	var ids=counts.keys()
	var last=g.pause_scroll_limit(ids.size())
	g.pause_scroll=clampi(g.pause_scroll,0,last)
	g.label("持有藏品   /   %d 件（%d 种）"%[g.inventory.size(),ids.size()],LEFT,320,19,g.GOLD,true)
	if last>0:
		var hint=("上下滑动" if g.touch.enabled else "W / S")+"  %d/%d"%[g.pause_scroll+1,last+1]
		g.label(hint,LEFT,320,15,g.GRAY,false,WIDTH,HORIZONTAL_ALIGNMENT_RIGHT)
	var start=g.pause_scroll*2
	for i in mini(ids.size()-start,g.PAUSE_ROWS*2):
		var id=ids[start+i]
		var entry="【%s】%s"%[g.D.TIER_NAMES[g.D.item_tier(id)],g.D.ITEMS[id][0]]
		if counts[id]>1:entry+=" ×%d"%counts[id]
		var size=15
		while size>11 and entry.length()>12 and g.font.get_string_size(entry,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>COLUMN-8:
			size-=1
		g.label(entry,LEFT+(i%2)*COLUMN,357+floori(i/2.0)*31,size,g.D.item_color(id))

static func skills(g):
	g.label("技能介绍    /    "+g.hero[0],LEFT,109,23,g.tint,true)
	# Read the same attack, trait and three skills as the combat HUD and operator profile.
	for slot in 4:
		var y=128 if slot==0 else 213+(slot-1)*126
		var accent=g.GOLD if slot==3 else g.tint
		var skill=g.hero[9][slot-1] if slot else null
		var title=skill[0] if slot else g.hero[3]
		var duration=skill[1] if slot else g.hero[8]
		var timing=("基础冷却  " if slot else "基础间隔  ")+str(duration).trim_suffix(".0")+" 秒"
		if slot==1 and g.selected==g.D.NEARL:timing="本层常驻"
		var description=skill[2] if slot else g.INFO[g.selected]
		var badge=g.TouchHUD.ACTION_LABELS[slot] if g.touch.enabled else "JUIO"[slot]
		var w=66 if g.touch.enabled else 34
		if slot:g.rect(LEFT,y-10,WIDTH,1,Color(g.WHITE,0.20))
		g.plate(Rect2(LEFT,y,w,32),accent,5)
		g.mid(badge,LEFT+w/2.0,y+23,16 if g.touch.enabled else 19,g.INK,true)
		g.label(title,LEFT+w+12,y+24,20,g.WHITE,true)
		g.label(timing,LEFT,y+23,16,accent,false,WIDTH,HORIZONTAL_ALIGNMENT_RIGHT)
		var lines=description.split("\n")
		for line in lines.size():
			g.label(lines[line],LEFT,y+58+line*22,17,Color("dae3ee"))

static func page_arrow(g):
	var box=g.Touch.PAUSE_PAGE
	var center=box.get_center()+Vector2(0,-23)
	var direction=-1 if g.pause_skills else 1
	var held=g.touch.tap_valid and g.touch.tap_id!=g.Touch.NONE and box.has_point(g.touch.origin)
	var hot=held or (g.pause_hover and not g.touch.enabled)
	var pulse=sin(g.pause_time*2.65) if g.smooth_camera else 0.0
	var power=1.85 if hot else 1.0+0.22*pulse
	var ink=Color(Color.WHITE,1.0 if hot else 0.92+0.06*pulse)
	var path=PackedVector2Array()
	for point in CHEVRON:
		path.append(center+Vector2(point.x*direction,point.y))
	g.glow(center,86,Color.WHITE,0.11*power)
	for layer in [[17.0,0.026],[11.0,0.05],[6.0,0.115]]:
		g.draw_polyline(path,Color(Color.WHITE,layer[1]*power),layer[0],true)
	g.draw_polyline(path,ink,2.8,true)
	g.mid("属性与藏品" if g.pause_skills else "技能介绍",center.x,center.y+78,17,ink,true)
	if not g.touch.enabled:g.mid("A / D",center.x,center.y+101,15,g.GRAY,true)
