extends SceneTree
## Validate data, deck construction and format-1 saves independently of the UI.
const Book=preload("res://scripts/crossline/decks.gd")
const Cards=Book.Samples
const Face=preload("res://scripts/crossline/card_face.gd")
const Records=preload("res://scripts/crossline/achievements.gd")
const Duel=preload("res://scripts/crossline/duel.gd")
# Actual saved preset IDs from the 30-card and 40-card releases.
const LEGACY_30=[
	"flametail","flametail","flametail","amiya","amiya","chen","chen","kaltsit",
	"texas","exusiai","exusiai","hoshiguma","swire","swire","lin","nian",
	"dusk","ling","chongyue","gear_pistol","gear_ring","gear_map","skill_chant","skill_shadow",
	"skill_fortify","skill_rain","skill_overload","skill_thorns","field_city","field_spire"
]
const LEGACY_40=[
	"flametail","flametail","flametail","amiya","amiya","amiya","chen","chen",
	"chen","kaltsit","kaltsit","texas","exusiai","exusiai","hoshiguma","swire",
	"swire","lin","lin","nian","nian","dusk","ling","chongyue",
	"chongyue","gear_pistol","gear_ring","gear_map","gear_scope","skill_chant","skill_chant","skill_shadow",
	"skill_fortify","skill_rain","skill_overload","skill_overload","skill_thorns","field_city","field_ring","field_spire"
]
const LEGACY_OTHER=["gear_mask","gear_scepter","field_tower","field_underground","field_core"]
const CORE_IDS=[
	"wang","lappland","saga","talulah","hellagur","thorns","mlynar","nearl",
	"muelsyse","gnosis","eyjafjalla","typhon","theresia","skadi","silverash","saria",
	"reed","gear_chixiao"
]
var errors=0
var checks=0
var book=Book.new()
var folder="user://crossline_catalog_%d_%d/"%[OS.get_process_id(),Time.get_ticks_usec()]

func check(ok,msg):
	checks+=1
	if ok:return
	errors+=1
	printerr("FAIL: ",msg)

