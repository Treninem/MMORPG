extends RefCounted

const APPEARANCE=preload("res://Код/Оформление.gd")
const THEME=preload("res://Код/СумкаТема.gd")
const PERSON=preload("res://Ресурсы игры/Долина/Male.gltf")
const POINT=Vector2(169.15,-132.3)
const GREETING="Постой. Дай передохнуть. Сапог не берись снимать, я уже пробовал."
const EXPLANATION="Дорогу размыло. Телегу повело. Кто-то подхватил сзади, подставил клин и велел не дёргаться. Я лица не видел."
var world
var actor:Node3D
var actor_anim:AnimationPlayer
var dialogue_weapons:Array[Node3D]=[]

func setup(context)->void:
 world=context
 actor=PERSON.instantiate()
 actor.name="ВозчикУБереговыхКамней"
 world.add_child(actor)
 actor.position=Vector3(POINT.x,world.terrain.ground_y(POINT.x,POINT.y),POINT.y)
 actor.rotation.y=.64
 # A salt-and-clay peasant palette, shaved head and no weapon distinguish him from the village group.
 APPEARANCE.style_hero(actor,false,{"face":2,"hair":3,"skin":3,"eyes":2,"clothes":{"torso":2,"legs":4,"hands":3,"feet":7},"equipped":{}})
 var animations=actor.find_children("*","AnimationPlayer",true,false)
 if not animations.is_empty():
  actor_anim=animations[0] as AnimationPlayer
  world.play(actor_anim,"idle")
 # Keep the actual figure a stopping point, not an interact-through actor.
 var body=StaticBody3D.new()
 var collider=CollisionShape3D.new()
 var capsule=CapsuleShape3D.new()
 capsule.radius=.35
 capsule.height=1.65
 collider.shape=capsule
 actor.add_child(body)
 body.add_child(collider)
 body.position.y=.835
 world.obstacles.append(Rect2(POINT-Vector2(.56,.56),Vector2(1.12,1.12)))

func near()->bool:
 if not is_instance_valid(actor) or world.crypt or not world.hero.is_on_floor():return false
 var here=Vector2(world.hero.global_position.x,world.hero.global_position.z)
 var distance=here.distance_to(POINT)
 if distance>2.66 or distance<.77:return false
 # Line ends in front of the cap and avoids testing through the actor's collider.
 var approach=POINT+(here-POINT).normalized()*.84
 return world.clear_segment(here,approach)

func prompt(key:String)->String:
 return "%s · Поговорить с возчиком"%key if near() else ""

func restore_weapons()->void:
 for item in dialogue_weapons:
  if is_instance_valid(item):item.show()
 dialogue_weapons.clear()

func interact()->bool:
 if not near() or not world.panel.mode.is_empty():return false
 var ui=world.panel
 ui.aim=false
 world.path.clear()
 world.command_goal=Vector3.INF
 world.stop_timer=0.
 world.chase=false
 world.target=null
 world.dash_time=0.
 world.hero.velocity=Vector3.ZERO
 world.play(world.anim,"idle")
 if is_instance_valid(actor_anim):world.play(actor_anim,"idle")
 world.villagers.face_partner(world.hero,actor)
 world.villagers.face_partner(actor,world.hero)
 if is_instance_valid(world.weapon):
  for item in world.weapon.get_children():
   if item is Node3D and item.visible:
    dialogue_weapons.append(item)
    item.hide()
 const W=792
 const H=255
 var cross:Button=ui.open_page("wagoner","",564,646,W,H)
 var sheet:Panel=ui.window
 sheet.add_theme_stylebox_override("panel",THEME.slot(W,H,Color("8582a5"),0))
 if cross:cross.tooltip_text="Закрыть разговор"
 var title:Label=ui.bag_label(sheet,"Возчик",36,16,650,48,37)
 ui.bag_head(title)
 var line:Label=ui.bag_label(sheet,GREETING,36,73,715,98,25)
 line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var answer="Что случилось с телегой?" if bool(world.east_cart.state.get("bridge_cargo_inspected",false)) else "Что случилось?"
 var ask:Button=ui.bag_btn(sheet,answer,36,182,373,49,func():pass,22)
 ask.pressed.connect(speak.bind(line,ask))
 ui.bag_btn(sheet,"До встречи",532,182,222,49,ui.close,22)
 if bool(world.east_cart.state.get("river_wagoner_heard",false)):
  line.text=EXPLANATION
  ask.hide()
 sheet.tree_exiting.connect(restore_weapons,CONNECT_ONE_SHOT)
 return true

func speak(line:Label,ask:Button)->void:
 if not world.east_cart.record_fact(&"river_wagoner_heard"):
  line.text="Не удалось сохранить разговор. Попробуй ещё раз."
  return
 line.text=EXPLANATION
 ask.hide()
