extends RefCounted

# Progress is shared between operators and independent of the current floor save.
const CAP=18
const BONUS_PER_LEVEL=10
const STEPS=[5,8,12,15,18]
const RULES=["商店商品价格 +3 金币","精英与首领生命额外 +25%","初始攻击力 -10%","技能冷却时间 +15%","初始生命和护甲各 -1"]
var path=""
var highest=0
var choice=0
var level=0
var unlocked=false
var failed=false

func read(file):
	path=file
	highest=0
	failed=false
	if FileAccess.file_exists(path):
		var cfg=ConfigFile.new()
		failed=cfg.load(path)!=OK
		if not failed:
			var saved=cfg.get_value("regular","highest",0)
			if saved is int:highest=clampi(saved,0,CAP)
	choice=highest

func begin(contract):
	choice=clampi(choice,0,highest)
	level=0 if contract else choice
	unlocked=false

func clear_level():
	if level!=highest or highest>=CAP:return
	highest+=1
	unlocked=true
	if path.is_empty():return
	var cfg=ConfigFile.new()
	cfg.set_value("regular","highest",highest)
	failed=cfg.save(path+".tmp")!=OK or DirAccess.rename_absolute(path+".tmp",path)!=OK

func enemy_scale():
	return 1.0+level*BONUS_PER_LEVEL/100.0

func health_scale(strong):
	return enemy_scale()*(1.25 if strong and level>=8 else 1.0)

func surcharge():
	return 3 if level>=5 else 0

func base_attack():
	return 0.90 if level>=12 else 1.0

func cooldown():
	return 1.15 if level>=15 else 1.0

func cap_loss():
	return int(level>=18)