func catalogue():
	var ids=[]
	for row in Cards.UNITS:ids.append(Book.D.HEROES[row[0]][4])
	for group in [Cards.CARD_UNITS,Cards.GEAR,Cards.ARTS,Cards.PLACES]:
		for row in group:ids.append(row[0])
	check(ids.size()==100 and book.pool.size()==667,"original 100 plus 437 plus 130")
	var counts=[0,0,0,0]
	var art=[]
	var traps=0
	var names={}
	for id in ids:
		var c=book.pool[id]
		check(ids.count(id)==1 and id!="" and id not in Cards.GENERATED,"unique collectible "+id)
		check(c.name!="" and not names.has(c.name) and c.detail!="" and c.effect!="" and c.effect.split("\n").size()<=4,"unique name and complete text "+id)
		names[c.name]=true
		check(c.cost is int and c.cost>=1 and c.cost<=Book.MAX_COST and c.core==(id in CORE_IDS),"cost and rarity "+id)
		check(c.faction in Book.FACTIONS,"valid affiliation "+id)
		if c.get("bypass",false):check("越过干员" in c.effect,"bypass disclosed "+id)
		counts[c.category]+=1
		match c.category:
			0:
				check(c.attack>=0 and c.health>=1 and c.traits is Array and c.faction in Book.FACTIONS,"operator fields "+id)
				if c.art>=0:
					check(c.art not in art and Book.D.HEROES[c.art][4]==id and Book.D.HEROES[c.art][0]==c.name,"portrait "+id)
					art.append(c.art)
				else:
					check(c.art==-3 and c.get("portrait","")==id,"card portrait ID "+id)
					var picture=Face.card_portrait(id)
					check(picture!=null and picture.get_size()==Vector2(Face.PORTRAIT_VIEWS[id].size),"loaded portrait "+id)
					art.append(id)
			1:
				check(c.durability>=1 and c.attack>0 and c.art>=0 and c.art<Book.D.ITEMS.size() and not c.has("health"),"equipment "+id)
			2:
				check(c.trap is bool and c.art is String and not c.has("health") and not c.has("attack"),"arts "+id)
				if c.trap:
					traps+=1
					check(c.trigger in ["play","deploy","attack"],"trap event "+id)
			3:
				check(c.duration==3 and c.art>=0 and c.art<Face.FIELD_VIEWS.size(),"field "+id)
				check(c.field_id==id,"independent field art ID "+id)
				var scene=Face.field_texture(c.field_id)
				if id in ["field_spire","field_city","field_tower"] or scene!=null:
					check(scene is Texture2D and scene.resource_path.ends_with("/"+id+".png"),"field texture "+id)
					if scene:
						var crop=Face.field_region(id,scene.get_size(),Vector2(252,221))
						check(Rect2(Vector2.ZERO,scene.get_size()).encloses(crop) and is_equal_approx(crop.size.aspect(),252.0/221.0),"field crop "+id)
	check(Face.field_texture("missing_field")==null,"missing scene uses district artwork")
	check(counts==[63,10,17,10] and art.size()==63 and traps==6,"operator / gear / art / field counts")
	check(book.available(0,0,[],["公共阵营"]).size()==4,"four universal operators")
	check(Face.PORTRAIT_VIEWS.size()==22 and Face.card_portrait("")==null,"card portraits exclude tokens")
	var reserves=["pub_scout","pub_guard","pub_medic","pub_agent"]
	check(book.available(0,0,[],[],"预备干员")==reserves,"reserve name search")
	for id in reserves:
		check(book.pool[id].name=="预备干员-"+book.pool[id].detail,"reserve role "+id)
	check(Book.FACTIONS.size()==28 and Book.UNIVERSAL==["罗德岛","公共阵营"],"28 including two universal groups")
	for faction in Book.FACTIONS:check(not book.available(0,0,[],[faction]).is_empty(),"coverage "+faction)
	for id in Cards.GENERATED:
		check(Cards.GENERATED.has(id) and not book.add(id),"generated only "+id)
	print("Catalog ",counts,"  portraits ",art.size(),"  traps ",traps,"  core ",CORE_IDS.size(),"  factions ",Book.FACTIONS.size())

