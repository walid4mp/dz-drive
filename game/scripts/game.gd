extends Node
const SAVE := "user://save.json"
const LN := ["ar","fr","en"]
const TX := {
"play":["اللعب","JOUER","PLAY"],"cars":["المركبات","Véhicules","Vehicles"],"map":["الخريطة","Carte","Map"],"multi":["متعدد اللاعبين","Multijoueur","Multiplayer"],"settings":["الإعدادات","Paramètres","Settings"],"character":["الشخصية","Personnage","Character"],"missions":["المهمات","Missions","Missions"],"profile":["الملف الشخصي","Profil","Profile"],
"tap":["المس الشاشة للبدء","Touchez pour commencer","Tap to start"],"loading":["جاري التحميل","Chargement","Loading"],"garage":["المرآب","Garage","Garage"],"buy":["شراء","Acheter","Buy"],"select":["اختيار","Choisir","Select"],"selected":["مركبتك الحالية","Véhicule actuel","Current vehicle"],"custom":["تخصيص","Modifier","Customize"],"save":["حفظ","Enregistrer","Save"],"back":["رجوع","Retour","Back"],
"speed":["السرعة","Vitesse","Top speed"],"accel":["التسارع","Accélération","Acceleration"],"brake":["المكابح","Freins","Brakes"],"grip":["الثبات","Adhérence","Grip"],"paint":["الطلاء","Peinture","Paint"],"wheels":["العجلات","Jantes","Wheels"],"stripes":["الخطوط","Bandes","Stripes"],"plate":["اللوحة","Plaque","Plate"],
"body":["الشخصية","Corps","Body"],"skin":["البشرة","Peau","Skin"],"hair":["الشعر","Cheveux","Hair"],"haircol":["لون الشعر","Couleur cheveux","Hair colour"],"top":["الملابس","Haut","Outfit"],"topcol":["لون الملابس","Couleur haut","Outfit colour"],"pants":["السروال","Pantalon","Trousers"],"extras":["إضافات","Accessoires","Extras"],
"algmap":["خريطة الجزائر","Carte de l'Algérie","Map of Algeria"],"travel":["انتقال","Y aller","Travel"],"here":["أنت هنا","Vous êtes ici","You are here"],"kmh":["كم/س","km/h","km/h"],"m":["م","m","m"],
"pause":["إيقاف مؤقت","Pause","Paused"],"resume":["متابعة","Reprendre","Resume"],"quit":["القائمة الرئيسية","Menu principal","Main menu"],"cancelm":["إلغاء المهمة","Abandonner","Cancel mission"],"resetcar":["إرجاع السيارة إلى الطريق","Remettre sur la route","Reset car"],
"free":["قيادة حرة","Conduite libre","Free drive"],"delivery":["توصيل طرد","Livraison","Delivery"],"taxi":["سائق أجرة","Chauffeur de taxi","Taxi driver"],"rush":["تحدي السرعة","Défi vitesse","Speed challenge"],"race":["سباق المدينة","Course en ville","City race"],
"d_delivery":["خذ الطرد وأوصله قبل انتهاء الوقت","Livrez le colis à temps","Deliver the parcel in time"],"d_taxi":["أوصل الراكب إلى وجهته","Déposez le passager","Drop the passenger off"],"d_rush":["مرّ بكل النقاط قبل انتهاء الوقت","Passez tous les points","Hit every checkpoint in time"],"d_race":["لفة واحدة ضد 5 منافسين","Un tour contre 5 rivaux","One lap against 5 rivals"],
"start":["ابدأ المهمة","Commencer","Start"],"goto_pick":["توجه إلى نقطة الاستلام","Allez au point de collecte","Go to the pickup"],"goto_drop":["أوصل الطرد إلى الوجهة","Livrez le colis","Deliver the parcel"],"goto_pass":["توجه إلى الراكب","Allez chercher le client","Go to the passenger"],"goto_dest":["أوصل الراكب إلى وجهته","Déposez le client","Drop off the passenger"],"goto_cp":["نقطة العبور التالية","Prochain point","Next checkpoint"],"goto_race":["السباق","Course","Race"],"pos":["المركز","Position","Position"],
"done":["أحسنت! اكتملت المهمة","Mission réussie !","Mission complete!"],"fail":["انتهى الوقت","Temps écoulé","Time's up"],"result":["النتائج","Résultats","Results"],"reward":["المكافأة","Récompense","Reward"],"cont":["متابعة","Continuer","Continue"],"time":["الوقت","Temps","Time"],"go":["انطلق!","Partez !","GO!"],"wrongcar":["اركب سيارتك أولاً","Montez en voiture","Get in your car first"],
"level":["المستوى","Niveau","Level"],"dist":["المسافة","Distance","Distance"],"races":["السباقات","Courses","Races"],"wins":["الانتصارات","Victoires","Wins"],"mdone":["المهمات المكتملة","Missions réussies","Missions done"],"cities":["المدن المكتشفة","Villes visitées","Cities visited"],"ach":["الإنجازات","Succès","Achievements"],"name":["الاسم","Nom","Name"],
"daily":["التحديات اليومية","Défis du jour","Daily challenges"],"dc_km":["قُد 5 كم","Roulez 5 km","Drive 5 km"],"dc_m":["أكمل مهمتين","Terminez 2 missions","Finish 2 missions"],"dc_c":["زر مدينتين","Visitez 2 villes","Visit 2 cities"],"claim":["استلام","Récupérer","Claim"],"claimed":["تم الاستلام","Récupéré","Claimed"],
"a_first":["أول مهمة","Première mission","First mission"],"a_km":["سائق 25 كم","25 km parcourus","25 km driver"],"a_win":["ملك الكورنيش","Roi de la corniche","King of the corniche"],"a_all":["مستكشف الجزائر","Explorateur","Explorer of Algeria"],"a_car":["جامع السيارات","Collectionneur","Car collector"],"a_200":["فوق 200 كم/س","Plus de 200 km/h","Over 200 km/h"],
"language":["اللغة","Langue","Language"],"music":["الموسيقى","Musique","Music"],"sfx":["المؤثرات","Effets","Effects"],"quality":["جودة الرسومات","Qualité","Graphics"],"low":["منخفضة","Basse","Low"],"med":["متوسطة","Moyenne","Medium"],"high":["عالية","Haute","High"],"sens":["حساسية التوجيه","Sensibilité","Steering"],"autogas":["تسارع تلقائي","Accélération auto","Auto throttle"],"on":["مفعّل","Activé","On"],"off":["معطّل","Désactivé","Off"],
"lan":["اللعب مع أصدقائك على نفس شبكة WiFi","Jouez avec vos amis sur le même WiFi","Play with friends on the same WiFi"],"host":["إنشاء غرفة","Créer un salon","Create room"],"join":["انضمام","Rejoindre","Join"],"rooms":["الغرف القريبة","Salons proches","Nearby rooms"],"search":["جاري البحث عن غرف...","Recherche...","Searching for rooms..."],"ip":["أو اكتب عنوان المضيف","Ou adresse de l'hôte","Or type the host address"],"youraddr":["عنوانك","Votre adresse","Your address"],"players":["اللاعبون","Joueurs","Players"],"connfail":["تعذر الاتصال بالغرفة","Connexion impossible","Could not join the room"],"lost":["انقطع الاتصال بالغرفة","Connexion perdue","Room connection lost"],"online_note":["الغرف والصوت يعملان على نفس شبكة WiFi. اللعب عبر الإنترنت يحتاج إلى خادم لم يُشغّل بعد.","Salons et voix sur le même WiFi. Le jeu en ligne nécessite un serveur, pas encore lancé.","Rooms and voice work on the same WiFi. Online play needs a server that is not running yet."],
"nomoney":["رصيد العملات غير كافٍ","Pas assez de pièces","Not enough coins"],"enter":["ركوب","Monter","Enter"],"exit":["نزول","Sortir","Exit"],"run":["ركض","Courir","Run"],"wave":["تحية","Saluer","Wave"],"sit":["جلوس","S'asseoir","Sit"],
"q1":["مرحباً بالجميع","Salut tout le monde","Hello everyone"],"q2":["لنبدأ سباقاً؟","On fait la course ?","Shall we race?"],"q3":["نعم","Oui","Yes"],"q4":["اتبعوني","Suivez-moi","Follow me"],"welcome":["قيادة حرة في عالم مفتوح","Conduite libre en monde ouvert","Free driving in an open world"],
"nowfree":["مجاني","Gratuit","Free"],"was":["السعر السابق","Ancien prix","Former price"],"freeall":["كل شيء مجاني للتجربة","Tout est gratuit à l'essai","Everything is free to try"],"engine":["المحرك","Moteur","Engine"],"susp":["خفض السيارة","Rabaissement","Ride height"],"wing":["الجناح الخلفي","Aileron","Rear wing"],"stock":["أصلي","Origine","Stock"],
"wanted":["الشرطة تلاحقك","La police vous poursuit","Police are after you"],"escaped":["أفلتّ من الشرطة","Vous avez semé la police","You lost the police"],"arrested":["أوقفتك الشرطة","Arrêté par la police","Pulled over by the police"],"ambcome":["سيارة الإسعاف في الطريق","L'ambulance arrive","Ambulance on its way"],"fainted":["أُغمي عليك","Vous avez perdu connaissance","You fainted"],"revived":["ساعدك صديقك على النهوض","Un ami vous a relevé","A friend helped you up"],"hospital":["استعدت وعيك في المستشفى","Vous vous réveillez à l'hôpital","You woke up at the hospital"],"help":["مساعدة","Aider","Help up"],
"kit":["علبة الإسعاف","Trousse de soins","First-aid kit"],"nokit":["لا تحتاج العلاج أو نفدت العلب","Pas besoin de soin ou plus de trousse","No need to heal, or no kits left"],"healed":["استعدت جزءاً من صحتك","Santé partiellement restaurée","Some health restored"],"safezone":["منطقة آمنة","Zone sûre","Safe zone"],"noammo":["نفدت كرات الطلاء","Plus de billes de peinture","Out of paintballs"],"torch":["المصباح","Lampe","Torch"],"paintgun":["مسدس الطلاء","Pistolet à peinture","Paint marker"],"bag":["الحقيبة","Sac","Bag"],
"driftpts":["نقاط الدريفت","Points de drift","Drift points"],"wheelie":["رفع العجلة","Roue arrière","Wheelie"],"drift":["تحدي الدريفت","Défi drift","Drift challenge"],"d_drift":["اجمع 1500 نقطة في 90 ثانية","Faites 1500 points en 90 secondes","Score 1500 points in 90 seconds"],"inter":["رحلة إلى وجهة","Voyage","Trip"],"d_inter":["سافر إلى مكان حقيقي على الخريطة","Rejoignez un lieu réel de la carte","Drive to a real place on the map"],"goto_city":["توجه إلى","Direction","Head to"],"takeme":["أوصلني إلى","Emmenez-moi à","Take me to"],"arrived":["وصلت إلى وجهتك","Vous êtes arrivé","You have arrived"],"gpsset":["الوجهة","Destination","Destination"],
"hood":["غطاء المحرك","Capot","Bonnet"],"boot":["الصندوق","Coffre","Boot"],"carlocked":["السيارة مقفلة، استعمل المفتاح","Voiture verrouillée, utilisez la clé","Car is locked, use the key"],"keyfar":["أنت بعيد عن سيارتك","Vous êtes trop loin","You are too far from your car"],"locked":["تم قفل السيارة","Voiture verrouillée","Car locked"],"unlocked":["تم فتح السيارة","Voiture déverrouillée","Car unlocked"],
"wantsride":["يريد الركوب معك","veut monter avec vous","wants to ride with you"],"invites":["يدعوك إلى سيارته","vous invite dans sa voiture","invites you into their car"],"inride":["أنت الآن راكب مع","Vous êtes passager de","You are riding with"],"refused":["رفض الطلب","a refusé","declined"],"gotout":["نزل من السيارة","est descendu","got out"],"accept":["قبول","Accepter","Accept"],"refuse":["رفض","Refuser","Decline"],
"gem":["جوهرة مخفية","Gemme cachée","Hidden gem"],"found":["اكتشفت مكاناً","Lieu découvert","Place discovered"],"phone":["الهاتف","Téléphone","Phone"],"contacts":["جهات الاتصال","Contacts","Contacts"],"nofriends":["لا يوجد أصدقاء متصلون. أنشئ غرفة أو انضم إليها من متعدد اللاعبين.","Aucun ami connecté. Créez ou rejoignez un salon.","No friends connected. Create or join a room from Multiplayer."],"invite":["ادعُه للركوب","Inviter à bord","Invite to ride"],"askride":["اطلب الركوب","Demander à monter","Ask for a ride"],"sharedest":["أرسل وجهتي","Partager ma destination","Share my destination"],"shareloc":["أرسل موقعي","Partager ma position","Share my location"],"sent":["تم الإرسال","Envoyé","Sent"],"showmap":["حدد مكانه","Localiser","Locate"],"mute":["كتم","Muet","Mute"],"unmute":["إلغاء الكتم","Réactiver","Unmute"],
"voice":["المحادثة الصوتية","Voix","Voice chat"],"v_off":["مغلق","Coupé","Off"],"v_ptt":["اضغط لتتكلم","Appuyer pour parler","Push to talk"],"v_open":["ميكروفون مفتوح","Micro ouvert","Open mic"],"c_near":["القريبون","À proximité","Nearby"],"c_all":["كل الغرفة","Tout le salon","Whole room"],"c_car":["داخل السيارة","Dans la voiture","In the car"],"places":["أماكن","Lieux","Places"],"garages":["محطات وصيدليات","Stations et pharmacies","Fuel and pharmacies"],
"control":["طريقة التوجيه","Direction","Steering mode"],"m_btn":["أزرار","Boutons","Buttons"],"m_whl":["مقود","Volant","Wheel"],"m_tilt":["إمالة الهاتف","Inclinaison","Tilt"],"m_hyb":["إمالة + أزرار","Mixte","Tilt + buttons"],"tsens":["حساسية الإمالة","Sensibilité inclinaison","Tilt sensitivity"],"tinv":["عكس الإمالة","Inverser l'inclinaison","Invert tilt"],"calib":["معايرة الآن","Calibrer","Calibrate now"],"wsize":["حجم المقود","Taille du volant","Wheel size"],"assist":["مساعد الدريفت","Aide au drift","Drift assist"],"autoeng":["تشغيل المحرك عند الركوب","Démarrage auto","Start engine on entry"],"tod":["وقت اليوم","Heure","Time of day"],"t_auto":["تلقائي","Auto","Auto"],"t_day":["نهار","Jour","Day"],"t_night":["ليل","Nuit","Night"],"wx":["الطقس","Météo","Weather"],"w_sun":["صحو","Clair","Clear"],"w_rain":["مطر","Pluie","Rain"],"hudedit":["تحريك الأزرار","Déplacer les boutons","Move buttons"],"hudhint":["اسحب أي زر لنقله، ثم غيّر حجمه","Glissez un bouton puis changez sa taille","Drag a button, then resize it"],"resetb":["إعادة الضبط","Réinitialiser","Reset"],"t_drive":["القيادة","Conduite","Driving"],"t_game":["اللعبة","Jeu","Game"],
"talk":["تحدث","Parler","Talk"],"dg_hi":["سلّم عليه","Saluer","Say hello"],"dg_dir":["اسأله عن الطريق","Demander le chemin","Ask the way"],"dg_ride":["ادعُه للركوب معك","Proposer de l'emmener","Offer a ride"],"dg_joke":["اطلب نكتة","Demander une blague","Ask for a joke"],"dg_bye":["إلى اللقاء","Au revoir","Goodbye"],"getoff":["نزول الراكب","Descendre","Drop off"],"chan":["من يسمعك","Qui vous entend","Who hears you"],"vvol":["صوت الأصدقاء","Volume des amis","Friends volume"],"hurtfx":["وميض الإصابة","Flash de blessure","Injury flash"],"gate":["سفر","Voyager","Travel"]
}
const CARS := [
 {"id":"nour","dr":"fwd","n":["نور","Nour","Nour"],"cls":["شعبية","Populaire","Popular"],"price":0,"v":165,"a":6.2,"b":15,"g":6.5,"col":0,"eng":"i4"},
 {"id":"scooter","n":["زينة 125","Zina 125","Zina 125"],"cls":["سكوتر","Scooter","Scooter"],"price":2500,"v":105,"a":5.4,"b":11,"g":6.4,"col":9,"eng":"sc"},
 {"id":"golf","dr":"fwd","n":["Golf 8","Golf 8","Golf 8"],"cls":["هاتشباك","Compacte","Hatchback"],"price":7500,"v":205,"a":7.8,"b":18,"g":7.8,"col":1,"w":0,"eng":"i4"},
 {"id":"atlas","dr":"fwd","n":["أطلس","Atlas","Atlas"],"cls":["شعبية","Populaire","Popular"],"price":6000,"v":180,"a":6.8,"b":16,"g":6.8,"col":1,"eng":"i4"},
 {"id":"sahra","dr":"rwd","n":["صحراء","Sahra","Sahra"],"cls":["شاحنة خفيفة","Pick-up","Pickup"],"price":9000,"v":170,"a":7.0,"b":16,"g":7.4,"col":3,"eng":"diesel"},
 {"id":"enduro","n":["تارقي 450","Targui 450","Targui 450"],"cls":["دراجة صحراوية","Moto enduro","Enduro bike"],"price":11000,"v":160,"a":9.6,"b":15,"g":7.4,"col":7,"eng":"m1"},
 {"id":"naked","n":["رايس 700","Raïs 700","Rais 700"],"cls":["دراجة نارية","Roadster","Roadster bike"],"price":14000,"v":215,"a":11.0,"b":18,"g":8.0,"col":2,"eng":"m2"},
 {"id":"wahrani","dr":"rwd","n":["وهراني","Wahrani","Wahrani"],"cls":["معدلة","Tuning","Tuned"],"price":15000,"v":215,"a":9.2,"b":19,"g":8.2,"col":7,"eng":"turbo"},
 {"id":"djurdjura","dr":"awd","n":["جرجرة","Djurdjura","Djurdjura"],"cls":["دفع رباعي","4x4","4x4"],"price":18000,"v":195,"a":8.2,"b":18,"g":8.4,"col":3,"eng":"diesel"},
 {"id":"golfgti","dr":"fwd","n":["Golf 8 GTI","Golf 8 GTI","Golf 8 GTI"],"cls":["هاتشباك رياضية","Compacte sportive","Hot hatch"],"price":24000,"v":250,"a":10.2,"b":22,"g":8.8,"col":4,"w":1,"eng":"turbo"},
 {"id":"bahdja","dr":"rwd","n":["البهجة","El Bahdja","El Bahdja"],"cls":["فاخرة","Luxe","Luxury"],"price":26000,"v":240,"a":9.4,"b":20,"g":8.0,"col":2,"eng":"v6"},
 {"id":"sport","n":["براق 1000","Boraq 1000","Boraq 1000"],"cls":["دراجة رياضية","Moto sportive","Sport bike"],"price":32000,"v":299,"a":14.6,"b":21,"g":9.0,"col":4,"eng":"m4"},
 {"id":"golfr","dr":"awd","n":["Golf 8 R","Golf 8 R","Golf 8 R"],"cls":["رياضية رباعية الدفع","Sportive 4x4","AWD hot hatch"],"price":36000,"v":270,"a":12.0,"b":24,"g":9.3,"col":7,"w":4,"eng":"turbo"},
 {"id":"corniche","dr":"rwd","n":["كورنيش","Corniche","Corniche"],"cls":["رياضية","Sport","Sport"],"price":38000,"v":275,"a":11.5,"b":23,"g":9.0,"col":4,"eng":"v8"},
 {"id":"fennec","dr":"rwd","n":["فنك","Fennec","Fennec"],"cls":["خارقة","Supercar","Supercar"],"price":75000,"v":325,"a":14.5,"b":27,"g":10.0,"col":6,"eng":"v10"}]
