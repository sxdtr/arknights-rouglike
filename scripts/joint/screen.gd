extends RefCounted
const A=preload("res://scripts/joint/art.gd")
const Marks=preload("res://scripts/cc_marks.gd")
const Dialog=preload("res://scripts/joint/dialog.gd")
const COLORS=[Color("3bf5c5"),Color("ffb04d"),Color("75c6ff"),Color("ff8dbe")]
const TITLES={"cover":"","radar":"选择同盟方式","address":"连接设置","wheel":"请选择模拟难度","room":"请选择干员","result":"行动报告"}
const SUB={"radar":"ALLIANCE   /   NETWORK","address":"NETWORK   /   SETUP","wheel":"SIMULATION   /   LEVEL","room":"SQUAD   /   DEPLOY","result":"OPERATION   /   REPORT"}

static func level(n):
	return "普通" if n==0 else "难度 %d"%n

static func method(u):
	return {"lan":"局域网","direct":"地址直连","relay":"同盟服务"}.get(u.mode,"同盟")

static func nav(g,u):
	for box in [u.BACK,u.HOME]:
		var hot=u.hover==("back" if box==u.BACK else "home")
		g.draw_rect(box,Color("284039",0.95) if hot else Color("22262a",0.93))
		g.draw_rect(box,Color(A.PAPER,0.12),false,1)
	g.arrow(u.BACK.get_center(),-1,A.PAPER,13)
	A.cross(g,Vector2(146,32),Color(A.PAPER,0.17),5)
	for i in 6:
		var v=Vector2.from_angle(i*PI/3)*24
		g.draw_line(u.HOME.get_center()+v,u.HOME.get_center()+v.rotated(2.09),Color(A.PAPER,0.17),1,true)
	Marks.glyph(g,"home",u.HOME.get_center(),A.PAPER,0.88)
	if u.page=="cover":return
	g.label(TITLES[u.page],793,48,27,A.PAPER,true,383,HORIZONTAL_ALIGNMENT_RIGHT)
	g.label(SUB[u.page],793,68,12,A.TEAL,true,383,HORIZONTAL_ALIGNMENT_RIGHT)
	A.emblem(g,Vector2(1218,43),29,A.TEAL)

static func cover(g,u):
	A.scene(g,u.time)
	A.trophy(g,u.STATS,u.stats,u.hover=="stats" or u.focus_index==1)
	g.glow(Vector2(644,179),214,Color.BLACK,0.44)
	A.emblem(g,Vector2(644,164),89,Color(A.DARK,0.86))
	A.emblem(g,Vector2(640,158),89,A.BRASS)
	g.rect(481,245,318,26,Color(A.DARK,0.96))
	g.mid("J O I N T    O P E R A T I O N",640,265,17,Color("ff775f"),true)
	g.mid("联合行动：破阵",643,334,46,Color(A.DARK,0.92),true)
	g.mid("联合行动：破阵",640,331,46,A.BRASS,true)
	g.rect(574,354,132,2,Color(A.BRASS,0.71))
	g.diamond(Vector2(640,355),6,A.BRASS,true)
	A.gradient(g,Rect2(0,567,1280,153),Color(A.DARK,0),Color(A.DARK,0.96),true)
	g.rect(0,581,1280,1,Color(A.PAPER,0.31))
	g.rect(54,622,4,40,A.TEAL)
	g.label("陷阵协议    /    2 — 4 人协作",76,642,20,A.PAPER,true)
	g.label("同一战场     ·     独立选人     ·     共同推进",76,668,15,A.MUTED)
	A.seal(g,u.PLAY,"同盟模拟",u.hover=="play")

