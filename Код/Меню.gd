extends "res://Код/Оформление.gd"
var settings_file="user://test-ui.cfg" if "--test-ui" in OS.get_cmdline_user_args() else "user://options.cfg"
var embedded=false
var owner_panel
var cfg=ConfigFile.new()
var box
var screen=""
var wait_key=-1
var timer=0.
var previous
var keep
var entry
var body
var portrait
var choice={}
var selected_class=0
var class_hint
var starter_name=""
var starter_body=0
var starter_picks=[]
var card_buttons={}
var confirm_starter
var starter_count
const StarterArt=preload("res://Код/Руны.gd")
const STARTER_COLUMNS:=16
const STARTER_PAGE_SIZE:=64
const STARTER_CELL:=48
const STARTER_PITCH:=54
var starter_grid:Control
var starter_search:LineEdit
var starter_page_label:Label
var starter_empty:Label
var starter_prev:Button
var starter_next:Button
var starter_detail_title:Label
var starter_detail_text:Label
var starter_detail_meta:Label
var starter_page_index:=0
var starter_query:=""
var starter_preview_id:=-1
var choice_controls={}
var sizes=[Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080)]
var defaults=[KEY_TAB,KEY_K,KEY_I,KEY_M,KEY_E,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_Z,KEY_X,KEY_C,KEY_V,KEY_B,KEY_N,KEY_G,KEY_H,KEY_J]
var names=["Способности","Характеристики","Инвентарь","Карта","Взаимодействие","Умение 1","Умение 2","Умение 3","Умение 4","Умение 5","Умение 6","Расходник 1","Расходник 2","Расходник 3","Расходник 4","Расходник 5","Расходник 6","Расходник 7","Расходник 8","Расходник 9"]
func _ready():
 cfg.load(settings_file)
 if embedded:
  options()
  return
 var bg=put(self,TextureRect.new(),0,0,1920,1080)
 bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 bg.mouse_filter=MOUSE_FILTER_IGNORE
 # ResourceLoader resolves the imported texture inside an exported PCK.
 bg.texture=load("res://Ресурсы игры/Дубки.png")
 bg.modulate=Color(.82,.83,.83)
 var shade=put(self,TextureRect.new(),0,0,1920,1080)
 shade.mouse_filter=MOUSE_FILTER_IGNORE
 shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 var ramp=Gradient.new()
 ramp.offsets=PackedFloat32Array([0.,.40,.75,1.])
 ramp.colors=PackedColorArray([Color("080b0fef"),Color("080b0fc4"),Color("080b0f2c"),Color("080b0f10")])
 var texture=GradientTexture2D.new()
 texture.gradient=ramp
 texture.width=512
 texture.height=2
 texture.fill_from=Vector2.ZERO
 texture.fill_to=Vector2.RIGHT
 shade.texture=texture
 apply()
 if get_tree().get_meta("river_death_page",false) and cfg.has_section("hero"):
  get_tree().remove_meta("river_death_page")
  page("drowned",652,378,616,324,"Вы утонули")
  menu_label(box,"Выносливость кончилась. Продолжить можно с последнего безопасного берега.",32,116,542,72,20).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  menu_button(box,"Продолжить",32,238,270,49,enter.bind(false))
  menu_button(box,"В главное меню",318,238,262,49,main)
 else:
  if get_tree().has_meta("river_death_page"):get_tree().remove_meta("river_death_page")
  main()
func page(id,x,y,w,h,title):
 if is_instance_valid(box):
  remove_child(box)
  box.queue_free()
 screen=id
 wait_key=-1
 box=menu_panel(self,x,y,w,h)
 menu_label(box,title,32,40,w-64,60,36,true)
func main():
 if embedded:
  owner_panel.keys=get_tree().get_meta("keys")
  owner_panel.world.cam.far=get_tree().get_meta("range")
  owner_panel.world.sun.shadow_enabled=get_tree().get_meta("shadows")
  owner_panel.mode=""
  owner_panel.refresh_keys()
  queue_free()
  return
 page("main",88,216,420,444,"")
 var kicker=menu_label(box,"Р О Л Е В А Я   И Г Р А",32,30,356,28,15)
 kicker.add_theme_color_override("font_color",Color("ceaa72"))
 menu_label(box,"За тихой межой",30,57,365,63,42,true)
 var rule=put(box,ColorRect.new(),32,128,328,1)
 rule.color=Color("806543")
 rule.mouse_filter=MOUSE_FILTER_IGNORE
 for i in 3:
  var action=[start,options,confirm_exit][i]
  var button=menu_button(box,["Играть" if cfg.has_section("hero") else "Новая игра","Настройки","Выход"][i],32,146+74*i,328,56,action,22)
  button.focus_mode=FOCUS_ALL
 var footer=menu_label(box,"Глухоброд · Кромная долина",32,391,347,22,15)
 footer.add_theme_color_override("font_color",Color("b9b0a1"))