const PAINT := [Color(0.93,0.93,0.93),Color(0.42,0.45,0.50),Color(0.012,0.012,0.016),Color(0.62,0.45,0.24),Color(0.60,0.008,0.014),Color(0.95,0.55,0.0),Color(0.02,0.42,0.12),Color(0.01,0.12,0.62),Color(0.25,0.04,0.48),Color(0.0,0.45,0.50)]
const CLOTH := [Color(0.05,0.05,0.06),Color(0.93,0.93,0.92),Color(0.70,0.06,0.07),Color(0.02,0.40,0.18),Color(0.08,0.20,0.55),Color(0.80,0.30,0.50),Color(0.85,0.62,0.12),Color(0.40,0.42,0.45)]
const PANT := [Color(0.11,0.17,0.30),Color(0.05,0.05,0.06),Color(0.45,0.38,0.27),Color(0.35,0.36,0.38)]
const SKIN := [Color(0.93,0.74,0.60),Color(0.84,0.62,0.46),Color(0.68,0.46,0.31),Color(0.42,0.27,0.18)]
const HAIRC := [Color(0.05,0.035,0.03),Color(0.20,0.11,0.06),Color(0.50,0.32,0.15),Color(0.80,0.72,0.62),Color(0.10,0.18,0.36),Color(0.45,0.10,0.18)]
const REG := [
 {"id":"algiers","n":["الجزائر العاصمة","Alger","Algiers"],"ll":[3.06,36.75],"d":["خريطة العاصمة الحقيقية بحجمها الكامل","Le vrai plan d'Alger, taille réelle","The real map of Algiers at full size"]},
 {"id":"oran","n":["وهران","Oran","Oran"],"ll":[-0.64,35.70],"d":["خريطة وهران الحقيقية بحجمها الكامل","Le vrai plan d'Oran, taille réelle","The real map of Oran at full size"]},
 {"id":"constantine","n":["قسنطينة","Constantine","Constantine"],"ll":[6.61,36.36],"d":["خريطة قسنطينة الحقيقية وجسورها فوق وادي الرمال","Le vrai plan et les ponts sur le Rhumel","The real map and the bridges over the Rhumel"]},
 {"id":"annaba","n":["عنابة","Annaba","Annaba"],"ll":[7.77,36.90],"d":["الساحل والبازيليك","Plages et basilique","Beaches and the basilica"]},
 {"id":"tlemcen","n":["تلمسان","Tlemcen","Tlemcen"],"ll":[-1.32,34.88],"d":["المنصورة والجبال الخضراء","Mansourah et montagnes","Mansourah and green hills"]},
 {"id":"ghardaia","n":["غرداية","Ghardaïa","Ghardaia"],"ll":[3.67,32.49],"d":["وادي مزاب والواحة","Vallée du M'Zab","The M'Zab valley"]},
 {"id":"sahara","n":["تمنراست والصحراء","Tamanrasset, Sahara","Tamanrasset, Sahara"],"ll":[5.53,22.79],"d":["الكثبان والهقار والواحات","Dunes, Hoggar et oasis","Dunes, Hoggar and oases"]},
 {"id":"dz","n":["الطرق السريعة بين الولايات","Autoroutes entre wilayas","Highways between wilayas"],"ll":[2.6,35.4],"d":["53 ولاية مرتبطة بطرق حقيقية المسار، المسافات مصغّرة 10 مرات","53 wilayas reliées, vrais tracés, distances divisées par 10","53 wilayas linked by real routes, distances cut to 1/10"]}]