static func sigil(g,p,col,create,lan):
	for i in 2:
		var r=41+9*i
		g.draw_arc(p,r,0,TAU,68,Color(col,0.18),1.1,true)
	A.corners(g,Rect2(p-Vector2(50,45),Vector2(100,90)),Color(col,0.74),10)
	if create:
		var points=PackedVector2Array()
		for i in 8:points.append(p+Vector2.from_angle(TAU*i/8+PI/8)*31)
		g.draw_colored_polygon(points,col)
		A.cross(g,p,A.DARK,14,6)
	else:
		g.rect(p.x-23,p.y-16,46,39,Color(col,0.17))
		g.outline(p.x-23,p.y-16,46,39,col,3)
		for i in 2:
			for j in 2:
				var a=p+Vector2(i*20-10,j*17-5)
				for dx in [-1,1]:g.draw_line(a+Vector2(dx*4,-4),a+Vector2(-dx*4,4),col,2,true)
		g.draw_colored_polygon(PackedVector2Array([p+Vector2(-10,-33),p+Vector2(10,-33),p+Vector2(0,-22)]),col)
	for s in [-1,1]:
		for i in 3:
			var point=p+Vector2(58*s,(i-1)*7)
			g.draw_line(point,point+Vector2(41*s,(i-1)*23),Color(col,0.32 if not i==1 else 0.65),1.4,true)
		if lan:A.cross(g,p+Vector2(s*96,0),col,4)
		else:g.diamond(p+Vector2(s*96,0),4,col,true)

static func radar(g,u):
	u.art.radar(g,u.time)
	for i in 4:
		var box=u.RADAR_BUTTONS[i]
		var col=A.TEAL if i%2==0 else A.ORANGE
		var hot=u.hover=="radar"+str(i) or (u.hover=="" and u.focus_index==i)
		var pos=box.position
		var center=box.get_center()
		if i%2==0:
			g.label("局域网    /    LAN" if i==0 else "远程同盟    /    ONLINE",pos.x,pos.y-13,17,A.PAPER,true)
			g.rect(pos.x+199,pos.y-20,288,1,Color(A.PAPER,0.2))
		g.plate(box.grow(1),Color(col,0.93) if hot else Color("424749"),11)
		g.plate(box,Color("030709"),11)
		g.glow(center-Vector2(0,22),123,col,0.19 if hot else 0.09)
		g.label("0%d  /"%[i+1],pos.x+13,pos.y+23,12,Color(col,0.86),true)
		sigil(g,center-Vector2(0,28),col,i%2==0,i<2)
		var band=Rect2(pos.x,box.end.y-53,box.size.x,53)
		g.plate(band,col.lightened(0.14) if hot else col,9)
		A.strip(g,Rect2(band.end-Vector2(32,14),Vector2(29,12)),A.DARK,0.44)
		g.mid(["创建局域网房间","加入局域网房间","创建同盟","加入同盟"][i],center.x,box.end.y-18,22,A.DARK,true)
		if hot:
			A.corners(g,box.grow(5),col,15,2.3)
			g.rect(pos.x+18,box.end.y+4,box.size.x-36,2,Color(col,0.4))
	g.label("同盟支持六位房间号和地址直连",749,676,17,A.MUTED)
	g.draw_rect(u.HELP,Color(A.TEAL,0.09))
	g.draw_rect(u.HELP,Color(A.TEAL,0.4),false,1)
	g.mid("?",u.HELP.get_center().x,681,26,A.TEAL,true)