func confirm_exit():
 page("exit",730,420,460,220,"Выйти из игры?")
 menu_button(box,"Выйти",30,132,180,44,get_tree().quit)
 menu_button(box,"Отмена",246,132,180,44,main)
func start():
 if not cfg.has_section("hero"):create()
 else:
  page("continue",630,350,660,310,cfg.get_value("hero","name"))
  menu_button(box,"Продолжить",30,132,286,48,enter.bind(false))
  menu_button(box,"Новый персонаж",330,132,300,48,new_hero)
  menu_button(box,"Назад",30,218,600,48,main)
func new_hero():
 var dlg=menu_dialog(ConfirmationDialog.new())
 add_child(dlg)
 dlg.title="Создать другого героя?"
 dlg.dialog_text="Если войдёте в мир новым героем, он станет активным. Копия прошлого сохранения останется в папке сохранений."
 dlg.ok_button_text="К созданию героя"
 dlg.cancel_button_text="Отмена"
 dlg.confirmed.connect(func():create();dlg.queue_free())
 dlg.canceled.connect(dlg.queue_free)
 dlg.popup_centered(Vector2i(610,190))
func create(keep=false):
 page("create",270,120,1380,840,"Создание персонажа")
 menu_panel(box,40,100,650,640)
 portrait=put(box,Control.new(),40,100,650,640)
 if not keep:
  choice={}
  selected_class=0
  starter_name=""
  starter_body=0
  starter_picks=[]
 choice_controls={}
 menu_label(box,"Имя",754,100,500,24)
 entry=menu_text_field(box,754,126,544,46)
 entry.placeholder_text="Введите имя героя"
 entry.max_length=28
 body=pick("Основа",["Мужская","Женская"],184,show_body)
 choice_controls["face"]=pick("Форма лица",["Обычная","Шире","Уже"],252,look_changed.bind("face"))
 choice_controls["hair"]=pick("Причёска",Profiles.HAIR_NAMES,320,look_changed.bind("hair"))
 choice_controls["hair_color"]=pick("Цвет волос",["Исходный","Чёрный","Каштановый","Светлый","Медный"],388,look_changed.bind("hair_color"))
 choice_controls["skin"]=pick("Оттенок кожи",["Исходный","Светлый","Тёплый","Тёмный"],456,look_changed.bind("skin"))
 choice_controls["eyes"]=pick("Цвет глаз",["Исходный","Карий","Голубой","Зелёный"],524,look_changed.bind("eyes"))
 choice_controls["class"]=pick("Стартовый класс",Profiles.NAMES,592,class_changed)
 class_hint=menu_label(box,Profiles.BLURBS[selected_class],754,661,544,74,17)
 class_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 menu_label(box,"Перетащи модель, чтобы повернуть",100,710,550,26,16)
 entry.text=starter_name
 body.select(starter_body)
 for id in ["face","hair","hair_color","skin","eyes"]:choice_controls[id].select(choice.get(id,0))
 choice_controls["class"].select(selected_class)
 show_body(starter_body)
 menu_button(box,"Назад",754,762,176,48,main)
 var b=menu_button(box,"К одежде →",1058,762,240,48,prepare_clothes)
 b.disabled=entry.text.strip_edges().is_empty()
 entry.text_changed.connect(func(t):b.disabled=t.strip_edges().is_empty())
func pick(title,values,y,handler):
 menu_label(box,title,754,y,500,23,17)
 var option=menu_option(box,754,y+24,544,40)
 option.tooltip_text=title
 for text in values:option.add_item(text)
 option.item_selected.connect(handler)
 return option
func look_changed(i,id):
 choice[id]=i
 show_body(body.selected)
func class_changed(i):
 selected_class=i
 class_hint.text=Profiles.BLURBS[i]