var from := 1; var race_seed := 0
var s := {}
var region := 0; var pending := ""; var toast := ""
var music: AudioStreamPlayer; var pool := []
func defaults() -> Dictionary:
	return {"lang":0,"name":"Player DZ","coins":8000,"xp":0,"car":"nour","own":{"nour":{"c":0,"w":0,"s":0,"p":0}},"look":{"f":0,"skin":1,"hair":0,"hc":0,"top":0,"tc":0,"pants":0,"glasses":1,"beard":1},"km":0.0,"races":0,"wins":0,"mdone":0,"vmax":0.0,"cities":[],"music":0.6,"sfx":0.8,"q":1,"sens":1.0,"auto":false,"day":"","dk":0.0,"dm":0,"dc":[],"dcl":[],"region":1,"cm":0,"assist":true,"autoeng":true,"items":{"kit":3,"paint":60},"dbest":0,"lm":[],"found":[],"tod":0,"wx":0,"hud":{},"tsens":1.0,"tinv":false,"tcal":0.0,"wsize":1.0,"splat":true,"drv":[],"friends":[]}
func _ready() -> void:
	s = defaults()
	if FileAccess.file_exists(SAVE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if d is Dictionary: for k in d: if s.has(k): s[k] = d[k]
	unlock(); region = clampi(int(s.region),0,7); day_check()
	music = AudioStreamPlayer.new(); var st: AudioStreamWAV = load("res://snd/music.wav"); st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_end = int(st.get_length()*st.mix_rate); music.stream = st; add_child(music); music.play(); vol()
	for k in 5: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	apply_q()
func unlock() -> void: # test period: everything is free, the former price stays visible
	for k in CARS.size(): var c: Dictionary = CARS[k]; if not s.own.has(c.id): s.own[c.id] = {"c":c.col,"w":int(c.get("w",k%4)),"s":0,"p":0}
	for k in s.own:
		if not s.own[k] is Dictionary: s.own[k] = {}
		for f in ["c","w","s","p"]: if not s.own[k].has(f): s.own[k][f] = 0
		if not s.own[k].has("t"): s.own[k].t = [0,0,0,0]
	for k in ["kit","paint"]: if not s.items.has(k): s.items[k] = 3
func day_check() -> void:
	var d := Time.get_date_string_from_system()
	if s.day != d: s.day = d; s.dk = 0.0; s.dm = 0; s.dc = []; s.dcl = []
func save() -> void:
	var f := FileAccess.open(SAVE,FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(s))
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST: save()
func t(k: String) -> String: return TX[k][int(s.lang)] if TX.has(k) else k
func tr3(a: Array) -> String: return a[int(s.lang)]
func rtl() -> bool: return int(s.lang) == 0
func vol() -> void: music.volume_db = linear_to_db(maxf(0.0001,s.music*0.55))
func snd(n: String, v := 1.0, pitch := 1.0) -> void:
	for p in pool:
		if not p.playing: p.stream = load("res://snd/%s.wav"%n); p.volume_db = linear_to_db(maxf(0.0001,s.sfx*v)); p.pitch_scale = pitch; p.play(); return
func apply_q() -> void:
	var vp := get_viewport(); vp.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][int(s.q)]; vp.mesh_lod_threshold = [7.0,4.0,1.5][int(s.q)]; vp.scaling_3d_scale = [0.7,0.9,1.0][int(s.q)]
