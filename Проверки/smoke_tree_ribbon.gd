extends SceneTree
var w
var failed:=0
func _initialize():run.call_deferred()
func ok(b:bool,t:String)->bool:
 print("RIBBON_QA ", "OK " if b else "FAIL ",t)
 if not b:failed+=1
 return b
func ticks(n:=2):
 for i in n:await physics_frame
func snap(name:String):
 if DisplayServer.get_name()=="headless":return
 var p:=OS.get_environment("PROBE_SHOTS")
 if p.is_empty():return
 RenderingServer.force_draw()
 var image:=root.get_texture().get_image()
 ok(image.get_size()==Vector2i(1280,720) and image.save_png(p.path_join(name+".png"))==OK,"кадр 1280×720 "+name)
func key(code:int):
 for pressed in [true,false]:
  var e:=InputEventKey.new()
  e.keycode=code
  e.physical_keycode=code
  e.pressed=pressed
  root.push_input(e,true)
func mouse(p:Vector2,button:=MOUSE_BUTTON_LEFT):
 for pressed in [true,false]:
  var e:=InputEventMouseButton.new()
  e.pressed=pressed
  e.position=p
  e.global_position=p
  e.button_index=button
  root.push_input(e,true)
func seek(n:Node,title:String)->Control:
 for c in n.get_children():
  if (c is Button or c is Label) and c.text==title:return c
  var x:=seek(c,title)
  if x!=null:return x
 return null
func click(n:Node,t:String):
 var c:=seek(n,t)
 if ok(c!=null,"UI "+t):mouse(c.get_global_rect().get_center())
 await ticks()
func card(id:int):
 var board:Control=w.panel.skill_board
 board.focus_node(id,false)
 await ticks()
 mouse(board.get_global_transform() * board.pos(id))
 await ticks()
 ok(w.panel.selected==id,"реальная карточка "+str(id))
func buy(id:int):
 await card(id)
 var old:int=w.skill_points
 var b:=seek(w.panel,"За очко")
 if not ok(b is Button and not b.disabled,"легальная кнопка покупки "+str(id)):return
 mouse(b.get_global_rect().get_center())
 await ticks()
 ok(w.learned_skill(id) and w.skill_points==old-1,"реальная покупка за 1 очко "+str(id))
func near(a:float,b:float)->bool:return absf(a-b)<.00015
func grow(lv:int):
 while w.level<lv:w.earn(w.next_xp())
func wolf()->Node3D:
 for mob in w.enemies:
  if is_instance_valid(mob) and mob.get_meta("encounter_id","")==&"MOB-01-A":return mob
 return null
func pose(pos:Vector3):
 w.hero.position=w.story.ground(pos)+Vector3.UP*.02
 w.hero.velocity=Vector3.ZERO
 w.path.clear()
 w.target=null
 w.chase=false
func phase(b:Control,p:float,photo:String):
 b._advance_glow(p)
 # Allow the CanvasItem draw signals to rebuild at the identical frozen viewport and phase.
 await process_frame
 await process_frame
 await snap(photo)
func run():
 if "--test-ui" not in OS.get_cmdline_user_args() or FileAccess.file_exists("user://test-ui.cfg"):
  quit(91);return
 if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
 change_scene_to_file("res://Сцены/Меню.tscn")
 await scene_changed
 await ticks()
 var m=current_scene
 await click(m,"Новая игра")
 m.choice_controls["class"].select(1)
 m.choice_controls["class"].item_selected.emit(1)
 m.entry.text="Свечение: проверка"
 m.entry.text_changed.emit(m.entry.text)
 await click(m,"К одежде →")
 await click(m,"К умениям →")
 await click(m,"Рекомендации класса")
 await click(m,"Войти в мир")
 await ticks(12)
 w=current_scene
 if not ok("story" in w,"штатный вход в мир"):quit(92);return
 while w.level<10:w.earn(w.next_xp())
 key(KEY_TAB)
 await ticks()
 for id in [11,30]:await buy(id)
 await card(42)
 var board:Control=w.panel.skill_board
 var buy_42:=seek(w.panel,"За очко")
 if not ok(buy_42 is Button and not buy_42.disabled,"штатная карточка 42 доступна"):quit(93);return
 var before:int=w.skill_points
 mouse(buy_42.get_global_rect().get_center())
 if not ok(board.pulse_id==42 and w.learned_skill(42) and w.skill_points==before-1,"реальная покупка 42 запускает свечение"):quit(94);return
 board.pulse_tween.kill()
 await phase(board,.10683761537075,"01-short-30-to-42")
 ok(not board.pulse_edges.is_empty(),"реальный движущийся контур ребра существует")
 await phase(board,.55,"02-normal-30-to-42")
 board._clear_glow()
 await process_frame
 await snap("03-static-30-to-42")
 # Resume natural live behavior for purchases and show that the limit remains unmodified.
 await buy(55)
 await card(86)
 ok(w.tree_route().has(55) and not w.Branches.is_live(86) and not w.can_learn(86) and w.Branches.LIVE_COUNT==100,"узел 55 законен, 86 закрыт, счётчик прежний")
 await snap("04-86-closed")
 await click(w.panel,"Обзор")
 await process_frame
 await snap("05-overview")
 print("TREE_RIBBON_FAIL ",failed)
 quit(failed)
