extends SceneTree
const Story=preload("res://Код/НачалоПервогоАкта.gd")
var failures:=0
func _initialize():run.call_deferred()
func expect(found:bool,n:String):
 print("ACT_CHECK ", "OK " if found else "FAIL ",n)
 if not found:failures+=1
func physics_frames(n:int):
 for i in n:await physics_frame
func snap(name:String):
 if DisplayServer.get_name()=="headless" or OS.get_environment("M03_SCREEN").is_empty():return
 await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 expect(image.get_size()==Vector2i(1280,720),"1280×720 "+name)
 image.save_png(OS.get_environment("M03_SCREEN").get_base_dir().path_join(name+".png"))
func move_to(w,where:Vector3):
 w.hero.position=w.story.ground(where)+Vector3.UP*.04
 w.hero.velocity=Vector3.ZERO
 w.path.clear()
 w.chase=false
 w.target=null
 await physics_frames(6)
func main():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 return current_scene
func new_hero(menu,name:String):
 menu.create()
 menu.entry.text=name
 menu.prepare_clothes()
 menu.starter_page()
 menu.apply_recommendations()
 menu.enter(true)
 await scene_changed
 for i in 12:await physics_frame
 return current_scene
func right_click(w,game_pos:Vector3):
 var pos:Vector2=w.cam.unproject_position(game_pos)
 var scale=Vector2(root.size)/Vector2(1920.,1080.)
 var mouse=InputEventMouseButton.new()
 mouse.position=pos*scale
 mouse.global_position=pos*scale
 mouse.button_index=MOUSE_BUTTON_RIGHT
 mouse.pressed=true
 root.push_input(mouse)
func interact():
 var event:=InputEventKey.new()
 event.physical_keycode=KEY_E
 event.keycode=KEY_E
 event.pressed=true
 root.push_input(event,true)
func return_and_continue(w):
 w.action(4)
 await scene_changed
 var m=current_scene
 m.start()
 expect(m.screen=="continue","actual Continue page")
 m.enter(false)
 await scene_changed
 await physics_frames(12)
 return current_scene

func wolf(world,id:StringName)->Node3D:
 for mob in world.enemies:
  if is_instance_valid(mob) and mob.get_meta("encounter_id",&"")==id:return mob
 return null
func wait_for_kill(w,mob:Node3D,id:StringName):
 seed(2823)
 for tick in 600:
  if w.story.has_fact(id):
   print("BOW_BARN_HIT time=",tick/60.," after click; hero HP=",w.hp)
   return
  if w.hp<35. and w.bottles>0:w.action(2)
  await physics_frame
 print("BOW_BARN_TIMEOUT target remaining=",mob.get_meta("hp") if is_instance_valid(mob) else -1)
func key(value:int):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=value
 e.physical_keycode=value
 root.push_input(e,true)
func learn_old(w,target:int)->bool:
 for round in 12:
  if w.learned_skill(target):return true
  if w.can_learn(target):return w.learn_skill(target)
  for id:int in w.Branches.NODE:
   if w.Branches.NODE[id][5]==3 and w.Branches.NODE[id][4]<=2 and w.can_learn(id):w.learn_skill(id)
 return false
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var w=await new_hero(await main(),"Проверка кромки")
 w.award_book(w.PATH_BOOK,"qa_support")
 expect(w.unlock_sector(3),"support sector through normal book method")
 for i in 15:w.earn(w.next_xp())
 expect(learn_old(w,49) and learn_old(w,5) and w.learn_skill(72) and w.learn_skill(104),"legally learn both support nodes")
 if DisplayServer.get_name()!="headless":
  key(KEY_TAB)
  await process_frame
  var board=w.panel.skill_board
  board.focus_node(72,false)
  await process_frame
  var pos:Vector2=board.pos(72)*Vector2(root.size)/Vector2(1920.,1080.)
  for active in [true,false]:
   var mouse=InputEventMouseButton.new()
   mouse.position=pos
   mouse.global_position=pos
   mouse.button_index=MOUSE_BUTTON_LEFT
   mouse.pressed=active
   root.push_input(mouse)
  await process_frame
  expect(w.panel.selected==72 and is_instance_valid(w.panel.skill_card),"real click selects ward card")
  if w.panel.selected==72:await snap("Личный заслон")
  key(KEY_TAB)
 await move_to(w,Vector3(0,0,-18))
 await physics_frames(15)
 var shadow=w.story.shadow
 if not is_instance_valid(shadow):quit(3);return
 await move_to(w,shadow.position+Vector3(0,0,1.3))
 right_click(w,shadow.position)
 await physics_frames(90)
 await move_to(w,Story.GATE_POINT+Vector3(0,0,2.))
 await move_to(w,Story.ALTAR_POINT+Vector3(0,0,1.45))
 interact()
 await physics_frames(3)
 expect(w.story.stage()=="M03","M03 starts via actual E after M01")
 await move_to(w,Vector3(-46,0,-175))
 await snap("M03 — Волчья кромка")
 if "--before" in OS.get_cmdline_user_args():quit();return
 var a:=wolf(w,&"MOB-01-A")
 var b:=wolf(w,&"MOB-01-B")
 expect(is_instance_valid(a) and is_instance_valid(b),"named scene has two distinct wolves")
 expect(a.visible and b.visible,"pack visible before attack")
 if not is_instance_valid(a) or not is_instance_valid(b):quit(1);return
 expect(not w.story.barn_member(w.hero) and not w.story.has_fact(&"barn_threat_resolved"),"non-member isn't evidence")
 await move_to(w,a.position+Vector3(.1,0,1.3))
 w.hp=w.max_hp()-50.
 w.mp=w.max_mp()
 var before:float=w.hp
 w.panel.assign[0]=5
 key(w.panel.keys[5])
 var healed:float=w.hp
 expect(is_equal_approx(healed-before,25.) and w.self_ward_hp==4.,"hotbar brings up barrier next to an actual wolf")
 seed(2823)
 for i in 150:
  if w.self_ward_hp==0.:break
  await physics_frame
 print("WOLF absorbed=",4.-w.self_ward_hp," hpDamage=",healed-w.hp," distance=",w.hero.position.distance_to(a.position))
 expect(w.self_ward_hp==0. and is_equal_approx(healed-w.hp,7.*50./(50.+w.armor_value())-4.) and a.position.distance_to(w.hero.position)<2.1,"actual M03 wolf damage is reduced by existing armor, then 4 ward HP")
 print("SUPPORT_WOLF_FAIL ",failures)
 quit(failures)
