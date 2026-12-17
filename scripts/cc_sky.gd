extends RefCounted

# Bake a seamless horizontal band once. Only a few texture offsets change each frame.
var band:Texture2D

func bake():
	var noise=FastNoiseLite.new()
	noise.seed=1067
	noise.frequency=0.019
	noise.fractal_octaves=5
	noise.fractal_gain=0.57
	var img=Image.create(512,128,false,Image.FORMAT_RGBA8)
	for x in 512:
		var a=TAU*x/512.0
		for y in 128:
			var v=noise.get_noise_3d(81*cos(a),y*1.6,81*sin(a))
			var mask=sin(PI*y/127.0)
			img.set_pixel(x,y,Color(1,1,1,smoothstep(-0.38,0.72,v)*mask*mask))
	band=ImageTexture.create_from_image(img)

func draw(g,t):
	if band==null:bake()
	g.draw_rect(g.SCREEN,Color("e9e8e5"))
	for i in 9:
		var a=Vector2(-440+i*238,720)
		g.draw_line(a,a+Vector2(485,-720),Color("c3c3c4",0.24),1.3)
		if i%3==0:
			g.draw_colored_polygon(PackedVector2Array([a,a+Vector2(485,-720),a+Vector2(650,-720)]),Color(1,1,1,0.21))
	for i in 4:
		var w=1280.0+i*74
		var left=-fposmod(t*(17+13*i),w)
		var tint=[Color("575763",0.25),Color("ffffff",0.92),Color("a19995",0.32),Color("696b75",0.23)][i]
		for x in [left,left+w]:
			g.draw_texture_rect(band,Rect2(x,[-204,25,287,481][i],w,510),false,tint)
	for i in 155:
		var x=fposmod(i*337.23-(15+i%33)*t,1292)-6
		var y=fposmod(i*93.7,720)+sin(t*0.45+i)*8
		var size=1+int(i%11==0)
		g.rect(x,y,size+int(i%13==1),size,Color("1a1820",0.20+0.07*(i%6)))
