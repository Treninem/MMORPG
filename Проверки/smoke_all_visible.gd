extends SceneTree
var failures:=0
var graphical:=false
func _initialize():run.call_deferred()
func expect(found:bool,label:String):
 print("UI_ALL ","OK " if found else "FAIL ",label)
 if not found:failures+=1
func press(where:Node,title:String)->bool:
 for node in where.find_children("*","Button",true,false):
  if node.text==title and not node.disabled and node.visible:
   node.pressed.emit()
   return true
 return false
func text_found(where:Node,needle:String)->bool:
 if not is_instance_valid(where):return false
 for node in where.find_children("*","Label",true,false):
  if node.visible and needle in node.text:return true
 return false
func shot(id:String):
 if not graphical:return
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img:img.save_png(OS.get_environment("UI_ALL_SHOTS").path_join(id+".png"))
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 graphical=not OS.get_environment("UI_ALL_SHOTS").is_empty() and DisplayServer.get_name()!="headless"
 DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test-ui.cfg"))
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 expect(text_found(m,"За тихой межой"),"титул")
 await shot("01-main")
 expect(press(m,"Настройки"),"кнопка настроек")
 expect(text_found(m,"Разрешение"),"графические настройки")
 await shot("02-video")
 expect(press(m,"Звук") and text_found(m,"громкост"),"настройка звука")
 expect(press(m,"Управление"),"настройки управления")
 await shot("03-controls")
 expect(press(m,"Назад"),"возврат в меню")
 expect(press(m,"Выход"),"подтверждение выхода")
 await shot("04-exit")
 expect(press(m,"Отмена"),"отменить выход")
 expect(press(m,"Новая игра"),"мастер создания")
 m.entry.text="Следопыт"
 m.entry.text_changed.emit("Следопыт")
 await shot("05-create")
 expect(press(m,"К одежде →"),"настройка одежды")
 await shot("06-clothes")
 expect(press(m,"К умениям →"),"стартовые умения")
 m.apply_recommendations()
 await shot("07-skills")
 expect(press(m,"Войти в мир"),"вход настоящей кнопкой")
 await scene_changed
 var w=current_scene
 var p=w.panel
 for i in 20:await physics_frame
 await shot("08-hud")
 p.command(KEY_I)
 expect(p.mode=="I" and text_found(p.window,"Предметы"),"инвентарь")
 await shot("09-inventory")
 p.inspect_item(w.weapon_id)
 expect(is_instance_valid(p.window.get_node_or_null("Info")),"карточка оружия")
 await shot("10-item")
 expect(press(p,"Создание") and text_found(p.window,"Создание предметов") and text_found(p.window,"Снаряжение"),"окно создания из сумки")
 await shot("11-craft")
 p.command(KEY_K)
 expect(p.mode=="K" and text_found(p.window,"Свободные очки"),"характеристики без ложного потолка")
 var minus=0
 for n in p.window.find_children("*","Button",true,false):
  if n.text in ["-","−"]:minus+=1
 expect(minus==0,"только плюсы")
 await shot("12-attributes")
 p.command(KEY_TAB)
 expect(p.mode=="Tab" and is_instance_valid(p.skill_board),"дерево навыков")
 await shot("13-tree")
 p.command(KEY_M)
 expect(p.mode=="M" and text_found(p.window,"Кромная долина"),"карта мира")
 expect(text_found(p.window,"Условные знаки"),"легенда карты")
 await shot("14-map")
 p.command(KEY_ESCAPE)
 expect(p.mode=="","Esc закрывает карту")
 p.command(KEY_ESCAPE)
 expect(p.mode=="pause" and text_found(p.window,"Пауза"),"Esc открывает настоящую паузу")
 await shot("15-pause")
 expect(press(p,"В главное меню") and p.mode=="confirm","подтверждение возврата")
 await shot("16-return-confirm")
 expect(press(p,"Отмена") and p.mode=="","отказ от выхода сохраняет мир")
 p.command(KEY_ESCAPE)
 expect(press(p,"Настройки") and p.mode=="options","настройки из настоящей паузы")
 await shot("17-game-settings")
 var embed=p.get_node_or_null("Меню")
 if not is_instance_valid(embed):
  for child in p.get_children():
   if child.get("embedded")==true:embed=child
 if is_instance_valid(embed):expect(press(embed,"Назад"),"возврат из настроек в мир")
 expect(p.mode=="","ввод возвращается после настроек")
 w.hero.position=Vector3(40,0,-180)
 w.hero.position.y=w.terrain.ground_y(40,-180)
 w.terrain.update(w.hero.position)
 for i in 3:await physics_frame
 for id in ["N01","N03"]:
  var actor=w.villagers.actors.get(id,{}).get("unit")
  expect(is_instance_valid(actor),"NPC загружен "+id)
  if not is_instance_valid(actor):continue
  w.hero.position=actor.position+Vector3(0,0,.7)
  p.command(KEY_E)
  expect(p.mode=="npc" and p.window!=null,"разговор через E "+id)
  await shot("18-dialog-"+id)
  p.command(KEY_ESCAPE)
  expect(p.mode=="","диалог закрыт "+id)
 w.save_session()
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 m=current_scene
 expect(press(m,"Играть") and text_found(m,"Следопыт"),"выбор существующего персонажа")
 await shot("19-continue")
 expect(press(m,"Продолжить"),"вход из сохранения")
 await scene_changed
 expect(is_instance_valid(current_scene.hero),"герой восстановлен")
 print("UI_ALL_FAIL ",failures)
 quit(failures)