func show_body(i):
 clear(portrait)
 preview(portrait,"Долина/"+["Male","Female"][i]+".gltf",0,0,650,640,true,choice)
func prepare_clothes():
 starter_name=entry.text.strip_edges()
 if starter_name.is_empty():return
 starter_body=body.selected
 clothes_page()

func clothes_page():
 page("clothes",270,120,1380,840,"Одежда на первое время")
 menu_panel(box,40,100,650,640)
 portrait=put(box,Control.new(),40,100,650,640)
 menu_label(box,"%s  ·  %s"%[starter_name,Profiles.NAMES[selected_class]],754,104,544,38,23)
 var subtitle=menu_label(box,"Обычный дорожный наряд. Его цвет не влияет на защиту, урон и характеристики.",754,147,544,65,19)
 subtitle.modulate=Color("dfbd79")
 subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var draft:Dictionary=choice.get("clothes",{})
 for i in Wardrobe.CLOTH_SLOTS.size():
  var slot=Wardrobe.CLOTH_SLOTS[i]
  var control=pick(["Рубаха","Штаны","Рукава и манжеты","Сапоги"][i],Wardrobe.CLOTH_NAMES,239+i*82,clothes_changed.bind(slot))
  control.select(int(draft.get(slot,0)))
 menu_label(box,"Можно вернуться к внешности и изменить выбор.",754,602,544,58,18)
 menu_label(box,"Перетащи модель, чтобы повернуть",100,710,550,26,16)
 show_body(starter_body)
 menu_button(box,"← К внешности",754,762,202,48,create.bind(true))
 menu_button(box,"К умениям →",1058,762,240,48,starter_page)

func clothes_changed(index:int,slot:String):
 var draft:Dictionary=choice.get("clothes",{})
 draft[slot]=index
 choice["clothes"]=draft
 show_body(starter_body)

func prepare_starter():
 starter_name=entry.text.strip_edges()
 if starter_name.is_empty():return
 starter_body=body.selected
 starter_page()

func starter_page():
 var available: Array=Profiles.starter_ids()
 var rows:=clampi(ceili(float(available.size())/STARTER_COLUMNS),1,4)
 var nav_y:=213+rows*STARTER_PITCH
 var bottom_y:=nav_y+209
 var height:=bottom_y+79
 page("starter",492,(1080-height)/2.,936,height,"Два стартовых умения")
 menu_label(box,"%s  ·  %s"%[starter_name,Profiles.NAMES[selected_class]],32,104,868,28,21)
 menu_label(box,"Выбери два из %s. Они попадут в ячейки 1 и 2."%available.size(),32,137,868,27,18)
 starter_search=put(box,LineEdit.new(),32,172,430,33)
 starter_search.placeholder_text="Найти умение или категорию"
 starter_search.text=starter_query
 starter_search.add_theme_font_override("font",MENU_BODY)
 starter_search.add_theme_font_size_override("font_size",18)
 starter_search.add_theme_stylebox_override("normal",MenuMetal.slot(430,33,Color("8582a5"),0))
 starter_search.add_theme_stylebox_override("focus",MenuMetal.button(430,33,"focus"))
 starter_search.text_changed.connect(starter_filter)
 starter_search.visible=available.size()>STARTER_COLUMNS
 starter_grid=put(box,Control.new(),32,213,864,rows*STARTER_PITCH)
 starter_grid.mouse_filter=MOUSE_FILTER_IGNORE
 starter_empty=menu_label(box,"Ничего не найдено",32,214,830,36,19)
 starter_prev=menu_button(box,"‹",32,nav_y,44,32,starter_step.bind(-1),21)
 starter_next=menu_button(box,"›",218,nav_y,44,32,starter_step.bind(1),21)
 starter_page_label=menu_label(box,"",83,nav_y,127,33,16)
 starter_page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 var detail=menu_panel(box,32,nav_y+42,872,115)
 detail.mouse_filter=MOUSE_FILTER_IGNORE
 starter_detail_title=menu_label(detail,"",15,9,838,29,25,true)
 starter_detail_text=menu_label(detail,"",15,40,831,43,18)
 starter_detail_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 starter_detail_meta=menu_label(detail,"",15,87,838,21,15)
 starter_detail_meta.add_theme_color_override("font_color",Color("dfbd79"))
 starter_count=menu_label(box,"",32,nav_y+163,864,38,19)
 menu_button(box,"← К одежде",32,bottom_y,173,46,clothes_page,17)
 menu_button(box,"Рекомендации класса",295,bottom_y,265,46,apply_recommendations,17)
 confirm_starter=menu_button(box,"Войти в мир",691,bottom_y,207,46,enter.bind(true),18)
 rebuild_starter_grid()