func expansion():
	var counts=[0,0,0,0]
	var scenes={}
	var names={}
	var traps=0
	var visuals=0
	var relics={}
	var font=load("res://art/crossline/NotoSansSC-Names.ttf")
	var chars={}
	for id in book.pool:
		var c=book.pool[id]
		counts[c.category]+=1
		check(c.name!="" and c.name not in names,"unique card name "+id)
		names[c.name]=true
		for letter in c.name+c.effect+c.detail+c.get("subprofession","")+c.get("faction",""):
			if letter.unicode_at(0)>127:chars[letter]=true
		if c.get("trap",false):traps+=1
		check(c.faction in Book.FACTIONS,"faction "+id)
		if c.category==1:
			check(c.art not in relics and c.art>=0 and c.art<Book.D.ITEMS.size() and Book.D.ITEMS[c.art][0]==c.name,"relic "+id)
			relics[c.art]=true
			continue
		if not c.has("rule") and not c.has("scene"):continue
		check(c.cost is int and c.cost>=1 and c.cost<=10 and c.core is bool and c.get("rule",{}) is Dictionary and not c.effect.is_empty(),"schema "+id)
		check(not c.get("bypass",false) or "越过干员" in c.effect,"printed bypass "+id)
		var pic
		if c.category==0:
			check(c.faction in Book.FACTIONS and not c.subprofession.is_empty() and c.traits is Array and c.health>0 and c.attack>=0,"operator "+id)
			pic=Face.card_portrait(id)
		else:
			check(c.scene not in scenes,"unique scene "+id)
			scenes[c.scene]=true
			pic=Face.picture("scenes",c.scene)
		var size=Vector2(180,158) if c.category==0 else Vector2(280,246)
		check(pic is Texture2D and pic.get_size()==size and not pic.get_image().is_empty(),"decodable texture "+id)
		visuals+=1
		check(Face.recent.size()<=Face.CACHE_LIMIT,"bounded texture cache")
	var icons=0
	for id in Cards.SUMMONS:
		var token=Cards.GENERATED[id]
		for letter in token.name+token.effect:
			if letter.unicode_at(0)>127:chars[letter]=true
		var pic=Face.picture("summons",token.summon_art,"png")
		check(pic is Texture2D and not pic.get_image().is_empty(),"summon art "+id)
		icons+=1
	check(icons==Cards.SUMMONS.size(),"dedicated summon icons")
	check(Cards.GENERATED.ink_stone.name=="镜像","mirror display name")
	for id in ["snow_merc","seaborn_larva","music_note"]:
		var item=Cards.GENERATED[id]
		check(item.summon_art==id and Face.picture("summons",id,"png") is Texture2D,"token portrait "+id)
	print("Summon pictures ",icons)
	check(relics.size()==64,"distinct equipment icons")
	var groups={}
	check(Book.LEADERS.size()==54 and Book.LEADERS.slice(0,3)==["amiya","chen","kaltsit"],"stable leader roster")
	for id in Book.LEADERS:
		var hero=Cards.HEROES[id]
		check(id in book.pool,"leader in pool "+id)
		groups.get_or_add(hero.faction,[]).append(hero.route)
		var tex=load("res://art/portraits/%s.png"%id) if hero.portrait_source=="main" else Face.card_portrait(id)
		check(tex is Texture2D and not tex.get_image().is_empty(),"leader image "+id)
		for ch in hero.title+hero.name+hero.stream+hero.effect:
			if ch.unicode_at(0)>127:chars[ch]=true
	check(groups.size()==27,"27 dual factions")
	for group in Book.FACTIONS:
		if group!="公共阵营":check(groups[group].has("A") and groups[group].has("B"),"route pair "+group)
		for cat in 4:
			var matches=book.available(cat,0,[],[group])
			var expected=book.pool.keys().filter(func(id):return book.pool[id].category==cat and book.pool[id].faction==group)
			check(matches==expected and not matches.is_empty(),"all filters "+group+str(cat))
			if cat!=0:
				var n=[4,10,67,8][cat] if group=="公共阵营" else 2
				check(matches.size()==n,"distribution "+group+str(cat))
	for id in ["field_ring","field_underground","field_core","field_volsinii","field_arena","field_obsidian","field_sands"]:
		check(book.pool[id].scene==Cards.PACK.field_updates[id].scene,"scene swap "+id)
	for id in ["field_city","field_ring","field_tower","field_underground","field_core","field_spire","field_origin_battle","field_sarkaz_furnace"]:
		check(book.pool[id].faction=="公共阵营","legacy public "+id)
	for entry in Cards.PACK.gear_renames:
		check(book.pool[entry].name==Cards.PACK.gear_renames[entry].name,"stable ID "+entry)
	for letter in chars:check(font.has_char(letter.unicode_at(0)),"missing glyph "+letter)
	check(counts==[420,64,121,62] and traps==28 and scenes.size()==163 and visuals==520,"expansion composition")
	print("667 cards ",counts," traps ",traps," images ",visuals," glyphs ",chars.size())

func limits():
	for id in book.pool:
		var data=book.pool[id]
		var limit=1 if data.core else 3
		book.read("")
		for i in limit:
			check(id in book.available(data.category,1) and book.add(id),"add "+id)
		check(not book.add(id) and id not in book.available(data.category,1) and book.draft.size()==limit,"copy limit "+id)
		check(book.remove(id) and id in book.available(data.category,1),"remove "+id)
	book.read("")
	for id in ["wang","texas","amiya","pub_guard","kaltsit","pub_scout","skill_sweep","gear_lance","field_ring"]:
		check(book.add(id),"universal and two external factions "+id)
	check(book.external_factions(book.draft)==["炎","叙拉古"],"universal exclusions")
	check(not book.add("exusiai") and "外部阵营" in book.error and "exusiai" not in book.available(0,1),"third faction forbidden consistently")
	check(book.remove("texas") and book.add("exusiai"),"slot released by last copy")
	book.read("")
	check(book.add("gear_ursus_saber") and book.add("art_yan_stars") and book.add("gear_rhodes_seal"),"gear and arts use two slots")
	check(not book.add("field_sands") and not book.add("texas") and not book.add("trap_tara_undying"),"all types reject third affiliation")
	check(Cards.THEMES.size()==4,"four themes")
	for deck in [Cards.PRESET]+Cards.THEMES.values()+Cards.EXPANDED_THEMES.values():
		var n=0
		for id in deck:
			if book.pool[id].category==0:n+=1
		check(deck.size()==40 and n>=23 and n<=26 and book.play_issue(deck)=="" and book.external_factions(deck).size()==2,"legal theme curve")
		check(Duel.new().start(["amiya","chen"],[deck,Cards.PRESET],903),"playable theme")
		check(not book.valid_cards(deck+["skill_convert"]),"41st card rejected")
	for theme in Cards.THEMES:
		var external=book.external_factions(Cards.THEMES[theme])
		for name in theme.split("+"):check(name in external,"matches theme "+theme)

