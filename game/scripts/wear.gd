class_name Wear extends RefCounted
# Wardrobe tables. A look is a dictionary of small numbers, so it can be saved, sent to other players and checked against LIM.
# Mesh list entries: [mesh, texture, tint kind, roughness]. tint: "c" the garment colour, "n" the texture as it is, or a fixed Color
const GOLD := Color(0.83,0.58,0.16); const RED := Color(0.62,0.05,0.05)
const TOPS := [
 {"n":["هودي DZ","Hoodie DZ","DZ hoodie"],"cat":0,"sex":2,"body":"long","price":1200},
 {"n":["تيشيرت","T-shirt","T-shirt"],"cat":0,"sex":2,"body":"short","price":600,"m":[["tee","tee.jpg","c",0.88]]},
 {"n":["بولو","Polo","Polo"],"cat":0,"sex":2,"body":"short","price":800,"m":[["polo","polo.jpg","c",0.88]]},
 {"n":["كنزة وتنورة","Pull et jupe","Jumper and skirt"],"cat":0,"sex":1,"body":"long","price":1600},
 {"n":["قميص مخطط","Chemise rayée","Striped shirt"],"cat":0,"sex":2,"body":"long","price":1300,"m":[["shirt","shirt.jpg","c",0.85]]},
 {"n":["سترة جينز","Veste en jean","Denim jacket"],"cat":0,"sex":2,"body":"long","price":2400,"m":[["denimj","denimj.jpg","c",0.9]]},
 {"n":["كنزة صوف","Pull en laine","Wool jumper"],"cat":1,"sex":2,"body":"long","price":1500,"m":[["hoodie","sweater.jpg","c",0.95]]},
 {"n":["سترة شتوية","Doudoune","Padded jacket"],"cat":1,"sex":2,"body":"long","price":3200,"m":[["jacket","jacket.jpg","half",0.85]]},
 {"n":["بدلة رياضية","Survêtement","Tracksuit"],"cat":2,"sex":2,"body":"long","price":2200,"set":4,"m":[["hoodie","sweater.jpg","c",0.8],["tr_top","stripe.png","n",0.8]]},
 {"n":["طقم رياضي","Tenue de sport","Sports set"],"cat":2,"sex":1,"body":"short","full":true,"price":1700,"m":[["tee","tee.jpg","c",0.8],["sport","sport.jpg",Color(0.10,0.10,0.12),0.7]]},
 {"n":["بدلة رسمية","Costume","Suit"],"cat":3,"sex":2,"body":"long","full":true,"price":7500,"m":[["suit","suit","pale",0.8]]},
 {"n":["فستان سهرة","Robe de soirée","Evening dress"],"cat":3,"sex":1,"body":"dress","full":true,"price":6500,"m":[["even","even.jpg","c",0.55]]},
 {"n":["فستان صيفي","Robe d'été","Summer dress"],"cat":0,"sex":1,"body":"dress","full":true,"price":2600,"m":[["summer","summer.jpg","pale",0.9]]},
 {"n":["قشابية","Kachabia","Kachabia"],"cat":4,"sex":2,"body":"long","full":true,"price":4200,"m":[["robe_cape","robe.jpg","c",0.97]]},
 {"n":["قندورة","Gandoura","Gandoura"],"cat":4,"sex":2,"body":"long","full":true,"price":2800,"m":[["robe","caftan.jpg","c",0.93]]},
 {"n":["برنوس","Burnous","Burnous"],"cat":4,"sex":2,"body":"long","full":true,"price":9000,"m":[["robe","caftan.jpg",Color(0.98,0.95,0.86),0.93],["cloak","wool.jpg","c",0.97]]},
 {"n":["قفطان","Caftan","Caftan"],"cat":4,"sex":1,"body":"long","full":true,"price":9500,"m":[["caftan","caftan.jpg","c",0.55],["caf_front","gold.png","n",0.35],["caf_edge","gold.png","n",0.35]]},
 {"n":["جبة قبائلية","Robe kabyle","Kabyle dress"],"cat":4,"sex":1,"body":"dress","full":true,"price":5200,"m":[["kabyle","kabyle.jpg","c",0.9],["kab_band","kab.png","n",0.85],["blouse","","c",0.9]]},
 {"n":["بدلة عمل","Salopette","Work overalls"],"cat":0,"sex":0,"body":"short","full":true,"price":1800,"m":[["overall","overall.jpg","pale",0.9]]},
 {"n":["بدلة سباق","Combinaison de course","Race suit"],"cat":5,"sex":2,"body":"long","full":true,"price":8200,"m":[["race","race.jpg","c",0.6]]},
 {"n":["جلد الدراجات","Combinaison cuir","Biker leathers"],"cat":5,"sex":2,"body":"long","full":true,"price":7800,"m":[["biker","biker.jpg","c",0.4]]},
 {"n":["سموكن أبيض","Smoking blanc","White tuxedo"],"cat":3,"sex":0,"body":"long","full":true,"price":9800,"m":[["tux","tux.jpg","n",0.7]]},
 {"n":["بدلة بربطة فراشية","Costume nœud papillon","Bow-tie suit"],"cat":3,"sex":0,"body":"long","full":true,"price":8600,"m":[["bow","bow.jpg","lift",0.75]]},
 {"n":["بدلة مزدوجة","Costume croisé","Double-breasted suit"],"cat":3,"sex":0,"body":"long","full":true,"price":8900,"m":[["dbsuit","dbsuit.jpg","n",0.8]]},
 {"n":["طقم نسائي رسمي","Tailleur","Skirt suit"],"cat":3,"sex":1,"body":"suit","full":true,"price":7900,"m":[["fsuit","fsuit.jpg","lift",0.75]]},
 {"n":["زي البطل","Tenue de héros","Hero suit"],"cat":6,"sex":0,"body":"long","full":true,"price":6800,"m":[["hero","hero.jpg","c",0.45]]},
 {"n":["درع الفضاء","Armure spatiale","Space armour"],"cat":6,"sex":2,"body":"long","full":true,"price":15000,"m":[["hero","hero.jpg",Color(0.07,0.07,0.09),0.6],["jup","jup.jpg","c",0.38]]}]
