extends Sprite2D
## One render of a public table card. Animate its texture without CPU readback.
const Face=preload("res://scripts/crossline/card_face.gd")
const Screen=preload("res://scripts/crossline/screen.gd")
const Burn=preload("res://scripts/crossline/trap_burn.gdshader")
var surface=SubViewport.new()
var face=FaceCanvas.new()

class FaceCanvas:
	extends Node2D
	const D=preload("res://scripts/data.gd")
	var portraits
	var card
	var font:Font
	var bold:Font
	var health_color:Color

	func _draw():
		Face.draw(self,card,get_viewport_rect(),0,false,-1,health_color)

	func mid(s,x,y,size,color,strong=false):
		draw_string(bold if strong else font,Vector2(x-450,y),str(s),HORIZONTAL_ALIGNMENT_CENTER,900,size,color)

	func diamond(p,r,c,filled=false):
		var points=PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r])
		if filled:draw_colored_polygon(points,c)
		else:
			points.append(points[0])
			draw_polyline(points,c,2,true)

func attach(g,pixels):
	surface.disable_3d=true
	surface.transparent_bg=true
	surface.size=pixels
	surface.gui_disable_input=true
	add_child(surface)
	var menu=g.terminal.crossline
	face.font=menu.card_body if menu.card_body else g.font
	face.bold=menu.card_bold if menu.card_bold else g.bold
	face.portraits=g.portraits
	surface.add_child(face)
	texture=surface.get_texture()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	material=ShaderMaterial.new()
	material.shader=Burn
	material.set_shader_parameter("back_face",Screen.ONYX)
	material.set_shader_parameter("sweep",-1.0)
	g.add_child(self)

func render_card(data,hp_color=Color.WHITE):
	face.card=data
	face.health_color=hp_color
	material.set_shader_parameter("phase",float(data.name.hash()%997)*.01)
	face.queue_redraw()
	surface.render_target_update_mode=SubViewport.UPDATE_ONCE