static func address(g,u):
	u.art.radar(g,u.time,false)
	g.plate(Rect2(724,99,530,561),Color("090f12",0.95),13)
	A.corners(g,Rect2(724,99,530,561),Color(A.TEAL,0.52),16)
	var lan=u.mode=="lan"
	var relay=u.mode=="relay"
	var col=A.TEAL if u.host_form else A.ORANGE
	g.label("局域网房间" if lan else ("创建同盟" if u.host_form else "加入同盟"),748,139,24,col,true)
	if lan:
		g.label("正在搜索"+str(".").repeat(int(u.time*2)%4) if u.net.scan!=null else "手动加入",1068,136,16,A.MUTED)
		if u.net.rooms.is_empty():
			g.mid("尚未发现房间",985,257,24,A.PAPER,true)
			g.mid("请确认连接了同一网络，或手动输入地址",985,296,17,A.MUTED)
			if not u.net.warning.is_empty():g.mid(u.net.warning,985,338,17,A.ORANGE)
		for i in mini(4,u.net.rooms.size()):
			var key=u.net.rooms.keys()[i]
			var entry=u.net.rooms[key]
			var box=u.room_row(i)
			var hot=u.hover=="ip"+key or u.focus_index==i+1
			g.draw_rect(box,Color(A.TEAL,0.18 if hot else 0.055))
			g.rect(745,box.position.y,4,60,A.TEAL)
			g.label(key,763,box.position.y+37,17,A.PAPER,true)
			g.label(level(entry.level),993,box.position.y+37,17,A.TEAL,true)
			g.label("%d / 4"%entry.count,1101,box.position.y+37,17,A.PAPER)
			g.arrow(Vector2(1200,box.position.y+30),1,A.TEAL,8)
		g.label("房主地址    /    IP 或 IP:端口",748,465,16,A.MUTED,true)
	else:
		for i in 2:
			var box=u.METHOD[i]
			var on=(i==0)==relay
			g.draw_rect(box,col if on else Color(A.PAPER,0.08))
			g.mid("六位房间号" if i==0 else "地址直连",box.get_center().x,201,20,A.DARK if on else A.PAPER,true)
		if relay or not u.host_form:g.label("同盟服务地址" if relay else "房主地址",749,266,17,A.MUTED,true)
		if not u.host_form:g.label("同盟密钥",749,377,17,A.MUTED,true)
		if relay:
			g.label("默认已填入云端同盟服务，也可改为自建地址",750,494,17,A.PAPER,true)
			g.label("自建服务默认端口 27873，支持 ws 和 wss",750,528,16,A.MUTED)
			if u.host_form:
				g.label("建房后将生成六位数字密钥",750,394,19,col,true)
				g.label("默认服务下仅需把六位密钥发给队友",750,426,17,A.MUTED)
		elif u.host_form:
			g.label("此设备作为房主",749,286,23,A.PAPER,true)
			g.label("房主监听 TCP 27871 端口",749,332,19,col,true)
			g.label("建房后，将队友可访问的 IP 地址或域名",749,389,18,A.PAPER)
			g.label("和房间的六位数字密钥发给队友。",749,422,18,A.PAPER)
			g.label("跨网直连需要公网可达或已连通的虚拟局域网。",749,510,16,A.MUTED)
		else:g.label("输入可访问的房主地址和密钥，直接加入",748,512,17,A.MUTED)
	if u.addr.visible:edit_bg(g,u.LAN_ADDR if lan else u.EDIT_ADDR,u.addr.has_focus())
	if u.key_box.visible:edit_bg(g,u.EDIT_CODE,u.key_box.has_focus())
	A.seal(g,u.NET_SUBMIT,"选择难度" if u.host_form else "加入房间",u.hover=="submit",col)

static func edit_bg(g,box,focus):
	g.draw_rect(box,Color("243235"))
	g.draw_rect(box,A.TEAL if focus else Color(A.MUTED,0.5),false,2 if focus else 1)
	g.rect(box.position.x,box.position.y,4,box.size.y,A.TEAL if focus else A.MUTED)