func starter_filtered()->Array:
 var result:=[]
 var needle:=starter_query.strip_edges().to_lower()
 for id in Profiles.starter_ids():
  var info:Dictionary=Profiles.starter_info(id)
  if info.is_empty():continue
  if needle.is_empty() or needle in str(info.name).to_lower() or needle in str(info.category).to_lower():
   result.append(id)
 return result

func starter_filter(query:String)->void:
 starter_query=query
 starter_page_index=0
 rebuild_starter_grid()

func starter_step(delta:int)->void:
 starter_page_index+=delta
 rebuild_starter_grid()

func rebuild_starter_grid()->void:
 for c in starter_grid.get_children():
  starter_grid.remove_child(c)
  c.queue_free()
 card_buttons.clear()
 var ids:=starter_filtered()
 var pages:=maxi(1,ceili(float(ids.size())/STARTER_PAGE_SIZE))
 starter_page_index=clampi(starter_page_index,0,pages-1)
 starter_prev.visible=pages>1
 starter_next.visible=pages>1
 starter_page_label.visible=pages>1
 starter_prev.disabled=starter_page_index==0
 starter_next.disabled=starter_page_index>=pages-1
 starter_page_label.text="%d / %d"%[starter_page_index+1,pages]
 starter_empty.visible=ids.is_empty()
 var from:=starter_page_index*STARTER_PAGE_SIZE
 for k in range(from,mini(from+STARTER_PAGE_SIZE,ids.size())):
  var id:int=ids[k]
  var cell:=k-from
  var b=menu_button(starter_grid,"",(cell%STARTER_COLUMNS)*STARTER_PITCH,floori(float(cell)/STARTER_COLUMNS)*STARTER_PITCH,STARTER_CELL,STARTER_CELL,toggle_starter.bind(id),16)
  b.focus_mode=FOCUS_ALL
  b.toggle_mode=true
  b.add_theme_stylebox_override("normal",MenuMetal.slot(STARTER_CELL,STARTER_CELL,Color("8582a5"),0))
  b.add_theme_stylebox_override("hover",MenuMetal.slot(STARTER_CELL,STARTER_CELL,Color("a7a4c6"),1))
  b.add_theme_stylebox_override("pressed",MenuMetal.slot(STARTER_CELL,STARTER_CELL,Color("efbf75"),1))
  var art:Texture2D=starter_icon(id)
  if art:
   var image=put(b,TextureRect.new(),5,5,38,38)
   image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
   image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
   image.mouse_filter=MOUSE_FILTER_IGNORE
   image.texture=art
  # The same description is available with a pointer and a keyboard.
  b.mouse_entered.connect(show_starter_info.bind(id))
  b.focus_entered.connect(show_starter_info.bind(id))
  b.accessibility_name=str(Profiles.starter_info(id).name)
  card_buttons[id]=b
 show_starter_info(-1)
 refresh_starter()

func starter_icon(id:int)->Texture2D:
 var info:Dictionary=Profiles.starter_info(id)
 var preset=info.get("icon")
 if preset is Texture2D:return preset
 return StarterArt.tree_icon(id)

func show_starter_info(id:int)->void:
 starter_preview_id=id
 var info:Dictionary=Profiles.starter_info(id)
 if info.is_empty():
  starter_detail_title.text="Описание умения"
  starter_detail_text.text="Наведи курсор на иконку или выбери её клавишей Tab."
  starter_detail_meta.text=""
  return
 starter_detail_title.text=str(info.name)
 starter_detail_text.text=str(info.description)
 starter_detail_meta.text="%s  ·  Мана: %s  ·  Откат: %s с"%[info.category,info.mana,str(info.cooldown).replace(".",",")]

func refresh_starter():
 for id in card_buttons:
  var card=card_buttons[id]
  var chosen:bool=id in starter_picks
  card.set_pressed_no_signal(chosen)
  card.modulate=Color.WHITE if chosen or starter_picks.size()<2 else Color("cdc7bd")
 var names=[]
 for id in starter_picks:
  var info:Dictionary=Profiles.starter_info(id)
  if not info.is_empty():names.append(str(info.name))
 starter_count.text="Выбрано %d из 2"%names.size()+("   ·   "+", ".join(names) if not names.is_empty() else "")
 confirm_starter.disabled=starter_picks.size()!=2

