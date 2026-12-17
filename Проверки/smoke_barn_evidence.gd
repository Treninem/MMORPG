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
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 var w=await new_hero(await main(),"Проверка кромки")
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
 await move_to(w,Vector3(-52.75,0,-160.05))
 expect(w.story.at_barn_board(),"board can be reached from the existing west path")
 expect(w.hud.text.contains("Осмотреть"),"interaction discoverable from the trail")
 expect(not w.story.has_fact(&"barn_clue_seen"),"mere proximity is not inspection")
 interact()
 await physics_frames(3)
 expect(w.panel.mode=="barn_evidence","real E opens the clue")
 expect(w.story.has_fact(&"barn_clue_seen") and w.story.stage()=="M03","clue saved; does not defeat wolves")
 await snap("Осмотр доски")
 w.panel.close()
 w=await return_and_continue(w)
 expect(w.story.has_fact(&"barn_clue_seen"),"clue survives Continue")
 await move_to(w,Vector3(51.5,0,-191))
 expect(w.conversation_target()=="N02","Torven is at the plaza")
 interact()
 await physics_frames(3)
 expect(w.panel.mode=="npc" and find_button(w.panel.window,"Доложить о волках")==null,"early visit offers a hint, not a report")
 w.panel.close()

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
 right_click(w,a.position)
 await physics_frames(300)
 expect(w.story.has_fact(&"barn_wolf_a_defeated") and not w.story.has_fact(&"barn_threat_resolved"),"RMB win vs first member only does not complete")
 expect(w.xp==24,"first member grants existing 24 XP only")
 w=await return_and_continue(w)
 await move_to(w,Vector3(-49,0,-176))
 expect(w.story.stage()=="M03" and wolf(w,&"MOB-01-A")==null,"continued partial win doesn't respawn defeated member")
 b=wolf(w,&"MOB-01-B")
 if not is_instance_valid(b):quit(1);return
 await move_to(w,b.position+Vector3(.1,0,1.3))
 right_click(w,b.position)
 await physics_frames(300)
 expect(w.story.has_fact(&"barn_threat_resolved") and w.story.stage()=="M04","second real victory advances the main stage without report")
 expect(w.xp==48 and not w.story.has_fact(&"barn_help_credited"),"two combat rewards only, no report credited")
 await snap("M03 — Угроза устранена")
 w=await return_and_continue(w)
 await move_to(w,Vector3(-48,0,-176))
 expect(w.story.stage()=="M04" and w.xp==48 and wolf(w,&"MOB-01-A")==null and wolf(w,&"MOB-01-B")==null,"re-enter and continue keep stage and both wolves removed")

 await move_to(w,Vector3(51.5,0,-191))
 interact()
 await physics_frames(3)
 var report=find_button(w.panel.window,"Доложить о волках")
 expect(w.villagers.speaking=="N02" and is_instance_valid(report),"actual Torven offers optional report")
 expect(not w.story.has_fact(&"barn_help_credited"),"opening conversation alone does not credit report")
 w.panel.close()
 await move_to(w,Vector3(38,0,-182))
 await move_to(w,Vector3(51.5,0,-191))
 interact()
 await physics_frames(3)
 report=find_button(w.panel.window,"Доложить о волках")
 expect(is_instance_valid(report) and not w.story.has_fact(&"barn_help_credited"),"leave and return preserve the option")
 await snap("Торвен — перед докладом")
 if is_instance_valid(report):
  report.pressed.emit()
  await physics_frames(3)
  expect(w.story.has_fact(&"barn_help_credited") and not report.visible and w.xp==48,"button records neutral report once without reward")
  await snap("Торвен — ответ на доклад")
 w.panel.close()
 w=await return_and_continue(w)
 expect(w.story.stage()=="M04" and w.story.has_fact(&"barn_help_credited") and w.story.has_fact(&"barn_clue_seen"),"Continue preserves both independent facts")
 await move_to(w,Vector3(51.5,0,-191))
 interact()
 await physics_frames(3)
 expect(find_button(w.panel.window,"Доложить о волках")==null and w.xp==48,"no repeat credit or XP")
 print("BARN_CLUE_FAIL ",failures)
 quit(failures)

func find_button(node:Node,title:String)->Button:
 if not is_instance_valid(node):return null
 for child in node.find_children("*","Button",true,false):
  if child.text==title:return child
 return null