static func wheel(g,u):
	var d=u.difficulty
	var highest=g.difficulty.highest
	var col=Color("ff5139") if d>=12 else (A.ORANGE if d>=5 else A.TEAL)
	var locked=d>highest
	g.label(method(u)+"     /     模拟强度",307,55,17,A.MUTED,true)
	g.draw_texture_rect(A.MODEL,Rect2(4,79+sin(u.time*1.55)*2,806,537),false)
	A.gradient(g,Rect2(3,76,806,76),A.DARK,Color(A.DARK,0),true)
	A.gradient(g,Rect2(3,495,806,90),Color(A.DARK,0),A.DARK,true)
	A.gradient(g,Rect2(754,77,58,528),Color(A.DARK,0),A.DARK)
	A.lines(g,Rect2(4,80,800,511),0.09)
	var sweep=fposmod(u.time*116,400)
	A.gradient(g,Rect2(48,126+sweep,706,16),Color(A.SCARLET,0.0),Color(A.SCARLET,0.12),true)
	A.corners(g,Rect2(40,113,740,437),Color(A.SCARLET,0.42),18,1)
	g.label("TACTICAL   PROJECTION    /    18F",61,143,13,A.SCARLET,true)
	g.label("X  %03d    /    Z  %03d"%[int(58+sin(u.time)*24),int(92+cos(u.time)*47)],575,529,13,A.SCARLET,true)
	g.rect(812,90,1,466,Color(A.PAPER,0.14))
	for i in range(19):
		var r=u.row_box(i)
		var p=r.get_center()
		if p.y<65 or p.y>605:continue
		var k=absf(i-u.focus_level)
		var active=i==d
		var closed=i>highest
		var ink=Color("808488") if closed else (A.SCARLET if i>=12 else (A.ORANGE if i>=5 else A.TEAL))
		var bright=ink if active else Color(ink,clampf(1.04-k*0.22,0.38,0.88))
		var hot=u.hover=="level"+str(i)
		if active or hot:
			A.gradient(g,r,Color(ink,0.02),Color(ink,0.58 if active else 0.23))
			g.rect(r.position.x,p.y-50,1280-r.position.x,1,Color(ink,0.58))
			g.rect(r.position.x,p.y+49,1280-r.position.x,1,Color(ink,0.58))
			for j in 4:
				for b in 3:A.cross(g,Vector2(1160+j*27,p.y-27+b*27),Color(ink,0.25),4.5,1.5)
		g.rect(1271,r.position.y,9,100,bright)
		var symbol=Vector2(r.position.x+85,p.y)
		if closed:A.lock(g,symbol,22,bright)
		else:A.tower(g,symbol,31 if active else 26,bright,2 if i>=12 else int(i>=5))
		g.label("普通" if i==0 else "难度 %02d"%i,r.position.x+147,p.y+8,36 if active else 29,bright,true)
		g.label("尚未解锁" if closed else ("NORMAL" if i==0 else "LEVEL    /    %02d"%i),r.position.x+149,p.y+33,14,bright,true)
		if active:
			g.draw_colored_polygon(PackedVector2Array([Vector2(744,p.y-15),Vector2(810,p.y-15),Vector2(825,p.y),Vector2(810,p.y+15),Vector2(744,p.y+15)]),A.PAPER)
			g.mid("预览" if closed else "已选择",778,p.y+6,16,A.INK,true)
	A.gradient(g,Rect2(813,71,467,101),A.DARK,Color(A.DARK,0),true)
	A.gradient(g,Rect2(813,487,467,96),Color(A.DARK,0),A.DARK,true)
	g.rect(810,0,470,80,A.DARK)
	g.rect(0,578,1280,142,Color("050709"))
	g.rect(0,578,1280,1,Color(A.PAPER,0.35))
	A.tower(g,Vector2(76,632),31,col,2 if d>=12 else int(d>=5))
	g.mid(level(d),76,697,18,col,true)
	g.rect(155,605,1,86,Color(A.PAPER,0.23))
	g.label("敌方生命与防御   +%d%%"%(d*10),182,623,20,A.PAPER,true)
	var tips=[]
	for i in g.difficulty.STEPS.size():
		if d>=g.difficulty.STEPS[i]:tips.append(g.difficulty.RULES[i].replace("初始",""))
	g.label("房主已解锁   /   "+level(highest),501,623,18,A.MUTED,true)
	var mod_text="无额外限制" if tips.is_empty() else "    ·    ".join(tips)
	g.fit_mid(mod_text,551,658,16,12,738,col,true)
	g.label("确认后难度锁定，退出房间重建可更换",182,696,16,A.MUTED)
	g.label("滑动或点击切换" if g.touch.enabled else "滚轮  /  ↑ ↓    切换",681,696,15,A.MUTED)
	A.seal(g,u.CREATE,"尚未解锁" if locked else "确认建房",u.hover=="create",A.TEAL,locked,true)

