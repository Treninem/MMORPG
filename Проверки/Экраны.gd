extends SceneTree
var w
func _initialize():run.call_deferred()
func shot(s):
 for i in 6:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Документы/"+s+".png"))
 print(s," ",root.size," FPS ",Engine.get_frames_per_second())
func walk(x,z):
 w.route(Vector3(x,0,z))
 for i in 650:
  if not w.path:break
  await physics_frame
 print("GO ",w.hero.position," ",w.terrain.last)
func run():
 change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
 await scene_changed
 var m=current_scene
 root.size=Vector2i(1366,768)
 await shot("Меню1366")
 m.options()
 await shot("Настройки")
 m.cancel()
 m.create()
 m.entry.text="Проверка"
 m.entry.text_changed.emit(m.entry.text)
 await shot("Создание")
 m.enter(true)
 await scene_changed
 w=current_scene
 for i in 40:await physics_frame
 await shot("Мир1366")
 Engine.time_scale=4
 for pt in [[-5,-4]]:
  await walk(pt[0],pt[1])
  w.action(3)
 print("ITEMS ",w.bag)
 for k in [KEY_I,KEY_TAB,KEY_K,KEY_M]:
  w.panel.command(k)
  await shot("Окно"+OS.get_keycode_string(k))
 w.panel.close()
 w.panel.use("sword")
 w.panel.choose_skill(1)
 w.panel.bind_slot(3)
 w.hp=80
 w.panel.use("health")
 print("RESULT ",w.hp," ",w.bottles," ",w.panel.assign," ",w.weapon.visible)
 root.size=Vector2i(1920,1080)
 w.panel.inventory()
 await shot("Сумка1920")
 w.panel.close()
 for pt in [[-10,-40],[-10,-52],[-8,-82],[5,-112],[16,-131],[24,-149],[40,-166],[41,-171]]:
  await walk(pt[0],pt[1])
 await shot("Дубки1920")
 w.panel.big_map()
 await shot("Атлас")
 w.panel.close()
 w.hud.hide()
 w.panel.hide()
 await shot("Фон1920")
 root.size=Vector2i(1280,720)
 w.hud.show()
 w.panel.show()
 await shot("Дубки1280")
 w.panel.inventory()
 await shot("Сумка1280")
 w.panel.close()
 w.save_session()
 w.action(4)
 await scene_changed
 current_scene.enter(false)
 await scene_changed
 print("RESUME ",current_scene.hero.position,current_scene.bag)
 for i in 12:await process_frame
 quit()

