extends RefCounted

const IDS=["knight","mage","swordsman"]
const NAMES=["Рыцарь","Маг","Мечник"]
const BLURBS=["Выносливость и сила. Рекомендуются «Удар» и «Защитная стойка».","Усиленное пламя и запас маны. Рекомендуются «Пламя» и «Восстановление».","Сила и ловкость. Рекомендуются «Удар» и «Рывок»."]
const START_STATS=[[1,0,0,2,0,0],[0,0,3,0,0,0],[2,1,0,0,0,0]]
const RECOMMENDED=[[0,3],[1,5],[0,4]]
const START_KNOWN=[[0,3],[1],[0,2]]
const START_SLOTS=[[0,3,-1,-1,-1,-1],[1,-1,-1,-1,-1,-1],[0,-1,-1,-1,-1,-1]]
const Starter=preload("res://Код/СтартовыеПриёмы.gd")
const ACTIVE=[0,1,3,4,5]
const SKILL=["Удар","Пламя","Владение мечом","Защитная стойка","Рывок","Восстановление"]
const ICON=["╱","♨","◆","⬟","➤","+"]
const DESCRIPTION=["Удар мечом по цели на малой дистанции.","Огненная атака по выбранной цели.","Пассивно: +10% к урону обычного удара.","Снижает физический урон на 45% на 3 секунды.","Быстро сокращает расстояние до выбранной точки; не проходит сквозь препятствия.","Восстанавливает до 24 здоровья. Не расходует ману при полном здоровье."]
const MANA=[0,10,0,0,5,12]
const COOLDOWN=[.65,.85,0.,10.,6.,12.]
const RANGE=[2.3,10.,0.,0.,5.,0.]
const COST=[1,1,1,1,1,1]
const START_WEAPONS=["sword","staff","blade"]
const WEAPON_RECIPES={
 "bow":{"wood":2,"fiber":1},
 "spear":{"wood":1,"ore":1}
}
const WEAPONS={
 "bow":{"name":"Охотничий лук","path":"Дальнее оружие/Bow_Wooden.glb","physical":5.,"fire":0.,"crit":.025,"scale":.25,"hand":"hand_l","angles":Vector3(0,0,0)},
 "spear":{"name":"Дорожное копьё","path":"Дальнее оружие/Spear.glb","physical":7.,"fire":0.,"crit":0.,"scale":.205,"hand":"hand_r","angles":Vector3(-PI/2,0,0)},
 "sword":{"name":"Бронзовый меч","path":"Долина/Sword_Bronze.gltf","physical":6.,"fire":0.,"crit":0.,"scale":1.},
 "staff":{"name":"Дорожный посох","path":"KayKit Оружие/staff.gltf","physical":3.,"fire":4.,"crit":0.,"scale":.58},
 "blade":{"name":"Лёгкий клинок","path":"KayKit Оружие/sword_1handed.gltf","physical":5.,"fire":0.,"crit":.015,"scale":.56},
}
const HAIR_NAMES=["По умолчанию","Пробор","Пучок","Без волос"]
const HAIR_COLORS=[Color.WHITE,Color("3c3030"),Color("82533d"),Color("e1b273"),Color("9d4739")]
const EYE_COLORS=[Color.WHITE,Color("a08462"),Color("85baf0"),Color("8dc985")]
const SKIN_COLORS=[Color.WHITE,Color("f1d7bc"),Color("bd9477"),Color("98684e")]

static func mount_weapon(model:Node3D,id:String,female:bool)->void:
 var data:Dictionary=WEAPONS[id]
 model.rotation=data.get("angles",Vector3(-PI/2,0,0))
 model.scale=Vector3.ONE*data.scale
 if id!="sword":return
 # Bronze mesh pivot is near the guard; its grip spans local Y≈−0.16…+0.06.
 # hand_r is the wrist, below the curled fingers. Place the handle in the palm
 # window and point the blade past the index/thumb rather than the little finger.
 model.rotation.x=deg_to_rad(75.)
 model.position=Vector3(-.025,.072,.002) if female else Vector3(-.028,.101,.005)

static func index(id:String)->int:
 return maxi(0,IDS.find(id))

static func slots(id:String)->Array:
 return START_SLOTS[index(id)].duplicate()

static func known(id:String)->Array:
 return START_KNOWN[index(id)].duplicate()

static func stats(id:String)->Array:
 return START_STATS[index(id)].duplicate()


static func start_ids(value) -> Array:
 var result=[]
 if not value is Array:return result
 for id in value:
  if id is int and id in starter_ids() and id not in result:result.append(id)
 return result if result.size()==2 else []

static func first_slots(id:String,picks:Array)->Array:
 return slots(id) if picks.is_empty() else [picks[0],picks[1],-1,-1,-1,-1]

# Starter catalogue is independent of the passive/tree node IDs.
static func starter_ids()->Array:
 return ACTIVE+Starter.DEFS.keys()

static func starter_info(id:int)->Dictionary:
 if id not in ACTIVE:return Starter.info(id)
 return {"name":SKILL[id],"description":DESCRIPTION[id],"icon":null,"mana":MANA[id],"cooldown":COOLDOWN[id],"range":RANGE[id],"category":{0:"Оружие",1:"Магия",3:"Защита",4:"Движение",5:"Восстановление"}[id]}
