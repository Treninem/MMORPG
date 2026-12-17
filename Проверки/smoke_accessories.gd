extends SceneTree

var fails:=0
var world:Node
const RED:="ring_red_inlay"
const TRI:="ring_triangular"
const ACC=preload("res://Код/Аксессуары.gd")
const BRACELET="test_bracelet"
const NECKLACE="test_necklace"
const FILE:="user://test-ui.cfg"
func _initialize():run.call_deferred()
func expect(found:bool,k:String)->bool:
 print("RINGS ","OK " if found else "FAIL ",k)
 if not found:fails+=1
 return found
func ticks(t:int):
 for i in t:await process_frame
func snap(n:String):
 if DisplayServer.get_name()=="headless":return
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 expect(img.get_size()==Vector2i(1280,720),n+" 1280×720")
 expect(img.save_jpg(OS.get_environment("RING_OUT").path_join(n+".jpg"),.88)==OK,"кадр записан: "+n)
func named(n:Node,title:String)->Button:
 if not is_instance_valid(n):return null
 for b in n.find_children("*","Button",true,false):
  if b.text==title:return b
 return null
func tip(n:Node,title:String,equipped:=false)->Button:
 for b in n.find_children("*","Button",true,false):
  if b.tooltip_text==(title+" · ПКМ: снять" if equipped else title):return b
 return null
func click(target:Button,button:=MOUSE_BUTTON_LEFT):
 if target==null:return
 if DisplayServer.get_name()=="headless":
  if button==MOUSE_BUTTON_LEFT:target.pressed.emit()
  else:
   var e:=InputEventMouseButton.new()
   e.button_index=button
   e.pressed=true
   target.gui_input.emit(e)
  return
 for state in [true,false]:
  var e:=InputEventMouseButton.new()
  e.button_index=button
  e.pressed=state
  e.position=target.get_global_rect().get_center()
  e.global_position=e.position
  root.push_input(e,true)
func key(code:int):
 if DisplayServer.get_name()=="headless":
  world.panel.command(code)
  return
 for state in [true,false]:
  var e:=InputEventKey.new()
  e.pressed=state
  e.keycode=code
  e.physical_keycode=code
  root.push_input(e,true)
func resume()->bool:
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await ticks(5)
 click(named(current_scene,"Играть"))
 await ticks(5)
 var go:=named(current_scene,"Продолжить")
 if not expect(go!=null,"кнопка Продолжить в главном меню"):return false
 click(go)
 for i in 150:
  await process_frame
  if current_scene and current_scene.has_method("save_session"):
   world=current_scene
   await ticks(15)
   return true
 return false