const CATS := [["يومي","Quotidien","Everyday"],["شتوي","Hiver","Winter"],["رياضي","Sport","Sport"],["فاخر","Chic","Formal"],["تقليدي جزائري","Traditionnel","Algerian traditional"],["قيادة","Conduite","Driving"],["خيال","Fantaisie","Fantasy"]]
const BOTS := [
 {"n":["جينز","Jean","Jeans"],"sex":2,"price":900},{"n":["سروال قماش","Pantalon","Trousers"],"sex":2,"price":1100,"m":["trousers","trousers.jpg"]},{"n":["كارغو","Cargo","Cargo"],"sex":2,"price":1200,"m":["cargo","cargo.png"]},
 {"n":["سروال تقليدي","Saroual","Sarouel"],"sex":2,"price":1300,"m":["sarouel",""]},{"n":["سروال رياضي","Jogging","Track pants"],"sex":2,"price":900,"m":["trousers","trousers.jpg"],"x":"tr_pants"},{"n":["تنورة طويلة","Jupe longue","Long skirt"],"sex":1,"price":1400,"m":["skirt",""]}]
const SHOES := [
 {"n":["سنيكرز","Baskets","Sneakers"],"sex":2,"price":1500,"m":["shoes","shoes.jpg","c"]},{"n":["حذاء جري","Running","Running shoes"],"sex":2,"price":1900,"m":["shoe_run","sh_run.jpg","n"]},{"n":["جلد بني","Cuir marron","Brown leather"],"sex":2,"price":2600,"m":["shoe_brown","sh_brown.jpg","n"]},
 {"n":["حذاء رسمي","Richelieu","Oxford"],"sex":2,"price":3000,"m":["shoe_black","sh_black.jpg","n"]},{"n":["بوت القيادة","Bottes","Riding boots"],"sex":2,"price":3400,"m":["shoe_boot","sh_boot.jpg","n"]},{"n":["بوت قصير","Bottines","Ankle boots"],"sex":2,"price":2800,"m":["shoe_ankle","sh_ank","c"]},{"n":["بلغة","Ballerines","Flat shoes"],"sex":1,"price":1200,"m":["shoe_flat","sh_flat.jpg","c"]}]
