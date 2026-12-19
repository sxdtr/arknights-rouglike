extends RefCounted
const A=preload("res://scripts/joint/art.gd")

static func exit_box(g,u):
	g.draw_rect(Rect2(-g.touch.margin,g.SCREEN.size+g.touch.margin*2),Color(A.DARK,0.81))
	var box=Rect2(328,222,624,291)
	g.draw_rect(box,Color("0c1519"))
	A.corners(g,box,A.TEAL,19)
	var host=u.net.seat==1
	g.mid("确认解散房间？" if host else "确认离开房间？",640,294,31,A.PAPER,true)
	g.mid("所有队友都会断开连接" if host else "你的席位和本次联机进度将被释放",640,341,19,A.MUTED)
	if u.page=="fight":g.mid("将返回标题" if u.exit_home else "将返回同盟界面",640,376,16,A.ORANGE,true)
	for button in [u.EXIT_YES,u.EXIT_NO]:
		var agree=button==u.EXIT_YES
		var hot=u.hover==("yes" if agree else "no")
		var col=A.ORANGE if agree else A.TEAL
		g.draw_rect(button,Color(col,0.25 if hot else 0.1))
		g.draw_rect(button,col,false,2)
		g.mid(("确认解散" if host else "退出房间") if agree else "取消",button.get_center().x,441,21,col,true)

static func info(g,u):
	g.draw_rect(Rect2(-g.touch.margin,g.SCREEN.size+g.touch.margin*2),Color(A.DARK,0.82))
	var box=Rect2(298,130,684,460)
	g.draw_rect(box,Color("0c1519"))
	A.gradient(g,Rect2(298,130,684,87),Color(A.TEAL,0.17),Color(A.TEAL,0.02))
	A.corners(g,box,A.TEAL,16)
	var stats=u.dialog=="stats"
	g.label("成就统计" if stats else "连接说明",338,187,29,A.PAPER,true)
	g.label("联合行动   /   破阵",659,185,17,A.TEAL,true)
	for dx in [-1,1]:
		var p=u.CLOSE.get_center()
		g.draw_line(p+Vector2(-11*dx,-11),p+Vector2(dx*11,11),A.PAPER,2.5,true)
	if stats:
		var labels=["首次出发","四人同行","协同肃清","战地救援","突破重围","迎难而上"]
		var goals=["参加一次联合行动","以四人小队出发","累计肃清 10 个房间","协助一名队友归队","完成一次联合行动","通过难度 9 或更高"]
		var s=u.stats
		var counters=[s.started,s.full_party,s.cleared,s.rescues,s.wins,s.highest]
		for i in 6:
			var y=257+i*48
			var ok=counters[i]>=[1,1,10,1,1,9][i]
			var col=A.TEAL if ok else A.MUTED
			g.rect(333,y+14,606,1,Color(A.PAPER,0.12))
			A.tower(g,Vector2(353,y-6),13,col)
			g.label(labels[i],389,y,18,A.PAPER,true)
			g.label(goals[i],548,y,17,A.MUTED)
			g.label("达成" if ok else "未达成",845,y,16,col,true)
		g.mid("参与 %d 次      ·      通关 %d 次      ·      最深 %d 层      ·      救援 %d 次"%[s.started,s.wins,s.deepest,s.rescues],640,553,16,A.BRASS)
	else:
		var items=[
			["局域网","连接同一个网络，加入时点击搜索到的房间。","未发现房间时，可输入房主的局域网地址。"],
			["六位房间号","启动自建同盟服务，双方填入相同的服务地址。","由房主创建同盟，队友输入六位数字密钥。"],
			["地址直连","双方选择地址直连，队友填入房主地址与密钥。","请确保房主的 TCP 27871 端口可达。"]]
		for i in 3:
			var y=252+104*i
			g.label(items[i][0],342,y,19,A.TEAL,true)
			g.label(items[i][1],342,y+32,17,A.PAPER)
			g.label(items[i][2],342,y+60,16,A.MUTED)

static func result(g,u):
	var data=u.report
	var col=A.TEAL if data.win else A.ORANGE
	g.glow(Vector2(640,155),400,col,0.14)
	g.mid("行动完成" if data.win else "行动结束",640,165,44,col,true)
	var level="普通" if u.locked_level==0 else "难度 %d"%u.locked_level
	g.mid("%s   /   第 %02d 层    ·    已肃清 %d 间    ·    %02d:%02d"%[level,data.depth,data.cleared,floori(data.seconds/60),int(data.seconds)%60],640,215,20,A.PAPER)
	for i in 4:g.label(["行动小队","击败","救援","藏品"][i],[205,659,815,965][i],274,17,A.MUTED,true)
	for i in data.rows.size():
		var row=data.rows[i]
		var y=292+i*73
		g.rect(190,y,900,67,Color(col,0.1))
		g.rect(190,y,3,67,col)
		A.face(g,int(row[1]),Rect2(203,y+3,61,61))
		g.label("P%d"%row[0],302,y+42,22,col,true)
		g.label(g.D.HEROES[int(row[1])][0],383,y+42,20,A.PAPER,true)
		for j in 3:g.mid("%d"%row[j+2],[678,834,984][j],y+43,22,A.PAPER,true)
	A.seal(g,u.ROOM_ACTION,"返回同盟",u.hover=="finish")
