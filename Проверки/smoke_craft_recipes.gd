extends SceneTree
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
 print("CRAFT ","OK " if ok else "FAIL ",msg)
 if not ok:failures+=1
func find_button(n:Node,t:String,partial:=false)->Button:
 if n is Button and (n.text.begins_with(t) if partial else n.text==t):return n
 for c in n.get_children():
  var b:=find_button(c,t,partial)
  if b:return b
 return null
func shot(name:String):
 if DisplayServer.get_name()=="headless":return
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("MMO_SHOTS").path_join(name+".png"))
func run():
 if "--test-ui" not in OS.get_cmdline_user_args():quit(2);return
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 var m=current_scene
 m.create()
 m.entry.text="Следопыт"
 m.prepare_starter()
 m.apply_recommendations()
 m.enter(true)
 await scene_changed
 var w=current_scene
 w.panel.command(KEY_I)
 var tab:=find_button(w.panel.window,"Создание",true)
 check(tab!=null,"вход из вкладки инвентаря")
 if tab:tab.pressed.emit()

 var wardrobe=preload("res://Код/Гардероб.gd")
 var row=w.panel.window.find_child("Recipe_1",true,false)
 check(row is Button,"второй рецепт можно выбрать")
 row.pressed.emit()
 var id:String=wardrobe.IDS[1]
 var blocked:=find_button(w.panel.window,"Создать")
 check(blocked!=null and blocked.disabled,"Создать недоступно без материалов")
 var before:Dictionary=w.bag.duplicate()
 w.panel.craft_selected(id)
 check(w.bag==before,"отказ не списывает и не создаёт ничего")
 await shot("after-blocked")
 var cost:Dictionary=wardrobe.COST[1]
 for k in cost:w.bag[k]=cost[k]
 w.panel.crafting()
 var create:=find_button(w.panel.window,"Создать")
 check(create!=null and not create.disabled,"Создать доступно при точном количестве")
 await shot("after-ready")
 var amount:int=w.bag.get(id,0)
 create.pressed.emit()
 check(w.bag.get(id,0)==amount+1,"кнопка реально создаёт вещь")
 for k in cost:check(w.bag.get(k,0)==0,"списан материал "+str(k))
 check(w.panel.craft_recipe_index==1,"выбор сохранён после создания")
 check(find_button(w.panel.window,"Создать").disabled,"новый дефицит показан сразу после создания")
 var back:=find_button(w.panel.window,"В инвентарь")
 check(back!=null,"кнопка возврата существует")
 back.pressed.emit()
 check(find_button(w.panel.window,"Создание",true)!=null,"возврат открывает вкладки сумки")
 print("CRAFT_FAIL ",failures)
 quit(failures)
