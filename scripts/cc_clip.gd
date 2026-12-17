extends Node2D

# Keep the same logical 1280×720 coordinates as the lobby, but let Godot
# clip the scrolling content against a Control for each independent panel.
var game
var paint:Callable
var cc:
	get:return game.cc

func attach(g,area,callback):
	game=g
	paint=callback
	var window=Control.new()
	window.mouse_filter=Control.MOUSE_FILTER_IGNORE
	window.clip_contents=true
	window.position=area.position
	window.size=area.size
	g.add_child(window)
	window.add_child(self)
	position=-area.position
	hide()

func _draw():
	if game.state=="cc_tree":paint.call(self,game.terminal)

func label(s,x,y,size,c,strong=false,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(game.bold if strong else game.font,Vector2(x,y),str(s),align,width,size,c)

func mid(s,x,y,size,c,strong=false):
	label(s,x-100,y,size,c,strong,200,HORIZONTAL_ALIGNMENT_CENTER)

func arrow(p,sign_x,c,r):
	var tip=Vector2(sign_x*r*0.57,0)
	draw_polyline(PackedVector2Array([p-tip+Vector2.UP*r,p+tip,p-tip+Vector2.DOWN*r]),c,3,true)