func toggle_starter(id:int):
 if Profiles.starter_info(id).is_empty():return
 if id in starter_picks:starter_picks.erase(id)
 elif starter_picks.size()<2:starter_picks.append(id)
 show_starter_info(id)
 refresh_starter()

func apply_recommendations():
 starter_picks=Profiles.RECOMMENDED[selected_class].duplicate()
 refresh_starter()

func enter(fresh):
 if fresh:
  if screen!="starter" or starter_name.is_empty() or Profiles.start_ids(starter_picks).size()!=2:return
  if cfg.has_section("hero"):
   var backup=settings_file.get_basename()+"-previous-%d-%d.cfg"%[int(Time.get_unix_time_from_system()),Time.get_ticks_msec()]
   if cfg.save(backup)!=OK:
    var dlg=menu_dialog(AcceptDialog.new())
    add_child(dlg)
    dlg.dialog_text="Не удалось сделать резервную копию. Старый герой не изменён."
    dlg.confirmed.connect(dlg.queue_free)
    dlg.popup_centered()
    return
  cfg.set_value("hero","name",starter_name)
  cfg.set_value("hero","model",["Male","Female"][starter_body])
  cfg.set_value("hero","look",choice.duplicate())
  cfg.set_value("hero","class_id",Profiles.IDS[selected_class])
  cfg.set_value("hero","starter",starter_picks.duplicate())
  if cfg.has_section("session"):cfg.erase_section("session")
 var mine_floor:int=0 if fresh else cfg.get_value("session","mine_floor",0)
 var map=load(preload("res://Код/СтараяШтольня.gd").scene_path(mine_floor))
 if not map:return
 get_tree().set_meta("model",cfg.get_value("hero","model"))
 get_tree().set_meta("look",cfg.get_value("hero","look",{}))
 get_tree().set_meta("class_id",cfg.get_value("hero","class_id","knight"))
 get_tree().set_meta("starter",Profiles.start_ids(cfg.get_value("hero","starter",[])))
 get_tree().set_meta("hero",cfg.get_value("hero","name"))
 for k in ["bottles","crypt","return","hp","mp","harvest","bag","seen","progress","atlas","checkpoint","equipment","mine_floor","mine_cleared","mine_explored","mine_transition","water_deaths"]:
  if get_tree().has_meta(k):get_tree().remove_meta(k)
 for meta_key in [&"villager_clock",&"act_one_story",&"act_one_entry_pending",&"act_two_story"]:
  if get_tree().has_meta(meta_key):get_tree().remove_meta(meta_key)
 get_tree().set_meta(&"act_one_entry_pending",true)
 if not fresh and cfg.has_section("session"):
  for key in cfg.get_section_keys("session"):get_tree().set_meta(key,cfg.get_value("session",key))
 if get_tree().change_scene_to_packed(map)==OK:cfg.save(settings_file)
func apply():
 get_viewport().scaling_3d_scale=cfg.get_value("game","scale",.75)
 get_tree().set_meta("range",cfg.get_value("game","range",85))
 get_tree().set_meta("shadows",cfg.get_value("game","shadows",false))
 get_tree().set_meta("keys",cfg.get_value("game","keys",defaults))
 AudioServer.set_bus_volume_db(0,linear_to_db(cfg.get_value("game","volume",.8)))
 if cfg.has_section_key("game","size"):
  get_window().mode=cfg.get_value("game","mode",0)
  if get_window().mode==0:get_window().size=cfg.get_value("game","size")
