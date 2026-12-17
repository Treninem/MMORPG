extends RefCounted

# Stable range reserved for initial actions; independent of tree, legacy and elemental IDs.
const DEFS={
 20001:{"name":"Рунный заслон","description":"На 4 секунды поглощает до 17 входящего урона. Не обновляет уже действующий заслон.","mana":9.,"cooldown":16.,"range":0.,"category":"Защита","operation":"ward","amount":17.,"duration":4.},
 20002:{"name":"Последний резерв","description":"Жертвует 12 здоровья и возвращает до 15 маны. Не сработает при полном запасе маны или если у тебя 12 здоровья и меньше.","mana":0.,"cooldown":20.,"range":0.,"category":"Восстановление","operation":"exchange","amount":15.,"health":12.},
 20003:{"name":"Рассекающий удар","description":"Оружием ближнего боя поражает до трёх видимых врагов рядом перед собой. Не задевает цели за стенами.","mana":7.,"cooldown":8.,"range":2.5,"category":"Оружие","operation":"cleave","amount":9.,"limit":3},
}
const ART_PATH="res://Ресурсы игры/Интерфейс/Стартовые умения/"
static var icons:Dictionary={}
var timers:Dictionary={}

static func info(id:int)->Dictionary:
 if not DEFS.has(id):return {}
 var value:Dictionary=DEFS[id].duplicate()
 if not icons.has(id):icons[id]=load(ART_PATH+str(id)+".webp")
 value.icon=icons[id]
 return value

func tick(dt:float)->void:
 for id in timers.keys():
  timers[id]-=dt
  if timers[id]<=0.:timers.erase(id)

func ready(w,id:int)->bool:
 return DEFS.has(id) and w.learned_skill(id) and id in w.panel.assign and timers.get(id,0.)<=0. and w.mp>=DEFS[id].mana

func cast(w,id:int)->bool:
 if not ready(w,id):return false
 var def:Dictionary=DEFS[id]
 match def.operation:
  "ward":
   if w.self_ward_hp>0. and w.self_ward_time>0.:return false
   w.self_ward_hp=def.amount
   w.self_ward_time=def.duration
  "exchange":
   if w.hp<=def.health or w.mp>=w.max_mp():return false
   w.hp-=def.health
   w.mp=minf(w.max_mp(),w.mp+def.amount)
  "cleave":
   if w.weapon_id not in ["sword","blade","staff","spear"]:return false
   var candidates:Array=[]
   var forward:Vector3=w.hero.global_transform.basis.z
   for mark in w.enemies:
    if not is_instance_valid(mark) or mark.is_queued_for_deletion():continue
    var offset:Vector3=mark.global_position-w.hero.global_position
    if offset.length()>def.range or forward.dot(Vector3(offset.x,0.,offset.z).normalized())<.38:continue
    if w.sword_line_open(mark):candidates.append(mark)
   if candidates.is_empty():return false
   candidates.sort_custom(func(a,b):return w.hero.position.distance_squared_to(a.position)<w.hero.position.distance_squared_to(b.position))
   _spend(w,id,def) # Damage may close an encounter and save; commit the cost first.
   w.attack_time=.52
   w.anim.play("Sword_Attack",.1)
   for i in mini(def.limit,candidates.size()):
    var mark:Node3D=candidates[i]
    if is_instance_valid(mark) and not mark.is_queued_for_deletion() and mark in w.enemies:
     w.weapon_contact(mark,w.attack_stats(0),{"physical":def.amount})
   return true
  _:
   return false
 _spend(w,id,def)
 return true

func _spend(w,id:int,def:Dictionary)->void:
 w.mp-=def.mana
 timers[id]=def.cooldown
