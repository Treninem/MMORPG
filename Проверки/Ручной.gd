extends SceneTree
var w
var number=0
var moving=false
var last
func _initialize():run.call_deferred()
func run():
 if not "--test-ui" in OS.get_cmdline_user_args():quit(2);return
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 current_scene.create()
 current_scene.entry.text="Следопыт"
 current_scene.enter(true)
 await scene_changed
 root.size=Vector2i(960,540)
 while true:
  await process_frame
  if not is_instance_valid(current_scene) or not current_scene.has_method("follow"):continue
  w=current_scene
  if not w.hero or not w.hero.is_inside_tree():continue
  if w.path.size():moving=true
  if moving and w.path.is_empty() or last!=w:
   last=w
   moving=false
   w.follow()
   await RenderingServer.frame_post_draw
   number+=1
   print("STOP ",number," ",w.hero.position," ",w.terrain.last," ",Engine.get_frames_per_second())
   root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://../Документы/Шаг%d.jpg"%number),.96)
   continue
  if not w.crypt:
   w.cam.far=85
   w.cam.position=w.hero.position+Vector3(0,49,6)
   w.cam.look_at(w.hero.position)