const HATS := [
 {"n":["بدون","Aucun","None"],"price":0},{"n":["قبعة","Casquette","Cap"],"price":500,"m":["cap",""]},{"n":["بونيه","Bonnet","Beanie"],"price":450,"m":["beanie",""]},{"n":["فيدورا","Fedora","Fedora"],"price":1400,"m":["fedora","fedora.jpg"]},{"n":["بوب","Bob","Bucket hat"],"price":700,"m":["bucket",""]},
 {"n":["بيريه","Béret","Beret"],"price":800,"m":["beret",""]},{"n":["قبعة مسطحة","Casquette plate","Flat cap"],"price":900,"m":["flatcap",""]},{"n":["مظل","Chapeau de paille","Straw hat"],"price":850,"m":["straw",""],"fix":Color(0.80,0.62,0.34)},{"n":["شاشية","Chéchia","Chechia"],"price":1100,"m":["chechia",""]},{"n":["شاش","Chèche","Cheche turban"],"price":1200,"m":["cheche",""]},
 {"n":["خوذة ورشة","Casque de chantier","Hard hat"],"price":600,"m":["hardhat",""]},{"n":["سماعات","Casque audio","Headphones"],"price":2200,"m":["phones",""],"keep":true},{"n":["قبعة عالية","Haut-de-forme","Top hat"],"price":1900,"m":["tophat",""]},{"n":["قب القشابية","Capuche","Hood up"],"price":300,"m":["hood_up","robe.jpg"]}]
const GLASS := [{"n":["بدون","Aucune","None"],"price":0},{"n":["سوداء","Noires","Black"],"price":700,"m":["glasses","",Color(0.015,0.015,0.02)]},{"n":["وايفر","Wayfarer","Wayfarer"],"price":900,"m":["gl_way","gl_way.png",Color.WHITE]},{"n":["نحيفة","Fines","Slim"],"price":850,"m":["gl_slim","gl_slim.png",Color.WHITE]},{"n":["طبية","De vue","Clear"],"price":800,"m":["gl_clear","gl_clear.png",Color.WHITE]},{"n":["دائرية","Rondes","Round"],"price":950,"m":["gl_round","gl_round.png",Color.WHITE]},{"n":["درع رياضي","Masque sport","Sport shield"],"price":1300,"m":["aviator","",Color(0.10,0.04,0.01)]}]
const HAIRS := [ # id, name, sex, mesh, texture. Id 1 was the cap of older saves
 [0,["قصير","Court","Short"],0,"hair_a","hair_ma.png"],[5,["مموج","Ondulé","Wavy"],0,"hair_d","hair_md.png"],[6,["مدوّر","Rond","Rounded"],0,"hair_e","hair_me.png"],[7,["حلاقة","Ras","Cropped"],0,"hair_g","hair_mg.png"],[8,["أفرو","Afro","Afro"],2,"afro","hair_afro.png"],[9,["فوضوي","Décoiffé","Messy"],0,"messy","hair_messy.png"],[10,["مجعد","Bouclé","Curly"],0,"curly","hair_curlm.png"],[11,["أصلع","Chauve","Bald"],0,"",""],
 [2,["طويل","Long","Long"],1,"hair_a","hair_fa.png"],[3,["حجاب","Hijab","Hijab"],1,"hijab",""],[4,["ذيل حصان","Queue de cheval","Ponytail"],1,"hair_b","hair_fb.png"],[12,["كاريه","Carré","Bob"],1,"hair_d","hair_fd.png"],[13,["كاريه طويل","Carré long","Long bob"],1,"hair_e","hair_fe.png"],[14,["ضفيرة","Tresse","Braid"],1,"hair_g","hair_fg.png"],[15,["غرة","Frange","Fringe"],1,"bangs","hair_bang.png"],[16,["كاريه ملفوف","Carré bouclé","Curled bob"],1,"curly","hair_curlf.png"]]
