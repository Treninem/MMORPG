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
 if DisplayServer.get_name()=="headless" or OS.get_environment("M04_SCREEN").is_empty():return
 await process_frame
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 expect(image.get_size()==Vector2i(1280,720),"1280×720 "+name)
 image.save_png(OS.get_environment("M04_SCREEN").get_base_dir().path_join(name+".png"))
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

func fixture(name:String,after_barn:bool):
 var m=await main()
 m.create()
 m.entry.text=name
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 # M01/M02 are covered by smoke_act_one_opening. Seed exactly their persisted outcome here.
 set_meta("act_one_story",{"version":1,"prologue_done":true,"gate_seen":true,"intro_shadow_repulsed":true,"safe_rest_known":true})
 if after_barn:get_meta("act_one_story")["barn_threat_resolved"]=true
 await scene_changed
 await physics_frames(12)
 return current_scene
func choose_create(w):
 for button in w.panel.window.find_children("*","Button",true,false):
  if button.text=="Создать":return button
 return null
func click_mine(w):
 var m=w.mine.nearest()
 if m.is_empty():return false
 var point:Vector3=m.point
 var pos:Vector2=w.cam.unproject_position(point+Vector3.UP*1.25)
 for pressed in [true,false]:
  var mouse=InputEventMouseButton.new()
  mouse.position=pos
  mouse.global_position=pos
  mouse.button_index=MOUSE_BUTTON_LEFT
  mouse.pressed=pressed
  mouse.button_mask=1 if pressed else 0
  root.push_input(mouse,true)
 return true
func changed_from(previous):
 for i in 120:
  await process_frame
  if current_scene!=null and current_scene!=previous:
   await physics_frames(12)
   return current_scene
 return previous
func stage_check(w,c:bool,d:bool,e:bool,n:String):
 expect(w.story.has_fact(&"first_craft_done")==c and w.story.has_fact(&"crypt_seen")==d and w.story.has_fact(&"m05_entry_resolved")==e,n)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var w=await fixture("Ранний мастер",false)
 expect(w.story.stage()=="M03" and w.craft_cost("ranger_hood")=={"fiber":1},"M03 and unchanged 1-fiber recipe")
 w.bag["ranger_hood"]=1
 w.bag["fiber"]=0
 expect(not w.craft_item("ranger_hood") and w.bag["ranger_hood"]==1 and not w.story.has_fact(&"crafted_ranger_hood"),"inventory spoof and failed recipe do not record")
 await move_to(w,Vector3(43.55,0,-160.9))
 expect(w.story.at_craft_board() and w.conversation_target()!="N03","forging board in reach without Kest")
 interact()
 await physics_frames(3)
 expect(w.panel.mode=="I" and w.panel.craft_example and w.panel.craft_recipe_index==0,"actual E opens existing craft panel on sample")
 var create=choose_create(w)
 expect(is_instance_valid(create) and create.disabled,"unaffordable Create disabled")
 await snap("Ремесло — образец")
 w.panel.close()
 w.bag["fiber"]=2
 expect(w.craft_item("ranger_legs") and not w.story.has_fact(&"crafted_ranger_hood"),"wrong recipe cannot satisfy quest")
 w.bag["fiber"]=1
 w.panel.crafting()
 create=choose_create(w)
 if is_instance_valid(create):create.pressed.emit()
 await physics_frames(3)
 expect(w.bag.get("fiber") ==0 and w.bag.get("ranger_hood")==2 and w.story.has_fact(&"crafted_ranger_hood") and w.story.stage()=="M03","early actual Create spends 1 fiber and retains recipe ID only")
 w.panel.close()
 await move_to(w,Vector3(-145.,0,-235.8))
 expect(click_mine(w),"LMB targets the actual mine entrance")
 w=await changed_from(w)
 expect(w.mine.floor_id==1,"entered real Old Mine")
 if w.mine.floor_id!=1:quit(1);return
 stage_check(w,false,false,false,"mine entry cannot mark crypt")
 w=await return_and_continue(w)
 expect(w.mine.floor_id==1,"mine continue unaffected")
 stage_check(w,false,false,false,"mine Continue cannot mark crypt")
 await move_to(w,w.mine.LEVELS[1].up-Vector3(0,0,.7))
 expect(click_mine(w),"LMB targets exit of mine")
 w=await changed_from(w)
 expect(w.mine.floor_id==0,"actual exit returns to surface")
 if w.mine.floor_id!=0:quit(1);return
 await move_to(w,Vector3(-166.9,0,-242.3))
 stage_check(w,false,true,false,"early authentic crypt approach records only discovery")
 w=await return_and_continue(w)
 expect(w.story.has_fact(&"crafted_ranger_hood"),"early crafts persist without inventory inference")
 stage_check(w,false,true,false,"early crypt discovery persists")
 for key in ["MOB-01-A","MOB-01-B"]:
  await move_to(w,Vector3(-49,0,-176))
  var mob:Node3D=null
  for candidate in w.enemies:
   if candidate.get_meta("encounter_id","")==key:mob=candidate
  if not is_instance_valid(mob):expect(false,"existing wolf "+key);break
  await move_to(w,mob.position+Vector3(.1,0,1.3))
  right_click(w,mob.position)
  await physics_frames(360)
 stage_check(w,true,true,true,"real M03 victory credits existing proof and known crypt without return")
 expect(w.story.stage()=="M05","M05 recorded; does not launch M06")
 w=await fixture("Поздний мастер",true)
 expect(w.story.stage()=="M04","fresh hero starts at M04 fixture")
 w.bag["fiber"]=1
 await move_to(w,Vector3(43.55,0,-160.9))
 interact()
 await physics_frames(3)
 create=choose_create(w)
 if is_instance_valid(create):create.pressed.emit()
 await physics_frames(3)
 w.panel.close()
 stage_check(w,true,false,false,"craft-first progression, no fabricated crypt discovery")
 await move_to(w,Vector3(-166.9,0,-242.3))
 stage_check(w,true,true,true,"craft-first authentic discovery resolves M05")
 w=await return_and_continue(w)
 stage_check(w,true,true,true,"Continue retains all three facts")
 expect(w.bag.get("ranger_hood")==1 and w.xp==0,"clue/quest add no fictitious item or XP")
 w.bag["wood"]=3
 w.bag["ore"]=1
 w.bag["fiber"]=1
 expect(w.craft_item("bow") and w.bag.get("bow")==1 and w.bag.get("fiber")==0,"bow supply unchanged")
 expect(w.craft_item("spear") and w.bag.get("spear")==1 and w.bag.get("ore")==0 and w.bag.get("wood")==0,"spear supply unchanged")
 w=await return_and_continue(w)
 expect(w.bag.get("bow")==1 and w.bag.get("spear")==1 and w.story.stage()=="M05","weapon recipes and story persisted together")
 print("CRAFT_STORY_FAIL ",failures)
 quit(failures)