func named_label(base:Node,wanted:String)->bool:
 if base is Label and base.text==wanted:return true
 for child in base.get_children():
  if named_label(child,wanted):return true
 return false
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 ACC.set_test_catalog({BRACELET:{"kind":"bracelet","title":"Проверочный браслет"},NECKLACE:{"kind":"necklace","title":"Проверочная цепочка"}})
 var baseline:bool="--baseline" in OS.get_cmdline_user_args()
 DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
 seed(312)
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Следопыт"
 m.prepare_clothes()
 m.starter_page()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 world=current_scene
 await ticks(15)
 key(KEY_I)
 await ticks(20)
 if not expect(world.panel.mode=="I","I открывает штатный инвентарь"):quit(1);return
 if baseline:
  await snap("00-before")
  quit(fails);return
 expect(named_label(world.panel.window,"Аксессуар 1") and named_label(world.panel.window,"Аксессуар 2"),"оба слота подписаны Аксессуар")
 var old_equipment:Dictionary=world.equipment.duplicate()
 var weapon:String=world.weapon_id
 expect(world.save_session(),"старый формат: реальный сейв без ring_1 и ring_2")
 if not expect(await resume(),"штатное Продолжить для старого сохранения"):quit(1);return
 expect(world.equipment==old_equipment and world.weapon_id==weapon,"старый набор одежды и оружие сохранены")
 expect(not world.bag.has(RED) and not world.bag.has(TRI),"в новом герое и старом сейве выдачи колец нет")
 key(KEY_I)
 await ticks(20)
 await snap("01-empty")
 var base_armor:float=world.armor_value()
 var base_damage:float=world.skill_damage(0)
 # These two IDs are seeded only in the isolated smoke-test save.
 world.bag[RED]=1
 world.bag[TRI]=1
 world.save_session()
 if not expect(await resume(),"чтение пробных экземпляров из test-ui.cfg"):quit(1);return
 key(KEY_I)
 await ticks(20)
 click(named(world.panel.window,"Снаряжение"))
 await ticks(10)
 var red:="Кольцо с красной вставкой"
 var tri:="Кольцо с треугольной вставкой"
 if not expect(tip(world.panel.window,red)!=null and tip(world.panel.window,tri)!=null,"кольца видны в фильтре «Снаряжение»"):quit(1);return
 click(tip(world.panel.window,red))
 await ticks(10)
 if not expect(named(world.panel.window,"Надеть")!=null,"ЛКМ открыл карточку"):quit(1);return
 await snap("02-card")
 click(named(world.panel.window,"Надеть"))
 await ticks(12)
 expect(world.equipment.get("ring_1","")==RED and not world.equipment.has("ring_2"),"надеть через карточку -> кольцо 1")
 click(tip(world.panel.window,tri),MOUSE_BUTTON_RIGHT)
 await ticks(15)
 expect(world.equipment.get("ring_2","")==TRI,"ПКМ в сумке -> второе отличное кольцо")
 expect(tip(world.panel.window,red,true)!=null and tip(world.panel.window,tri,true)!=null and tip(world.panel.window,red)==null and tip(world.panel.window,tri)==null,"оба теперь видны в экипировке, в сумке не дублируются")
 expect(is_equal_approx(world.armor_value(),base_armor) and is_equal_approx(world.skill_damage(0),base_damage),"без влияния на броню и урон")
 await snap("03-worn")
 world.bag[BRACELET]=1
 world.bag[NECKLACE]=1
 expect(not world.equip_accessory(BRACELET),"занятые слоты не вытесняют старый предмет")
 expect(world.equip_accessory(RED) and world.equip_accessory(BRACELET),"браслет подходит в первый слот")
 expect(world.equip_accessory(TRI) and world.equip_accessory(NECKLACE),"цепочка подходит во второй слот")
 expect(world.equipment.get("ring_1")==BRACELET and world.equipment.get("ring_2")==NECKLACE,"смешанные украшения сосуществуют")
 expect(ACC.kind_name(BRACELET)=="Браслет" and ACC.kind_name(NECKLACE)=="Цепочка","типы не подменяют кольцом")
 expect(world.equip_accessory(BRACELET) and world.equip_accessory(NECKLACE),"оба тестовых аксессуара снимаются")
 expect(world.equip_accessory(NECKLACE) and world.equip_accessory(BRACELET),"оба типа подходят и в обратном порядке")
 expect(world.equip_accessory(NECKLACE) and world.equip_accessory(BRACELET),"пустые слоты восстановлены")
 world.bag.erase(BRACELET)
 world.bag.erase(NECKLACE)
 expect(world.equip_accessory(RED) and world.equip_accessory(TRI),"старые кольца по-прежнему надеваются")
 if not expect(await resume(),"загрузка после надевания без ручного сейва"):quit(1);return
 expect(world.equipment.get("ring_1","")==RED and world.equipment.get("ring_2","")==TRI,"оба кольца восстановлены")
 expect(world.weapon_id==weapon and old_equipment.keys().all(func(k):return old_equipment[k]==world.equipment.get(k,"")),"старые слоты и оружие не тронуты")
 key(KEY_I)
 await ticks(15)
 click(tip(world.panel.window,red,true),MOUSE_BUTTON_RIGHT)
 await ticks(12)
 expect(not world.equipment.has("ring_1") and world.equipment.get("ring_2","")==TRI and tip(world.panel.window,red)!=null,"ПКМ снимает только первое, возвращает в сумку")
 click(tip(world.panel.window,tri,true))
 await ticks(10)
 if not expect(named(world.panel.window,"Снять")!=null,"карточка второго кольца имеет отдельную кнопку снятия"):quit(1);return
 click(named(world.panel.window,"Снять"))
 await ticks(10)
 expect(world.equipment==old_equipment and world.bag.get(RED)==1 and world.bag.get(TRI)==1,"снятие не меняет количество и остальные слоты")
 if not expect(await resume(),"загрузка после снятия без ручного сейва"):quit(1);return
 expect(world.equipment==old_equipment and world.bag.get(RED)==1 and world.bag.get(TRI)==1,"снятие обоих сохранено")
 key(KEY_I)
 await ticks(4)
 key(KEY_ESCAPE)
 await ticks(4)
 expect(world.panel.mode!="I","Esc закрывает штатный инвентарь")
 print("ACCESSORIES_FAIL ",fails)
 quit(fails)
