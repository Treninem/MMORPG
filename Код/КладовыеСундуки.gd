extends Node3D
## Optional world loot. The story crypt chest follows its original separate flow.
const MODEL=preload("res://Ресурсы игры/Долина/Chest_Wood.gltf")
const ROWS={
 "weathered":["Ветхий сундук","Обычный","70594a","837969",.84,{"bread":1,"herb":1}],
 "wood":["Деревянный сундук","Обычный","ad805b","958675",1.0,{"wood":2,"fiber":1}],
 "iron":["Окованный сундук","Необычный","7b604f","69717a",1.06,{"ore":2,"wood":1}],
 "silver":["Серебряный сундук","Редкий","736a60","c1c6cb",1.03,{"ore":3,"fiber":2}],
 "gold":["Золотой сундук","Очень редкий","855e46","d9a453",1.10,{"ore":4,"mana":1}],
 "mithril":["Мифриловый сундук","Эпический","566761","91becc",1.12,{"ore":5,"mana":2}],
 "runic":["Рунный сундук","Реликтовый","656178","8f7aac",1.16,{"ore":5,"mana":3,"fiber":2}],
 "ancient":["Древний сундук","Легендарный","5b5248","c3a97b",1.22,{"ore":6,"mana":4,"wood":2}],
}
const LABELS={"bread":"хлеб","herb":"травы","wood":"дерево","fiber":"волокно","ore":"руда","mana":"осколки маны"}
@export var treasure_id:String
@export_enum("weathered","wood","iron","silver","gold","mithril","runic","ancient") var kind:String="weathered"
var lid:AnimationPlayer
var body:StaticBody3D

func _ready():
 if not valid_profile():return
 var row:Array=ROWS[kind]
 var model:=MODEL.instantiate() as Node3D
 model.scale=Vector3.ONE*float(row[4])
 add_child(model)
 for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  for i in m.mesh.get_surface_count():
   var source:=m.mesh.surface_get_material(i) as StandardMaterial3D
   if source==null:continue
   var variant:=source.duplicate() as StandardMaterial3D
   var metal:=i==1
   variant.albedo_color=Color(row[3] if metal else row[2])
   variant.roughness=.69 if metal else .91
   if metal:variant.metallic=.24
   m.set_surface_override_material(i,variant)
 var animators:=model.find_children("*","AnimationPlayer",true,false)
 if not animators.is_empty():lid=animators[0] as AnimationPlayer
 show_open(opened(),false)

func valid_profile()->bool:
 return not treasure_id.is_empty() and ROWS.has(kind)

func opened()->bool:
 return save_key() in get_tree().get_meta("harvest",[])

func save_key()->String:
 return "treasure:"+treasure_id

func reachable(world)->bool:
 if not is_visible_in_tree() or world.hero.position.distance_to(position)>=2.25 or (world.crypt and not world.terrain.sight(position)):return false
 var exclude:Array[RID]=[world.hero.get_rid()]
 if is_instance_valid(body):exclude.append(body.get_rid())
 var ray:=PhysicsRayQueryParameters3D.create(world.hero.position+Vector3.UP*.62,position+Vector3.UP*.48,1,exclude)
 return world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func show_open(is_open:bool,animate:bool)->void:
 if not is_instance_valid(lid):return
 var clip:=("Chest_Open" if animate else "Chest_Opened") if is_open else "Chest_Closed"
 if lid.has_animation(clip):lid.play(clip,0.)

func prompt(key:String)->String:
 var row:Array=ROWS[kind]
 return "%s · Открыть: %s (%s)"%[key,row[0],row[1]]

func try_open(world)->bool:
 if not valid_profile() or opened() or not reachable(world):return false
 var row:Array=ROWS[kind]
 if not world.can_receive_items(row[5]):
  world.report_full_bag()
  return true
 var ha:Array=get_tree().get_meta("harvest",[])
 var updated:=ha.duplicate()
 updated.append(save_key())
 var prior:Dictionary={}
 var entries:=PackedStringArray()
 for item in row[5]:
  prior[item]=world.bag.get(item)
  world.bag[item]=world.bag.get(item,0)+row[5][item]
  entries.append("%s × %d"%[LABELS[item],row[5][item]])
 get_tree().set_meta("harvest",updated)
 if not world.save_session():
  for item in prior:
   if prior[item]==null:world.bag.erase(item)
   else:world.bag[item]=prior[item]
  get_tree().set_meta("harvest",ha)
  world.book_notice="Сундук не открыт: не удалось сохранить"
 else:
  show_open(true,true)
  world.book_notice="Получено: "+" · ".join(entries)
 world.book_until=Time.get_ticks_msec()+3000
 return true