func options(tab=0):
 page("settings",480,216,960,648,"Настройки")
 box.get_child(0).position.y=8
 box.get_child(0).size.y=48
 for i in 3:
  var tab_button=menu_button(box,["Графика","Звук","Управление"][i],32+202*i,66,188,42,options.bind(i))
  tab_button.toggle_mode=true
  tab_button.set_pressed_no_signal(i==tab)
 if tab==0:
  for i in 5:
   menu_label(box,["Разрешение","Режим окна","Дальность","Тени","Качество 3D"][i],60,144+i*58,320,42)
   var sel=menu_option(box,390,144+i*58,490,42)
   for t in [["1280 × 720","1366 × 768","1920 × 1080"],["Окно","Во весь экран"],["55 м","85 м"],["Нет","Да"],["Экономное","Обычное","Полное"]][i]:sel.add_item(t)
   sel.select([maxi(0,sizes.find(cfg.get_value("game","size",get_window().size))),int(cfg.get_value("game","mode",0)==3),int(cfg.get_value("game","range",85)==85),int(cfg.get_value("game","shadows",false)),[.6,.75,1.].find(cfg.get_value("game","scale",.75))][i])
   sel.item_selected.connect(change.bind(i))
 elif tab==1:
  menu_label(box,"Общая громкость",60,144,320,42)
  var slider=put(box,HSlider.new(),390,144,490,42)
  slider.add_theme_stylebox_override("slider",MenuMetal.button(126,20,"normal"))
  slider.add_theme_stylebox_override("grabber_area",MenuMetal.button(126,20,"pressed"))
  slider.add_theme_stylebox_override("grabber_area_highlight",MenuMetal.button(126,20,"hover"))
  slider.value=100*cfg.get_value("game","volume",.8)
  slider.value_changed.connect(func(v):cfg.set_value("game","volume",v/100.))
 else:
  var scroll=put(box,ScrollContainer.new(),40,130,880,410)
  var column=VBoxContainer.new()
  scroll.add_child(column)
  scroll.get_v_scroll_bar().add_theme_stylebox_override("grabber",MenuMetal.button(20,36,"normal"))
  var keys=cfg.get_value("game","keys",defaults)
  for i in keys.size():
   var b=menu_button(column,names[i]+"     "+OS.get_keycode_string(keys[i]),0,0,800,42,listen.bind(i))
   b.custom_minimum_size=Vector2(800,42)
 menu_button(box,"Применить",640,574,180,44,save)
 menu_button(box,"Назад",840,574,90,44,cancel)
func listen(i):
 wait_key=i
 box.get_child(0).text="Нажмите клавишу"
 box.get_child(0).position.y=0
func change(v,i):
 cfg.set_value("game",["size","mode","range","shadows","scale"][i],[sizes[v],3*v,55+30*v,bool(v),[.6,.75,1.][v]][i])
func save():
 previous=[get_window().size,get_window().mode]
 apply()
 if previous!=[get_window().size,get_window().mode]:
  timer=15
  page("confirm",630,400,660,250,"Сохранить режим?")
  keep=menu_button(box,"Оставить",36,145,250,50,commit)
  menu_button(box,"Вернуть",360,145,250,50,cancel)
 else:commit()
func commit():
 timer=0
 cfg.save(settings_file)
 main()
func cancel():
 if timer>0:
  get_window().mode=previous[1]
  get_window().size=previous[0]
 timer=0
 cfg.clear()
 cfg.load(settings_file)
 apply()
 main()
func _process(dt):
 if timer>0:
  timer=maxf(.001,timer-dt)
  keep.text="Оставить  "+str(ceili(timer))
  if timer<.01:cancel()
func _input(e):
 if not (e is InputEventKey and e.pressed and not e.echo):return
 if embedded:get_viewport().set_input_as_handled()
 if e.physical_keycode==KEY_ESCAPE:
  if screen!="main":cancel()
 elif wait_key>=0:
  if e.physical_keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
   var dlg=menu_dialog(AcceptDialog.new())
   add_child(dlg)
   dlg.dialog_text="Стрелки оставлены для движения."
   dlg.confirmed.connect(options.bind(2))
   dlg.popup_centered()
   return
  var keys=cfg.get_value("game","keys",defaults).duplicate()
  var j=keys.find(e.physical_keycode)
  if j>=0 and j!=wait_key:
   var dlg=menu_dialog(ConfirmationDialog.new())
   add_child(dlg)
   dlg.dialog_text="Поменять клавиши с действием «"+names[j]+"»?"
   dlg.confirmed.connect(swap.bind(keys,j,e.physical_keycode))
   dlg.canceled.connect(options.bind(2))
   dlg.popup_centered()
  else:swap(keys,-1,e.physical_keycode)
func swap(keys,j,key):
 if j>=0:keys[j]=keys[wait_key]
 keys[wait_key]=key
 cfg.set_value("game","keys",keys)
 options(2)