const BEARDS := [{"n":["بدون","Aucune","None"]},{"n":["خفيفة","Naissante","Stubble"]},{"n":["ذقن","Bouc","Goatee"],"m":["goatee","goatee.png"]},{"n":["قصيرة","Courte","Short"],"m":["beard","beard.png"]},{"n":["طويلة","Longue","Long"],"m":["fullbeard","fullbeard.png"]},{"n":["شارب","Moustache","Moustache"],"m":["moust","moust.png"]}]
const NECK := [{"n":["بدون","Aucun","None"],"price":0},{"n":["سلسلة ذهبية","Chaîne or","Gold chain"],"price":3500},{"n":["سلسلة فضية","Chaîne argent","Silver chain"],"price":2100},{"n":["وشاح","Écharpe","Scarf"],"price":700}]
const WATCH := [{"n":["بدون","Aucune","None"],"price":0},{"n":["ساعة ذهبية","Montre or","Gold watch"],"price":6000},{"n":["ساعة سوداء","Montre noire","Black watch"],"price":1900}]
const BAG := [{"n":["بدون","Aucun","None"],"price":0},{"n":["حقيبة ظهر","Sac à dos","Backpack"],"price":1600},{"n":["حقيبة كتف","Sacoche","Cross-body bag"],"price":1200}]
const GLOVE := [{"n":["بدون","Aucun","None"],"price":0},{"n":["قفازات سوداء","Gants noirs","Black gloves"],"price":900},{"n":["قفازات جلد","Gants cuir","Leather gloves"],"price":1500},{"n":["قفازات سباق","Gants course","Race gloves"],"price":1900}]
const MASK := [{"n":["بدون","Aucun","None"],"price":0},{"n":["كمامة","Masque tissu","Cloth mask"],"price":200},{"n":["قناع حفلة","Loup de fête","Party mask"],"price":800},{"n":["قناع القط","Masque chat","Cat mask"],"price":950}]
const HELM := [{"n":["خوذة كاملة","Intégral","Full face"],"price":2500},{"n":["خوذة مفتوحة","Jet","Open face"],"price":1800}]
const FACE := [["1","1","1"],["2","2","2"],["3","3","3"],["4","4","4"]]
const AGE := [["شاب","Jeune","Young"],["كهل","Mûr","Middle-aged"],["شيخ","Âgé","Elderly"]]
const BUILD := [["نحيف","Mince","Slim"],["عادي","Moyen","Average"],["قوي","Costaud","Broad"]]
const TALL := [["قصير","Petit","Short"],["متوسط","Moyen","Medium"],["طويل","Grand","Tall"]]
const COL := [Color(0.05,0.05,0.06),Color(0.93,0.93,0.92),Color(0.70,0.06,0.07),Color(0.02,0.40,0.18),Color(0.08,0.20,0.55),Color(0.80,0.30,0.50),Color(0.85,0.62,0.12),Color(0.40,0.42,0.45),Color(0.36,0.22,0.12),Color(0.78,0.66,0.46),Color(0.05,0.08,0.20),Color(0.42,0.66,0.86),Color(0.42,0.05,0.14),Color(0.33,0.12,0.45),Color(0.85,0.33,0.06),Color(0.35,0.42,0.24)]
const PANT := [Color(0.11,0.17,0.30),Color(0.05,0.05,0.06),Color(0.45,0.38,0.27),Color(0.35,0.36,0.38),Color(0.90,0.89,0.84),Color(0.24,0.30,0.18),Color(0.24,0.14,0.09),Color(0.30,0.42,0.60)]
const LIM := {"f":1,"skin":3,"face":3,"age":2,"build":2,"tall":2,"hair":16,"hc":5,"beard":5,"top":26,"tc":15,"bot":5,"pants":7,"shoe":6,"shc":15,"hat":13,"htc":15,"glasses":6,"neck":3,"nc":15,"watch":2,"bag":2,"bgc":15,"glove":3,"mask":3,"mc":15,"helm":1,"hmc":15}
const DEF := {"f":0,"skin":1,"face":0,"age":0,"build":1,"tall":1,"hair":0,"hc":0,"beard":1,"top":0,"tc":0,"bot":0,"pants":0,"shoe":0,"shc":1,"hat":0,"htc":2,"glasses":1,"neck":0,"nc":2,"watch":0,"bag":0,"bgc":0,"glove":0,"mask":0,"mc":1,"helm":0,"hmc":0}
# slot of the shop -> table (index in the look)
const SLOT := {"top":TOPS,"bot":BOTS,"shoe":SHOES,"hat":HATS,"glasses":GLASS,"neck":NECK,"watch":WATCH,"bag":BAG,"glove":GLOVE,"mask":MASK,"helm":HELM}
static func fits(d: Dictionary, f: int) -> bool: return int(d.get("sex",2)) == 2 or int(d.get("sex",2)) == f
static func hair(id: int) -> Array:
	for h in HAIRS: if h[0] == id: return h
	return HAIRS[0]
