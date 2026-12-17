extends SceneTree
const Profiles=preload("res://Код/Профили.gd")
var failures:=0
func _initialize():run.call_deferred()
func check(value:bool,message:String)->void:
 print("STARTER ", "OK " if value else "FAIL ",message)
 if not value:failures+=1
func key(action:int)->void:
 var event:=InputEventKey.new()
 event.pressed=true
 event.keycode=action
 event.physical_keycode=action
 root.push_input(event,true)
 event=event.duplicate()
 event.pressed=false
 root.push_input(event,true)
func enter(as_new:bool,first:int=0,second:int=1):
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 if as_new:
  m.create()
  m.entry.text="Проверка умений"
  m.prepare_clothes()
  m.starter_page()
  if "--starter-menu-clicks" in OS.get_cmdline_user_args():
   m.card_buttons[first].mouse_entered.emit()
   var info:=Profiles.starter_info(first)
   check(m.starter_detail_title.text==info.name and m.starter_detail_text.text==info.description and m.starter_icon(first)!=null,"hover shows selected action name, effect, and actual icon")
   m.card_buttons[first].pressed.emit()
   m.card_buttons[second].pressed.emit()
   if first==20001:
    check(m.card_buttons.size()==8 and m.card_buttons[first].size==Vector2(48,48),"all eight use compact tiles")
    m.starter_filter("резерв")
    check(m.card_buttons.keys()==[20002] and m.starter_picks==[20001,20002],"search preserves both selected action IDs")
    m.starter_filter("")
    m.card_buttons[first].grab_focus()
    if DisplayServer.get_name()!="headless" and not OS.get_environment("STARTER_SHOTS").is_empty():
     for frame in 6:await process_frame
     await RenderingServer.frame_post_draw
     root.get_texture().get_image().save_png(OS.get_environment("STARTER_SHOTS").path_join("Восемь стартовых умений.png"))

  else:
   # Transitional overlay: native menu save/path and native world binding, without the separate UI patch.
   m.starter_picks=[first,second]
 m.enter(as_new)
 await scene_changed
 for i in 10:await physics_frame
 return current_scene
func seed_for_hits()->void:
 # Shared combat legitimately misses. Pick a deterministic seed for this geometry test.
 for sample in 128:
  seed(sample)
  var all_hit:=true
  for i in 3:
   var roll:=randf()
   randf() # critical roll on each hit
   if roll>=.95:all_hit=false
  if all_hit:
   seed(sample)
   return
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var ids:=Profiles.starter_ids()
 check(ids.size()==8 and Profiles.start_ids([0,5])==[0,5] and Profiles.start_ids([5,5]).is_empty() and Profiles.start_ids([2,4]).is_empty(),"exact and unique legacy plus extension; invalid and passive IDs rejected")
 for id:int in Profiles.Starter.DEFS:
  var records:=Profiles.starter_info(id)
  check(records.icon!=null and not records.description.is_empty(),"real shared icon/name for %d"%id)
 var w=await enter(true,20001,20002)
 check(w.panel.assign.slice(0,2)==[20001,20002] and w.panel.slot_icon(20001)==Profiles.starter_info(20001).icon,"native fresh save and HUD agree")
 var before:float=w.mp
 key(w.panel.keys[5])
 check(w.slotted_cooldown(20001)>0. and w.self_ward_hp==17. and w.mp==before-9.,"key casts ward and charges exactly once")
 key(w.panel.keys[5])
 check(w.mp==before-9.,"ward cooldown blocks repeat")
 seed(2823)
 var base_hp:float=w.hp
 w.take_hit({"true":6.})
 check(w.hp==base_hp and w.self_ward_hp==11.,"ward absorbs real damage")
 key(w.panel.keys[6])
 check(w.hp==base_hp-12. and w.mp==before and w.slotted_cooldown(20002)>0.,"key exchanges 12 HP for mana capped at max")
 check(w.save_session(),"native world writes save")
 w=await enter(false)
 check(w.panel.assign.slice(0,2)==[20001,20002] and w.learned_skill(20001),"Continue restores IDs and assignment")
 before=w.mp
 var recovered_hp:float=w.hp
 key(w.panel.keys[6])
 check(w.hp==recovered_hp and w.mp==before and w.slotted_cooldown(20002)==0.,"full mana is a no-op")
 w.mp=0.
 w.hp=12.
 key(w.panel.keys[6])
 check(w.hp==12. and w.mp==0.,"exchange may not kill caster")
 w=await enter(true,20003,3)
 before=w.mp
 key(w.panel.keys[5])
 check(w.mp==before and w.slotted_cooldown(20003)==0.,"empty sweep is a no-op")
 var practice_nodes:Array=[]
 for offset in [Vector3(-.2,0,1.3),Vector3(.4,0,1.5),Vector3(-.65,0,1.8),Vector3(.3,0,-1.3),Vector3(.9,0,2.)]:
  var mark:=Node3D.new()
  w.add_child(mark)
  mark.position=w.hero.position+offset
  mark.set_meta("hp",100.)
  mark.set_meta("max_hp",100.)
  mark.set_meta("timer",900.)
  w.enemies.append(mark)
  practice_nodes.append(mark)
 w.hero.rotation.y=0.
 seed_for_hits()
 key(w.panel.keys[5])
 var hurt:int=0
 for mark in practice_nodes:
  if mark.get_meta("hp")<100.:hurt+=1

 for mark in practice_nodes:
  w.enemies.erase(mark)
  mark.queue_free()
 check(hurt==3 and practice_nodes[3].get_meta("hp")==100. and w.mp==before-7.,"real key deals controlled 3-target frontal cleave once")
 # Real StaticBody3D layer 1 between the caster and an otherwise reachable enemy.
 var wall:=StaticBody3D.new()
 var wall_shape:=CollisionShape3D.new()
 var box_shape:=BoxShape3D.new()
 box_shape.size=Vector3(1.,2.,.25)
 wall_shape.shape=box_shape
 wall.add_child(wall_shape)
 w.add_child(wall)
 wall.position=w.hero.position+Vector3(0,1.0,1.)
 await physics_frame
 await physics_frame
 var hidden_mark:=Node3D.new()
 w.add_child(hidden_mark)
 hidden_mark.position=w.hero.position+Vector3(0,0,2.)
 hidden_mark.set_meta("hp",100.)
 w.enemies.append(hidden_mark)
 w.hero.rotation.y=0.
 w.starter_actions.timers.erase(20003)
 before=w.mp
 key(w.panel.keys[5])
 check(hidden_mark.get_meta("hp")==100. and w.mp==before and not w.sword_line_open(hidden_mark),"real physics wall blocks sweep without charging")
 w.enemies.erase(hidden_mark)
 hidden_mark.queue_free()
 wall.queue_free()
 check(w.save_session(),"native save of the second tested starter pair")
 w=await enter(false)
 check(w.panel.assign.slice(0,2)==[20003,3] and w.learned_skill(20003),"Continue restores sweep and an unchanged legacy starter")
 print("STARTER_CATALOG_FAIL ",failures)
 quit(failures)