static func room(g,u):
	var p=Vector2(246,387)
	g.glow(p,345,A.TEAL,0.12)
	g.plate(Rect2(30,93,412,594),Color("0a2927",0.49),20)
	for i in 4:g.draw_arc(p,78+42*i,0,TAU,96,Color(A.TEAL,0.09),1.4,true)
	for i in 9:
		g.rect(41,200+i*50,384,1,Color(A.TEAL,0.1))
		g.rect(43+i*47,184,1,421,Color(A.TEAL,0.08))
	A.corners(g,Rect2(30,93,412,594),Color(A.TEAL,0.51),17)
	var lan=u.mode=="lan"
	var mine=u.net.seat
	var tag="房主地址" if lan else "同盟密钥"
	var content=u.display_address()
	if u.ADDRESS.has_point(g.get_local_mouse_position()) and not g.touch.enabled:g.draw_rect(u.ADDRESS,Color(A.TEAL,0.08))
	g.label(tag,53,143,17,A.MUTED,true)
	g.fit_mid(content,277,148,21 if lan else 30,14,255,A.TEAL,true)
	g.label(method(u)+"  /  "+level(u.locked_level)+"  ·  已锁定",54,180,16,A.PAPER,true)
	g.label("P1  房主" if mine==1 else ("连接中" if u.round_trip<0 else "%d ms"%u.round_trip),329,180,15,A.TEAL,true,97,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 4:slot(g,u,i)
	g.label("已连接   %d / 4"%u.players(),53,654,18,A.PAPER,true)
	g.label("点击上方复制地址" if lan else "点击上方复制密钥",251,654,16,A.MUTED,false,175,HORIZONTAL_ALIGNMENT_RIGHT)
	if mine==1 and u.mode=="direct":
		g.label("本机   "+u.local_endpoint(),53,677,14,A.MUTED)
		g.label("复制 / 切换" if u.address_choices.size()>1 else "复制地址",322,677,14,A.TEAL,false,104,HORIZONTAL_ALIGNMENT_RIGHT)
	g.rect(466,92,1,591,Color(A.PAPER,0.18))
	for i in g.D.HEROES.size():
		var box=u.op_box(i)
		if box.intersects(u.GRID):
			portrait(g,u,i,box)
	g.rect(469,0,811,139,Color("080d10"))
	g.rect(469,589,811,131,Color("080d10"))
	g.label("作战干员",494,119,24,A.PAPER,true)
	g.label("OPERATOR    /    %02d"%g.D.HEROES.size(),630,118,14,A.TEAL,true)
	g.label("每名干员仅限一人选择",893,118,17,A.MUTED,false,314,HORIZONTAL_ALIGNMENT_RIGHT)
	g.draw_rect(u.TRACK,Color(A.PAPER,0.14))
	g.draw_rect(u.thumb(),A.TEAL if u.hover=="thumb" else Color("bed0ce"))
	g.rect(493,598,744,1,Color(A.PAPER,0.19))
	var chosen=u.picked[mine-1]
	var status="请选择干员" if chosen<0 else "P%d    /    %s"%[mine,g.D.HEROES[chosen][0]]
	g.label(status,501,641,22,A.PAPER,true)
	var instruction="点击头像选人" if g.touch.enabled else "方向键选人    Enter 确认    R 准备或出发"
	if u.ready[mine-1]:instruction="已就绪，取消准备后可更换干员"
	elif mine==1 and chosen>=0 and not u.can_start():instruction="等待队友加入并准备，至少 2 人出发"
	g.label(instruction,501,674,16,A.MUTED)
	var caption="开始行动" if mine==1 else ("取消准备" if u.ready[mine-1] else "准备就绪")
	A.seal(g,u.ROOM_ACTION,caption,u.hover=="action",A.ORANGE if u.ready[mine-1] else A.TEAL,not u.can_start() if mine==1 else chosen<0)

static func slot(g,u,i):
	var box=Rect2(47,208+104*i,379,88)
	var p=box.position
	var value=u.picked[i]
	var mine=u.net.seat==i+1
	var ok=u.ready[i] or (i==0 and value>=0)
	var col=COLORS[i]
	var light=A.TEAL if mine else col
	g.draw_rect(box,Color(A.DARK,0.77 if value!=u.VACANT else 0.45))
	A.gradient(g,box,Color(light,0.21 if mine else 0.07),Color(light,0))
	if value>=0:
		g.glow(p+Vector2(48,43),56,col,0.3)
		A.face(g,value,Rect2(p+Vector2(8,7),Vector2(74,74)))
		g.draw_rect(Rect2(p+Vector2(8,7),Vector2(74,74)),Color(light,0.62),false,1)
	else:
		A.cross(g,p+Vector2(46,44),Color(light,0.49),11,2)
		A.corners(g,Rect2(p+Vector2(15,14),Vector2(62,60)),Color(light,0.35),8)
	g.label("P%d"%(i+1),p.x+102,p.y+40,26,col if value!=u.VACANT else A.MUTED,true)
	g.label("你" if mine else ("房主" if i==0 else "队员"),p.x+153,p.y+38,15,A.MUTED,true)
	g.label(g.D.HEROES[value][0] if value>=0 else ("待加入" if value==u.VACANT else "正在选人"),p.x+102,p.y+69,17,A.PAPER if value>=0 else A.MUTED)
	g.draw_rect(box,Color(light,0.95 if mine else 0.23),false,2 if mine else 1)
	if mine:
		g.rect(p.x,p.y,5,88,A.TEAL)
		g.draw_colored_polygon(PackedVector2Array([p+Vector2(-15,33),p+Vector2(-5,44),p+Vector2(-15,55)]),A.TEAL)
	if value==u.VACANT:return
	g.rect(box.end.x-88,p.y+4,83,80,Color(A.TEAL if ok else A.PAPER,0.07))
	var marker=p+Vector2(333,32)
	if ok:g.draw_polyline(PackedVector2Array([marker+Vector2(-10,0),marker+Vector2(-2,8),marker+Vector2(13,-10)]),A.TEAL,3.5,true)
	else:g.draw_arc(marker,11,u.time*2,u.time*2+4.65,31,A.MUTED,2,true)
	g.mid(("房主" if i==0 else "已准备") if ok else "准备中",marker.x,p.y+69,15,A.TEAL if ok else A.MUTED,true)

static func portrait(g,u,i,box):
	var owner=u.picked.find(i)
	var mine=owner==u.net.seat-1
	var focused=u.hover=="op"+str(i) or (u.hover=="" and u.focus_op==i and not g.touch.enabled)
	var col=COLORS[owner] if owner>=0 else A.TEAL
	g.draw_rect(box,Color("0c171a"))
	g.glow(box.get_center(),54,col,0.55 if focused or mine else 0.28)
	A.face(g,i,box.grow(-3),Color(0.49,0.55,0.54) if owner>=0 and not mine else (A.PAPER if focused or mine else Color("b1d5d0")))
	if not mine and not focused:
		A.lines(g,box,0.14,3)
		g.draw_rect(box,Color("0aceaf",0.07))
	A.gradient(g,Rect2(box.position+Vector2(0,66),Vector2(108,42)),Color(A.DARK,0),Color(A.DARK,0.99),true)
	g.fit_mid(g.D.HEROES[i][0],box.get_center().x,box.end.y-7,15,12,101,A.PAPER,true)
	g.draw_rect(box,col if focused or owner>=0 else Color(A.PAPER,0.33),false,2.5 if focused or mine else 1.2)
	if focused:A.corners(g,box.grow(2),A.TEAL,12)
	if owner>=0:
		g.rect(box.end.x-32,box.position.y,32,23,col)
		g.mid("P%d"%(owner+1),box.end.x-16,box.position.y+17,14,A.DARK,true)

static func confirm_exit(g,u):
	Dialog.exit_box(g,u)

static func draw(g,u):
	if u.page=="fight":return
	A.base(g)
	match u.page:
		"cover":cover(g,u)
		"radar":radar(g,u)
		"address":address(g,u)
		"wheel":wheel(g,u)
		"room":room(g,u)
		"result":Dialog.result(g,u)
	nav(g,u)
	var full=Rect2(-g.touch.margin,g.SCREEN.size+g.touch.margin*2)
	if u.pending:
		g.draw_rect(full,Color(A.DARK,0.85))
		g.draw_arc(Vector2(640,293),31,u.time*3,u.time*3+4.8,60,A.TEAL,3,true)
		g.mid("正在连接"+str(".").repeat(int(u.time*3)%4),640,384,27,A.PAPER,true)
		g.mid("使用左上角返回键取消",640,432,18,A.MUTED)
		nav(g,u)
	if u.dialog=="exit":confirm_exit(g,u)
	elif u.dialog!="":Dialog.info(g,u)
	if u.notice_time>0 and u.dialog=="":
		var w=clampf(u.notice.length()*19+68,300,922)
		g.rect(640-w/2,78,w,46,Color(A.DARK,0.97))
		g.rect(640-w/2,78,4,46,A.ORANGE)
		g.mid(u.notice,640,108,18,A.PAPER,true)
	if u.age<0.18 and g.smooth_camera:g.draw_rect(full,Color(A.DARK,0.54-u.age*3))