static func clean(l) -> Dictionary: # any saved or received look -> a valid one
	var o := DEF.duplicate()
	if l is Dictionary: for k in LIM: if l.has(k) and (l[k] is int or l[k] is float or l[k] is bool): o[k] = clampi(int(l[k]),0,LIM[k])
	if l is Dictionary and o.f == 0 and o.hair == 1: o.hair = 7; if not l.has("hat"): o.hat = 1 # the cap used to be a hair style
	if l is Dictionary and o.f == 0 and o.top == 3: o.top = 7
	if int(hair(o.hair)[2]) != 2 and int(hair(o.hair)[2]) != o.f: o.hair = 2 if o.f == 1 else 0
	if o.f == 1: o.beard = 0
	if int(TOPS[o.top].sex) != 2 and int(TOPS[o.top].sex) != o.f: o.top = 10
	if o.hair == 3: o.hat = 0 # nothing over a hijab
	for s in ["top","bot","shoe"]: if not fits(SLOT[s][o[s]],o.f): o[s] = 1 if s == "top" else 0
	return o
static func random(r: RandomNumberGenerator) -> Dictionary: # passers-by: age, clothes and extras that go together
	var l := DEF.duplicate(); var f := r.randi()%2; var a: int = [0,0,0,1,1,2][r.randi()%6]; l.f = f; l.age = a; l.skin = [0,1,1,1,2,2,3][r.randi()%7]; l.face = r.randi()%4; l.build = [0,1,1,2][r.randi()%4]; l.tall = r.randi()%3; l.tc = r.randi()%16; l.pants = r.randi()%8; l.htc = r.randi()%16; l.bgc = r.randi()%16; l.nc = r.randi()%16; l.shc = [0,1,1,7,8][r.randi()%5]; l.hmc = r.randi()%16
	if f == 1:
		l.hair = [3,3,3,3,2,4,12,14,16,13][r.randi()%10]; l.hc = r.randi()%6 if l.hair == 3 else r.randi()%3; l.top = [3,3,1,4,5,6,7,10,12,13,16,17][r.randi()%12]; l.bot = [0,0,1,5,5][r.randi()%5]; l.shoe = [0,1,5,6][r.randi()%4]; l.beard = 0; l.bag = 2 if r.randf() < 0.35 else 0
		if l.hair == 3 and l.top in [1,12,17]: l.top = [3,4,6,16][r.randi()%4]
	else:
		l.hair = [0,5,6,7,7,9,10,11][r.randi()%8]; l.hc = r.randi()%3 if a < 2 else 3; l.beard = [0,1,1,2,3,5][r.randi()%6] if a < 2 else [3,4,5,0][r.randi()%4]; l.top = [0,1,2,4,5,6,7,8,8,10,13,14][r.randi()%12] if a < 2 else [13,14,15,13,10,7][r.randi()%6]; l.bot = [0,0,1,2,4][r.randi()%5]; l.shoe = [0,0,1,2,3][r.randi()%5]; l.hat = [1,2,8,6,9][r.randi()%5] if r.randf() < (0.25 if a < 2 else 0.6) else 0; l.bag = 1+r.randi()%2 if r.randf() < 0.2 and a == 0 else 0
		if l.top in [13,14]: l.tc = [8,9,1,7,0,15][r.randi()%6]
	l.glasses = 1+r.randi()%6 if r.randf() < 0.2 else 0; if r.randf() < 0.15: l.neck = 3
	if r.randf() < 0.12: l.watch = 1+r.randi()%2
	return l