func legacy(version,original):
	var path=folder+"crossline_decks.json"
	var medals=folder+"crossline_achievements.cfg"
	var data={"version":1,"leader":"kaltsit","sets":{}}
	for id in Cards.ORIGINAL_HEROES:
		var group=Book.defaults()
		group.active=1
		group.slots[1]={"name":"旧卡组 "+version,"cards":original.duplicate()}
		group.slots[2]={"name":"其余旧卡","cards":LEGACY_OTHER.duplicate()}
		data.sets[id]=group
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var cfg=ConfigFile.new()
	cfg.set_value("progress","entry",1)
	cfg.set_value("progress","deck",1)
	cfg.set_value("progress","matches",7)
	cfg.save(medals)
	var old=FileAccess.get_sha256(path)
	var progress=FileAccess.get_sha256(medals)
	book.read(path)
	var record=Records.new()
	record.read(medals)
	check(not book.read_failed and book.leader==data.leader and book.draft==original and book.sets==data.sets,"unchanged legacy groups and active slot "+version)
	check(not book.complete and "阵营" in book.play_issue(book.draft),"legacy draft warning "+version)
	check(not record.save_failed and record.count==[1,1,0,0,0,7],"achievements "+version)
	check(FileAccess.get_sha256(path)==old and FileAccess.get_sha256(medals)==progress,"read-only migration "+version)
	check(book.write_slot(3,"未完成的副本") and book.slots[1].cards==original,"duplicate and retain mixed draft")
	book.read(path)
	check(book.draft==original and book.active==3 and book.slots[2].cards==LEGACY_OTHER,"round trip "+version)
	book.draft=Cards.PRESET.duplicate()
	book.draft[0]="wang"
	check(book.write_slot(4,"重复核心") and not book.complete,"over-core draft storable")
	book.read(path)
	check(not book.read_failed and book.draft.count("wang")==2 and "核心" in book.play_issue(book.draft),"over-core draft read and warned")
	check(not Duel.new().start(["amiya","chen"],[book.draft,Cards.PRESET],7),"engine refuses over-core deck")
	check(book.remove("wang") and book.add("pub_guard") and book.complete and book.write_slot(4,"已修正"),"edited draft now playable")
	book.read(path)
	check(book.complete and book.slots[1].cards==original and book.slots[3].cards==original,"correction preserves other slots")
	check(book.sets.size()==3 and book.switch_to("op_ifrit",0),"first switch "+version)
	book.read(path)
	check(book.sets.size()==4 and book.slots.size()==3 and book.leader=="op_ifrit" and book.sets.kaltsit.slots[1].cards==original,"lazy data "+version)
	for file in [path,medals]:DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	book.read("")
	catalogue()
	expansion()
	limits()
	for version in ["1.1.2","1.1.3","1.1.4","1.1.5","1.1.6"]:legacy(version,Cards.PRESET.slice(0,39)+["field_volsinii"] if version=="1.1.6" else LEGACY_40 if version>="1.1.4" else LEGACY_30)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("Crossline catalog assertions: ",checks,"  Failures: ",errors)
	quit(int(errors>0))