func car(id: String) -> Dictionary:
	for c in CARS: if c.id == id: return c
	return CARS[0]
func level() -> int: return 1+int(sqrt(s.xp/120.0))
func earn(c: int, x: int) -> void: s.coins += c; s.xp += x; save()
func money(n: int) -> String:
	var a := str(n); var o := ""
	for k in a.length(): o += a[k]; if (a.length()-1-k)%3 == 0 and k < a.length()-1: o += ","
	return o
func look(l: Dictionary) -> Dictionary:
	var f: bool = int(l.f) == 1
	return {"f":f,"skin":SKIN[int(l.skin)],"hair":int(l.hair),"hc":HAIRC[int(l.hc)],"top":int(l.top),"tc":CLOTH[int(l.tc)],"pants":PANT[int(l.pants)],"shoe":Color(0.92,0.92,0.92),"glasses":int(l.glasses) == 1,"beard":int(l.beard) == 1 and not f}
func rand_look(r: RandomNumberGenerator) -> Dictionary:
	var f := r.randi()%2; return {"f":f,"skin":r.randi()%4,"hair":[2,3,3,4][r.randi()%4] if f else r.randi()%2,"hc":r.randi()%6 if f else r.randi()%3,"top":[1,3,3,0][r.randi()%4] if f else r.randi()%3,"tc":r.randi()%8,"pants":r.randi()%4,"glasses":int(r.randf()<0.2),"beard":r.randi()%2}
func achievements() -> Array:
	return [["a_first",s.mdone >= 1],["a_km",s.km >= 25],["a_win",s.wins >= 1],["a_all",s.cities.size() >= 7],["a_car",s.drv.size() >= 4],["a_200",s.vmax >= 200]]
