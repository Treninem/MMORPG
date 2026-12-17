extends "res://Код/Оформление.gd"
var world
var danger
var aim=false
var aim_id=1
const Backpack=preload("res://Код/ДорожныйРюкзак.gd")
const Accessories=preload("res://Код/Аксессуары.gd")
const Water=preload("res://Код/ВодныйИмпульс.gd")
const Air=preload("res://Код/ВоздушныйТолчок.gd")
const SlotArt=preload("res://Код/Руны.gd")
var destination
var signal_kind=0
var until=0
var digits=[]
var atlas={}
var view
var top
var taking=false
var previous_cell=Vector2i(9999,9999)
var survey_pending:Dictionary={}
var survey_last_queue:=Vector2i(9999,9999)
var survey_idle_since:=0
var survey_last_motion_position:=Vector2(INF,INF)
var survey_not_before:=0
var survey_post_draw:=Callable()
const SURVEY_IDLE_MS:=220
const SURVEY_SPACING_MS:=100
const SURVEY_PENDING_LIMIT:=32
var remembered={}
var iconset=[]
var window
var mode=""
var map
var mini
var zoom=2.04
var pan=Vector2.ZERO
var mark
var turn=false
var seen={}
var bars=[]
var counts=[]
var slots=[]
var assign=[]
var progression
var guard_indicator
var order=[]
var quick=["health","mana","bread","meat","herb","","","",""]
var items={"bone":["Кость","graveyard/Bone.gltf"],"health":["Лечебное зелье","Долина/Potion_1.gltf"],"mana":["Зелье маны","Долина/Potion_2.gltf"],"bread":["Хлеб","food/bread.glb"],"meat":["Мясо","food/meat-raw.glb"],"herb":["Лечебная трава","Долина/Flower_3_Group.gltf"],"ore":["Руда","nature/rock_largeA.glb"],"sword":["Бронзовый меч","Долина/Sword_Bronze.gltf"]}
var draft=[0,0,0,0,0,0]
var dragging=false
var keys
var status
var selected=0
var filter=0
func _ready():
 assign=Profiles.first_slots(world.class_id,world.startup)
 selected=assign[0]
 for id in Profiles.WEAPONS:
  var weapon_data:Dictionary=Profiles.WEAPONS[id]
  items[id]=[weapon_data.name,weapon_data.path]
 for id in Accessories.ids():
  items[id]=[Accessories.title(id),""]
 items["book_path"]=["Книга пути",""]
 items["book_skill"]=["Книга навыка",""]
 items[Backpack.ID]=[Backpack.NAME,""]
 items["wood"]=["Деревянные заготовки","nature/log_stack.glb"]
 items["fiber"]=["Растительное волокно","Долина/Flower_3_Group.gltf"]
 var sex=get_tree().get_meta("model","Male")
 for i in Wardrobe.IDS.size():
  items[Wardrobe.IDS[i]]=[Wardrobe.NAMES[i],"Одежда/"+sex+"_"+Wardrobe.ICON_PARTS[i]+".gltf"]
 quick=world.bag.get("_quick",quick)
 order=world.bag.get("_order",items.keys()).duplicate()
 for id in items:
  if id not in order:order.append(id)
 size=Vector2(1920,1080)
 var cursor=Image.new()
 cursor.load_svg_from_string('<svg width="32" height="32" xmlns="http://www.w3.org/2000/svg"><path d="M2 2L27 17L17 19L13 29Z" stroke="#10161b" stroke-width="3" fill="#c9a768"/><path d="M5 6L20 16L13 16Z" fill="#fff3cd"/></svg>')
 Input.set_custom_mouse_cursor(ImageTexture.create_from_image(cursor),Input.CURSOR_ARROW,Vector2(2,2))
 atlas=get_tree().get_meta("atlas",{})
 get_tree().set_meta("atlas",atlas)
 view=SubViewport.new()
 view.size=Vector2i(256,256)
 view.render_target_update_mode=SubViewport.UPDATE_DISABLED
 add_child(view)
 top=Camera3D.new()
 view.add_child(top)
 top.cull_mask=1
 top.projection=Camera3D.PROJECTION_ORTHOGONAL
 top.size=64
 top.rotation_degrees.x=-90
 top.current=true
 top.environment=world.cam.environment
 for m in world.hero.find_children("*","MeshInstance3D",true,false):m.layers=2
 mouse_filter=MOUSE_FILTER_IGNORE
 keys=get_tree().get_meta("keys",[KEY_TAB,KEY_K,KEY_I,KEY_M,KEY_E,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_Z,KEY_X,KEY_C,KEY_V,KEY_B,KEY_N,KEY_G,KEY_H,KEY_J])
 seen=get_tree().get_meta("seen",{})
 get_tree().set_meta("seen",seen)
 panel_at(self,24,810,232,246)
 if world.mine.floor_id>0:
  var key:String=world.map_area_key()
  if not world.mine.explored.has(key):world.mine.explored[key]={}
  remembered=world.mine.explored[key]
 label(self,world.location_title(),40,816,202,22,17)
 mini=canvas(self,38,844,204,204,true)
 status=label(self,"",790,26,340,54,22)
 status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 for r in [[775,925,370,16,"b54137"],[775,946,370,13,"427eb5"],[775,969,181,8,"b78a42"],[964,969,181,8,"9d9181"]]:
  var bar=put(self,ProgressBar.new(),r[0],r[1],r[2],r[3])
  bar.show_percentage=false
  bar.add_theme_stylebox_override("background",skin(Color("171b1f"),ink))
  bar.add_theme_stylebox_override("fill",skin(Color(r[4]),ink))
  bars.append(bar)
 for i in 2:
  var d=label(self,"",1050,922+i*20,94,18,14)
  d.hide()
  digits.append(d)
 for i in [0,1]:bars[i].hide()
 bars[2].position=Vector2(775,970)
 bars[3].position=Vector2(964,970)
 label(self,"Голод                         Усталость",775,948,370,19,14)
 progression=label(self,"",775,917,370,24,16)
 guard_indicator=label(self,"",775,885,370,24,16)
 add_vital_pair(self)
 for i in 6:
  var b=btn(self,"",769+64*i,989,58,58,cast.bind(i))
  b.gui_input.connect(keep_empty_slot_clicks.bind(b))
  slots.append(b)
  iconset.append(icon_at(b,6,6,46))
  var reload=inv_center(b,"",0,10,58,47,24)
  reload.name="Cooldown"
  label(b,key(i+5),4,0,50,16,14).name="Key"
 bag_head(bag_label(self,"Расходники",1331,892,180,23,19))
 for i in 9:
  var b=inv_slot(self,1331+44*(i%3),918+44*floori(i/3.),38,38,Color("586582"),consume.bind(i))
  b.set_drag_forwarding(drag_quick.bind(i),can_quick,drop_quick.bind(i))
  refresh_quick(b,i)
  var hotkey=bag_label(b,key(i+11),2,0,24,16,13)
  hotkey.name="Key"
  var count=bag_center(b,"",20,19,17,16,14)
  for text in [hotkey,count]:
   text.add_theme_font_override("font",MENU_ACTION)
   text.add_theme_color_override("font_outline_color",Color("0c0a08"))
   text.add_theme_constant_override("outline_size",4)
  counts.append(count)
 update_slots()
func consume(i):
 use(quick[i])
func refresh_quick(b,i):
 var previous=b.get_node_or_null("QuickArt")
 if previous:
  b.remove_child(previous)
  previous.queue_free()
 var id=quick[i]
 b.tooltip_text="" if id=="" else items[id][0]
 if id!="":
  var count=b.get_child_count()
  inventory_preview(b,id,2,2,34,34)
  if b.get_child_count()>count:
   var artwork=b.get_child(-1)
   artwork.name="QuickArt"
   b.move_child(artwork,0)
func drag_quick(_at,i):
 return quick[i] if quick[i]!="" else null
func can_quick(_at,id):
 return id in ["health","mana","meat","bread","herb"]
func drop_quick(_at,id,i):
 if not can_quick(_at,id):return
 var j=quick.find(id)
 if j!=-1:quick[j]=quick[i]
 quick[i]=id
 world.bag["_quick"]=quick
 for k in 9:refresh_quick(counts[k].get_parent(),k)
func drag_item(_at,id):return id
func can_item(_at,id):return items.has(id)
func drop_item(_at,id,other):
 if not items.has(id):return
 var j=order.find(id)
 var k=order.find(other)
 if j<0 or k<0:return
 order[j]=other
 order[k]=id
 world.bag["_order"]=order
 inventory.call_deferred()
func key(i):return OS.get_keycode_string(keys[i])
func keep_empty_slot_clicks(event:InputEvent,button:Button):
 if button.mouse_filter==MOUSE_FILTER_PASS and event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_RIGHT:
  button.accept_event()

func empty_crypt_skill_at(pixel:Vector2)->bool:
 if mode!="" or not world.crypt or world.mine.floor_id!=0:return false
 for i in slots.size():
  if assign[i]<0 and slots[i].is_visible_in_tree() and slots[i].get_global_rect().has_point(pixel):return true
 return false

func slot_icon(id:int)->Texture2D:
 var node:int=world.spell_node(id)
 if Profiles.Starter.DEFS.has(id):return Profiles.Starter.info(id).icon
 return SlotArt.atlas_icon(node) if node>=0 else SlotArt.get_icon(id)
func decimal_ru(value:float,precision:int)->String:
 var printed:String=("%.*f"%[precision,value]).replace(".",",")
 if "," in printed:
  while printed.ends_with("0"):printed=printed.trim_suffix("0")
  printed=printed.trim_suffix(",")
 return printed
func slot_name(id:int)->String:
 if id==Water.ID:return Water.NAME
 if id==Air.ID:return Air.NAME
 if Profiles.Starter.DEFS.has(id):return Profiles.Starter.DEFS[id].name
 return Profiles.SKILL[id] if id>=0 and id<Profiles.SKILL.size() else "Не назначено"
func update_slots():
 for i in 6:
  var b=slots[i]
  b.disabled=assign[i]<0
  b.mouse_filter=MOUSE_FILTER_PASS if assign[i]<0 and world.crypt and world.mine.floor_id==0 else MOUSE_FILTER_STOP
  b.tooltip_text=slot_name(assign[i])
  b.text=""
  b.get_node("Cooldown").text=""
  iconset[i].modulate=Color.WHITE
  iconset[i].texture=slot_icon(assign[i])
func amount(id):return world.bottles if id=="health" else world.bag.get(id,0)
func use(id):
 if amount(id)<1:return
 if id in ["book_path","book_skill"]:
  tree()
  return
 if id==Backpack.ID:
  if not world.equip_capacity_item(id):
   if mode=="I":inspect_item(id)
   return
 elif Accessories.contains(id):
  if not world.equip_accessory(id):
   if mode=="I":inspect_item(id)
   return
 elif id in Wardrobe.IDS:world.equip_item(id)
 elif id in Profiles.WEAPONS:world.equip_weapon(id)
 elif id=="health":world.action(2)
 elif world.cd<=0:
  if id=="mana" and world.mp<world.max_mp():world.mp=minf(world.max_mp(),world.mp+30)
  elif id=="herb" and world.hp<world.max_hp():world.hp=minf(world.max_hp(),world.hp+12)
  elif id in ["bread","meat"] and world.hunger>0:world.hunger=maxf(0,world.hunger-25)
  else:return
  world.bag[id]-=1
  world.cd=1.
 if mode=="I":inventory.call_deferred()
func cast(i):
 var id=assign[i]
 if not world.can_assign_skill(id):return
 var spell=world.targeted_spell(id)
 if spell!=null:
  if spell.can_aim(world):
   aim=true
   aim_id=id
  return
 if world.slotted_cooldown(id)>0.:return
 if Profiles.Starter.DEFS.has(id):
  world.starter_actions.cast(world,id)
  return
 if id in [1,4] and world.mp>=Profiles.MANA[id]:
  aim=true
  aim_id=id
 elif id in [0,3,5]:world.cast_skill(id)
var last_map_cell=Vector2i(9999,9999)
var next_map=0
var next_ui=0
func _process(_dt):
 var stamp=Time.get_ticks_msec()
 if stamp<next_ui:return
 next_ui=stamp+50
 queue_redraw()
 digits[0].text="%d / %d"%[world.hp,world.max_hp()]
 digits[1].text="%d / %d"%[world.mp,world.max_mp()]
 var vals=[world.hp,world.mp,world.hunger,world.fatigue]
 for i in 4:
  bars[i].max_value=[world.max_hp(),world.max_mp(),100,100][i]
  bars[i].value=vals[i]
  bars[i].tooltip_text=["Здоровье","Мана","Голод","Усталость"][i]+"  %d / %d"%[vals[i],bars[i].max_value]
  if i==3 and world.weapon_id=="spear":
   bars[i].tooltip_text+="\nЗапас для бега и выпадов: %.1f / 100\nОбычный выпад: %.0f"%[100.-world.fatigue,world.ranged_weapon.spear_cost()]
 for i in counts.size():
  counts[i].text=str(amount(quick[i])) if quick[i]!="" else ""
  counts[i].get_parent().disabled=mode!="I" and (amount(quick[i])==0 or world.cd>0)
 for i in 6:
  if assign[i]>=0:
   var cd:float=world.slotted_cooldown(assign[i])
   slots[i].get_node("Cooldown").text=str(ceili(cd)) if cd>0. else ""
   iconset[i].modulate=Color(.43,.43,.45,1.) if cd>0. else Color.WHITE
   slots[i].disabled=cd>0.
 progression.text="%s · Уровень %d · Опыт %d/%d"%[Profiles.NAMES[Profiles.index(world.class_id)],world.level,world.xp,world.next_xp()]
 guard_indicator.text="Защитная стойка · %.1f с"%world.guard_time if world.guard_time>0. else ""
 status.text=world.target_status_text(world.target)
 var pt=world.cell(world.hero.position)
 var id:String=world.map_area_key()
 if not seen.has(id):seen[id]={}
 if not seen[id].has(pt):seen[id][pt]=true
 update_survey(pt,stamp)
 if pt!=last_map_cell or stamp>=next_map:
  last_map_cell=pt
  next_map=stamp+180
  mini.queue_redraw()
 if mode=="M" and map:map.queue_redraw()
func close():
 restore_world_view()
 if is_instance_valid(window):
  remove_child(window)
  window.queue_free()
  window=null
 mode=""
 craft_example=false
func open_page(id,title,x,y,w,h):
 close()
 mode=id
 window=panel_at(self,x,y,w,h)
 if not title.is_empty():menu_label(window,title,32,18,w-100,48,36,true)
 return menu_close(window,w,close)
func open_pause_page(id,title,x,y,w,h):
 close()
 mode=id
 window=menu_panel(self,x,y,w,h)
 menu_label(window,title,32,18,w-100,48,36,true)
 menu_close(window,w,close)

func options():
 close()
 mode="options"
 var menu=load("res://Код/Меню.gd").new()
 menu.embedded=true
 menu.owner_panel=self
 add_child(menu)
func refresh_keys():
 for i in 6:slots[i].get_node("Key").text=key(i+5)
 for i in 9:counts[i].get_parent().get_node("Key").text=key(i+11)
func _exit_tree():
 if survey_post_draw.is_valid() and RenderingServer.frame_post_draw.is_connected(survey_post_draw):
  RenderingServer.frame_post_draw.disconnect(survey_post_draw)
 restore_world_view()
 Input.set_custom_mouse_cursor(null)
func command(code):
 if mode=="options":return
 var i=keys.find(code)
 if aim and code==KEY_ESCAPE:
  aim=false
  return
 if code==KEY_ESCAPE:
  if mode!="":close()
  else:
   open_pause_page("pause","Пауза",720,340,480,400)
   menu_button(window,"Продолжить",55,100,370,54,close)
   menu_button(window,"Настройки",55,180,370,54,options)
   menu_button(window,"В главное меню",55,260,370,54,confirm)
 elif i in [0,1,2,3]:
  if mode==["Tab","K","I","M"][i]:close()
  else:[tree,stats,inventory,big_map][i].call()
 elif mode=="":
  if i==4:world.action(3)
  elif i>=5 and i<11:cast(i-5)
  elif i>=11:use(quick[i-11])
func confirm():
 open_pause_page("confirm","Вернуться в меню?",680,390,560,270)
 menu_button(window,"Да",40,140,200,50,world.action.bind(4))
 menu_button(window,"Отмена",300,140,200,50,close)
var bag_scroll_position:=0
func inv_center(p,s,x,y,w,h,sz=18):
 var o=label(p,s,x,y,w,h,sz)
 o.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 return o
func bag_btn(p,s,x,y,w,h,action,sz=18):
 return menu_button(p,s,x,y,w,h,action,sz)
func bag_label(p,s,x,y,w,h,sz=18):
 return menu_label(p,s,x,y,w,h,sz)
func bag_center(p,s,x,y,w,h,sz=18):
 var o=bag_label(p,s,x,y,w,h,sz)
 o.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 return o
func bag_head(o):o.add_theme_font_override("font",MENU_SERIF)
func inventory():
 close()
 mode="I"
 window=put(self,Control.new(),0,0,1920,1080)
 var ground=put(window,Control.new(),0,0,1920,1080)
 ground.draw.connect(draw_inventory_ground.bind(ground))
 for i in 4:
  var tab=bag_btn(window,["Создание","Инвентарь","Навыки","Карта"][i],51+i*185,40,169,46,[crafting,inventory,tree,big_map][i],21)
  if i==1:
   tab.disabled=true
   tab.add_theme_color_override("font_disabled_color",Color("fff0c4"))
 var level=bag_label(window,"УРОВЕНЬ   "+str(world.level),1430,30,276,24,17)
 level.add_theme_color_override("font_color",gold)
 var exp=put(window,ProgressBar.new(),1430,53,322,9)
 exp.max_value=world.next_xp()
 exp.value=world.xp
 exp.show_percentage=false
 exp.add_theme_stylebox_override("background",skin(Color("201b17"),Color("705735")))
 exp.add_theme_stylebox_override("fill",skin(Color("b39153"),Color("e9be72")))
 bag_label(window,"Опыт  %d / %d"%[world.xp,world.next_xp()],1430,79,275,19,15)
 bag_btn(window,"Закрыть  ×",1766,40,102,46,close,17)
 var hero_name=bag_center(window,str(get_tree().get_meta("hero","Герой")),278,123,562,48,36)
 bag_head(hero_name)
 bag_center(window,Profiles.NAMES[Profiles.index(world.class_id)],278,177,562,28,21).add_theme_color_override("font_color",gold)
 var look:Dictionary=world.avatar_look()
 look["preview_weapon"]=world.weapon_id
 preview(window,"Долина/"+get_tree().get_meta("model","Male")+".gltf",277,203,566,741,true,look)
 bag_center(window,"Зажми ЛКМ, чтобы повернуть",280,917,562,31,16).add_theme_color_override("font_color",Color("b1a58f"))
 var attr_title=bag_label(window,"Характеристики",52,170,267,36,24)
 bag_head(attr_title)
 attr_title.add_theme_color_override("font_color",gold)
 var names=["Здоровье","Мана","Броня","Урон атаки","Скорость"]
 var stats_text=["%d / %d"%[ceili(world.hp),world.max_hp()],"%d / %d"%[ceili(world.mp),world.max_mp()],"%.1f"%world.armor_value(),"%.1f"%world.skill_damage(0),"%.1f м/с"%(4.+world.total_attr(4)*.2)]
 var tones=[Color("b75353"),Color("5485b5"),Color("85a794"),Color("d4a266"),Color("a9a2c2")]
 for i in names.size():
  var y=228+i*63
  inv_emblem(window,["life","mana","armor","damage","speed"][i],57,y+4,42,tones[i])
  bag_label(window,names[i],112,y-1,199,22,17)
  bag_label(window,stats_text[i],112,y+22,199,27,23).add_theme_color_override("font_color",tones[i].lightened(.38))
 bag_btn(window,"Характеристики  ›",54,555,218,37,stats,16)
 var quick_title=bag_label(window,"Быстрые слоты",53,631,264,31,22)
 bag_head(quick_title)
 quick_title.add_theme_color_override("font_color",gold)
 for i in 9:
  var x=52+(i%3)*73
  var y=676+floori(i/3.)*70
  var id=quick[i]
  var b=inv_slot(window,x,y,66,63,Color("3c5664"),use.bind(id) if not id.is_empty() else Callable())
  b.set_drag_forwarding(drag_quick.bind(i),can_quick,drop_inv_quick.bind(i))
  if not id.is_empty():
   inventory_preview(b,id,9,8,50,45)
   b.tooltip_text=items[id][0]
   bag_label(b,str(amount(id)),39,37,23,21,17)
  bag_label(b,key(i+11),4,2,27,18,14).add_theme_color_override("font_color",gold)
 var slots_title=bag_center(window,"Экипировка",851,170,298,37,25)
 bag_head(slots_title)
 slots_title.add_theme_color_override("font_color",gold)
 var gear_names=["Голова","Грудь","Руки","Ноги","Обувь","Оружие"]
 for i in gear_names.size():
  var x=870+i%2*137
  var y=228+floori(i/2.)*156
  var id=world.equipment.get(Wardrobe.SLOTS[i],"") if i<5 else world.weapon_id
  var active=not id.is_empty()
  var b=inv_slot(window,x,y,114,113,Color("647e59") if i<5 else Color("ad8651"),inspect_item.bind(id) if active else Callable())
  if active:
   inventory_preview(b,id,8,8,98,97)
   b.tooltip_text=items[id][0]+" · ПКМ: снять"
   b.gui_input.connect(right_click.bind(id))
  else:
   var mark=TextureRect.new()
   mark.texture=MenuMetal.gear_icon(i)
   mark.mouse_filter=MOUSE_FILTER_IGNORE
   put(b,mark,25,24,64,64)
  bag_center(window,gear_names[i],x,y+116,114,27,17)
 for i in Accessories.SLOTS.size():
  var x:int=870+i*137
  var y:=696
  var id:String=world.equipment.get(Accessories.SLOTS[i],"")
  var active:bool=Accessories.contains(id)
  var b=inv_slot(window,x,y,114,113,Color("ad8651"),inspect_item.bind(id) if active else Callable())
  if active:
   inventory_preview(b,id,8,8,98,97)
   b.tooltip_text=items[id][0]+" · ПКМ: снять"
   b.gui_input.connect(right_click.bind(id))
  bag_center(window,"Аксессуар %d"%(i+1),x,y+116,114,27,17)
 var pack_worn:bool=world.equipment.get(Backpack.SLOT,"")==Backpack.ID
 var pack_slot=inv_slot(window,960,849,72,72,Color("ad8651"),inspect_item.bind(Backpack.ID) if pack_worn else Callable())
 pack_slot.name="BackpackSlot"
 if pack_worn:
  inventory_preview(pack_slot,Backpack.ID,5,5,62,62)
  pack_slot.tooltip_text=Backpack.NAME+" · ПКМ: снять"
  pack_slot.gui_input.connect(right_click.bind(Backpack.ID))
 else:
  pack_slot.tooltip_text="Пусто · слот рюкзака"
 bag_center(window,"Спина",940,922,112,25,17)
 var bag=panel_at(window,1166,130,703,701)
 bag.add_theme_stylebox_override("panel",skin(Color("171411"),Color("947647")))
 var lining=put(bag,Control.new(),2,2,699,697)
 lining.mouse_filter=MOUSE_FILTER_IGNORE
 lining.draw.connect(func():
  lining.draw_texture_rect(MenuMetal.leather(),Rect2(Vector2.ZERO,lining.size),false,Color(.69,.60,.52,.78))
  lining.draw_rect(Rect2(Vector2(5,5),lining.size-Vector2(10,10)),Color("584933"),false,1.))
 bag_head(bag_label(bag,"Предметы",30,10,594,39,27))
 for i in 4:
  var b=bag_btn(bag,["Все","Снаряжение","Расходники","Ресурсы"][i],30+161*i,56,151,38,choose_filter.bind(i),17)
  if filter==i:
   b.disabled=true
   b.add_theme_color_override("font_disabled_color",pale)
 var stacks:Dictionary=world.carried_stacks()
 var list:Array=[]
 var display_order:Array=order.duplicate()
 for id in stacks:
  if id not in display_order:display_order.append(id)
 for id in display_order:
  if not stacks.has(id):continue
  if filter and (filter!=inventory_kind(id) or not items.has(id)):continue
  list.append(id)
 var scroll=put(bag,ScrollContainer.new(),33,111,660,522)
 scroll.name="BagScroll"
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
 scroll.follow_focus=true
 var bar:VScrollBar=scroll.get_v_scroll_bar()
 bar.custom_minimum_size.x=15.
 bar.add_theme_stylebox_override("scroll",skin(Color("231e18"),Color("493c2b")))
 bar.add_theme_stylebox_override("grabber",skin(Color("655238"),Color("a98b55")))
 bar.add_theme_stylebox_override("grabber_highlight",skin(Color("806743"),Color("d4b775")))
 bar.add_theme_stylebox_override("grabber_pressed",skin(Color("98794c"),Color("e2c784")))
 var rail=Control.new()
 rail.name="BagCells"
 var columns:int=world.bag_capacity.COLUMNS
 var capacity:int=world.inventory_capacity()
 var cell_count:=maxi(capacity,ceili(float(list.size())/columns)*columns)
 rail.custom_minimum_size=Vector2(636.,ceilf(float(cell_count)/columns)*106.-10.)
 scroll.add_child(rail)
 var empty_style=MenuMetal.slot(96,96,Color("64543d"),2)
 for i in cell_count:
  var x=(i%columns)*108
  var y=(i/columns)*106
  if i>=list.size():
   var empty=panel_at(rail,x,y,96,96)
   empty.add_theme_stylebox_override("panel",empty_style)
   empty.mouse_filter=MOUSE_FILTER_IGNORE
   continue
  var id=list[i]
  var known:bool=items.has(id)
  var tone=Color("657e63") if inventory_kind(id)==1 else Color("426983") if inventory_kind(id)==2 else Color("9b7450")
  var b=inv_slot(rail,x,y,96,96,tone,inspect_item.bind(id) if known else Callable())
  if not known:
   b.tooltip_text="Предмет из сохранения · "+str(id)
   bag_center(b,"?",26,17,44,55,33)
  else:
   b.tooltip_text=items[id][0]
   b.gui_input.connect(right_click.bind(id))
   b.set_drag_forwarding(drag_item.bind(id),can_item,drop_item.bind(id))
   inventory_preview(b,id,9,7,78,78)
  if stacks[id]>1:
   var count=bag_center(b,str(stacks[id]),53,67,38,22,18)
   count.add_theme_font_override("font",MENU_ACTION)
   count.add_theme_color_override("font_outline_color",Color("0c0a08"))
   count.add_theme_constant_override("outline_size",5)
 _restore_bag_scroll.call_deferred(scroll,bag_scroll_position)
 var slots_used:="Занято: %d / %d"%[stacks.size(),capacity]
 if filter:slots_used+="  ·  Показано: %d"%list.size()
 if stacks.size()>capacity:slots_used+="  ·  Переполнено"
 var used=bag_label(bag,slots_used,35,650,637,36,17)
 used.name="BagUsage"
 used.add_theme_color_override("font_color",gold)
 bag_label(window,"ЛКМ · сведения    /    ПКМ · надеть, снять или использовать",1178,986,688,44,16).add_theme_color_override("font_color",Color("c4b391"))
func inventory_preview(p,id,x,y,w,h):
 # Match the scene equipped on the character; preview renders the item only once.
 if Profiles.WEAPONS.has(id):
  preview(p,Profiles.WEAPONS[id].path,x,y,w,h,false,{},true)
  return
 var art:Texture2D=Backpack.ICON if id==Backpack.ID else (Accessories.icon(id) if Accessories.contains(id) else preload("res://Код/ИконкиПредметов.gd").get_icon(id))
 if art:
  var card=TextureRect.new()
  card.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
  card.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  card.mouse_filter=MOUSE_FILTER_IGNORE
  card.texture=art
  put(p,card,x,y,w,h)
  return
 if id not in ["book_path","book_skill"]:
  preview(p,items[id][1],x,y,w,h)
  return
 var icon=TextureRect.new()
 icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 icon.mouse_filter=MOUSE_FILTER_IGNORE
 put(p,icon,x,y,w,h)
 var color="#5e81a8" if id=="book_path" else "#8c5451"
 var img=Image.new()
 var svg='<svg width="64" height="64" xmlns="http://www.w3.org/2000/svg"><path d="M12 12 49 9 54 15 53 53 18 58 11 52Z" fill="#c4a26a" stroke="#382b27" stroke-width="3"/><path d="M13 13 48 10 51 46 16 52Z" fill="'+color+'" stroke="#b48e5a" stroke-width="3"/><path d="M27 27 33 19 39 27 33 39Z" fill="#e1bf7b"/><path d="M18 53 51 49" stroke="#f4e3b6" stroke-width="3"/></svg>'
 if img.load_svg_from_string(svg)==OK:icon.texture=ImageTexture.create_from_image(img)
func inventory_kind(id):
 return 1 if id==Backpack.ID or id in Profiles.WEAPONS or id in Wardrobe.IDS or Accessories.contains(id) else 3 if id in ["ore","herb","bone","fiber","wood","book_path","book_skill"] else 2
func _restore_bag_scroll(scroll:ScrollContainer,position:int)->void:
 if not is_instance_valid(scroll) or not scroll.is_inside_tree():return
 await get_tree().process_frame
 if not is_instance_valid(scroll) or not scroll.is_inside_tree():return
 scroll.scroll_vertical=position
 scroll.get_v_scroll_bar().value_changed.connect(_remember_bag_scroll)

func _remember_bag_scroll(position:float)->void:
 bag_scroll_position=int(position)
func drop_inv_quick(at,id,i):
 drop_quick(at,id,i)
 inventory.call_deferred()
func inv_slot(p,x,y,w,h,c,action):
 var node=btn(p,"",x,y,w,h,action)
 node.add_theme_stylebox_override("normal",MenuMetal.slot(w,h,c,0))
 node.add_theme_stylebox_override("hover",MenuMetal.slot(w,h,c,1))
 node.add_theme_stylebox_override("pressed",MenuMetal.slot(w,h,c,1))
 node.add_theme_stylebox_override("disabled",MenuMetal.slot(w,h,c,2))
 return node
func inv_emblem(p,key,x,y,w,c):
 var icon=TextureRect.new()
 icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 icon.mouse_filter=MOUSE_FILTER_IGNORE
 icon.texture=ui_stat_icon(key)
 put(p,icon,x,y,w,w)
func draw_inventory_ground(o):
 o.draw_texture_rect(MenuMetal.leather(),Rect2(Vector2.ZERO,o.size),false)
 for i in 38:
  o.draw_circle(Vector2(557,528),525.-i*11.,Color(.27,.29,.26,.044))
 for i in 9:
  o.draw_arc(Vector2(560,842),52.+i*17.,.02,PI-.02,72,Color(.53,.43,.27,.12),1.2,true)
 o.draw_set_transform(Vector2(560,856),0.,Vector2(1.,.26))
 for r in [168.,177.,239.]:
  o.draw_arc(Vector2.ZERO,r,0.,TAU,96,Color("655439"),1.8,true)
 o.draw_set_transform(Vector2.ZERO)
 o.draw_texture(MenuMetal.dais(),Vector2(335,825))
 for pad in [12.,20.]:
  o.draw_rect(Rect2(Vector2.ONE*pad,o.size-Vector2.ONE*pad*2.),Color("8582a5") if pad==12. else Color("3b3948"),false,1.)
 for side in [-1,1]:
  var x=960+side*923
  for side_y in [-1,1]:
   var y=540+side_y*505
   o.draw_polyline(PackedVector2Array([Vector2(x-side*111,y),Vector2(x,y),Vector2(x,y-side_y*53)]),Color("9b7a44"),1.4,true)
 o.draw_line(Vector2(51,107),Vector2(1869,107),Color("715a3a"),1.,true)
 o.draw_line(Vector2(51,970),Vector2(1869,970),Color("514331"),1.,true)
 o.draw_line(Vector2(839,171),Vector2(839,896),Color("494132"),1.,true)

func right_click(e,id):
 if e is InputEventMouseButton and e.pressed and e.button_index==2:use(id)
func choose_filter(i):
 filter=i
 bag_scroll_position=0
 inventory()
func inspect_item(id):
 var old=window.get_node_or_null("Info")
 if old:
  window.remove_child(old)
  old.queue_free()
 var info=panel_at(window,1166,850,703,104)
 info.name="Info"
 info.add_theme_stylebox_override("panel",MenuMetal.slot(96,96,Color("596480"),0))
 inventory_preview(info,id,8,10,64,64)
 var title=bag_label(info,items[id][0],86,7,454,34,20)
 bag_head(title)
 title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 var detail="Количество: %d"%amount(id)
 var comparison=""
 if id==Backpack.ID:
  detail="Вместимость +%d ячейки"%(Backpack.EXTRA_ROWS*world.bag_capacity.COLUMNS)
  if world.equipment.get(Backpack.SLOT,"")==id:
   var candidate:Dictionary=world.equipment.duplicate()
   candidate.erase(Backpack.SLOT)
   if not world.bag_capacity.can_change_worn(world.bag,world.bottles,world.equipment,world.weapon_id,candidate,world.weapon_id):
    comparison="Освободи ячейки, чтобы снять рюкзак."
 elif Accessories.contains(id):
  detail=Accessories.kind_name(id)+" · без бонусов"
  if Accessories.worn_slot(world.equipment,id).is_empty() and Accessories.free_slot(world.equipment).is_empty():
   comparison="Оба слота заняты. Сними один аксессуар."
 elif id=="book_path":detail="Открывает одно выбранное направление."
 elif id=="book_skill":detail="Изучает ближайший связанный узел без очков."
 if id in Profiles.WEAPONS:
  var data:Dictionary=Profiles.WEAPONS[id]
  var previous:Dictionary=Profiles.WEAPONS.get(world.weapon_id,{})
  detail="Физический урон +%.0f"%data.physical
  if data.fire>0.:detail+="  ·  Огонь +%.0f"%data.fire
  if id!=world.weapon_id and not previous.is_empty():
   comparison="К надетому: %+.1f физ.  ·  %+.1f огонь"%[data.physical-previous.get("physical",0.),data.fire-previous.get("fire",0.)]
 elif id in Wardrobe.IDS:
  var gear_index=Wardrobe.IDS.find(id)
  var worn=Wardrobe.IDS.find(world.equipment.get(Wardrobe.SLOTS[gear_index],""))
  detail="Броня +%.0f"%Wardrobe.ARMOR[gear_index]
  if worn!=gear_index:comparison="К надетому: %+.0f брони"%(Wardrobe.ARMOR[gear_index]-(0. if worn<0 else Wardrobe.ARMOR[worn]))
 bag_label(info,detail,86,42,420,26,17)
 if not comparison.is_empty():bag_label(info,comparison,86,67,420,24,16).add_theme_color_override("font_color",Color("cfbd98"))
 bag_btn(info,"×",667,6,30,30,info.queue_free,17)
 if id not in ["ore","bone","fiber","wood"]:
  var equipped=id==world.weapon_id or id in world.equipment.values()
  var gear:bool=id==Backpack.ID or id in Profiles.WEAPONS or id in Wardrobe.IDS or Accessories.contains(id)
  var action=bag_btn(info,("Снять" if equipped else "Надеть") if gear else "Дерево навыков" if id in ["book_path","book_skill"] else "Использовать",516,42,145,42,use.bind(id),17)
  action.disabled=Accessories.contains(id) and not equipped and Accessories.free_slot(world.equipment).is_empty()

var craft_recipe_index:=0
func craft_catalog()->Array:
 return Wardrobe.IDS+Profiles.WEAPON_RECIPES.keys()+[Backpack.ID]
var craft_example:=false
func crafting(show_example=false):
 open_page("I","",310,155,1300,770)
 craft_example=show_example
 window.add_theme_stylebox_override("panel",MenuMetal.slot(144,144,Color("586582"),0))
 bag_head(bag_label(window,"Создание предметов",42,20,1050,54,38))
 bag_label(window,"Снаряжение",44,75,520,36,22)
 var catalog:=craft_catalog()
 craft_recipe_index=clampi(craft_recipe_index,0,catalog.size()-1)
 var groups:=[0,Wardrobe.IDS.size(),catalog.size()-1,catalog.size()]
 var group:=2 if craft_recipe_index>=groups[2] else (1 if craft_recipe_index>=groups[1] else 0)
 var start:int=groups[group]
 var end:int=groups[group+1]
 for i in 3:
  var tab=bag_btn(window,["Доспехи","Оружие","Рюкзаки"][i],715+i*171,76,158,39,select_craft_recipe.bind(groups[i]),19)
  tab.toggle_mode=true
  tab.set_pressed_no_signal(i==group)
 var left=panel_at(window,43,123,500,532)
 left.add_theme_stylebox_override("panel",MenuMetal.slot(144,144,Color("596480"),0))
 bag_head(bag_label(left,"Рецепты",18,11,460,43,30))
 for i in range(start,end):
  var id:String=catalog[i]
  var available:bool=world.can_craft(id)
  var row=bag_btn(left,"",16,62+(i-start)*91,468,81,select_craft_recipe.bind(i))
  row.name="Recipe_%d"%i
  row.add_theme_stylebox_override("normal",MenuMetal.button(468,81,"pressed" if i==craft_recipe_index else "normal"))
  row.tooltip_text=items[id][0]
  inventory_preview(row,id,9,10,57,57)
  row.get_child(0).mouse_filter=MOUSE_FILTER_IGNORE
  bag_head(bag_label(row,items[id][0],77,8,355,36,24))
  var recipe_status=bag_label(row,"Можно создать" if available else ("Нет места в сумке" if world.has_craft_materials(id) else "Не хватает материалов"),77,44,355,24,18)
  recipe_status.add_theme_color_override("font_color",Color("cbe4ae") if available else Color("efbcaa"))
  if i==craft_recipe_index:
   var marker=put(row,ColorRect.new(),447,15,4,50)
   marker.color=gold
   marker.mouse_filter=MOUSE_FILTER_IGNORE
 var index:=craft_recipe_index
 var id:String=catalog[index]
 var ready:bool=world.can_craft(id)
 var right=panel_at(window,563,123,694,610)
 right.add_theme_stylebox_override("panel",MenuMetal.slot(144,144,Color("596480"),0))
 bag_head(bag_label(right,items[id][0],24,13,637,54,36))
 var preview_box=panel_at(right,25,78,196,186)
 preview_box.add_theme_stylebox_override("panel",MenuMetal.slot(96,96,Color("64543d"),0))
 inventory_preview(preview_box,id,18,13,160,160)
 bag_label(right,"Основной эффект",249,110,396,32,20).add_theme_color_override("font_color",gold)
 var effect:="Вместимость +%d ячейки"%(Backpack.EXTRA_ROWS*world.bag_capacity.COLUMNS) if id==Backpack.ID else ("Физический урон +%.0f"%Profiles.WEAPONS[id].physical if group==1 else "Броня +%.0f"%Wardrobe.ARMOR[index])
 bag_head(bag_label(right,effect,249,146,396,51,30))
 if craft_example and id==world.story.STARTER_RECIPE:
  var example=bag_label(right,"На дощечке: два мелких стежка, третий через край. Сначала скрути волокно.",249,194,396,78,20)
  example.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 bag_head(bag_label(right,"Материалы",24,287,625,46,29))
 bag_center(right,"Есть",440,331,92,28,18).add_theme_color_override("font_color",gold)
 bag_center(right,"Нужно",541,331,115,28,18).add_theme_color_override("font_color",gold)
 var shown:=0
 var cost:Dictionary=world.craft_cost(id)
 for resource in ["wood","fiber","ore"]:
  var need:int=cost.get(resource,0)
  if need<=0:continue
  var have:int=world.bag.get(resource,0)
  var material=panel_at(right,24,367+shown*54,645,47)
  material.add_theme_stylebox_override("panel",MenuMetal.slot(96,96,Color("596480"),0))
  inventory_preview(material,resource,9,6,36,36)
  bag_label(material,{"wood":"Заготовки","fiber":"Волокно","ore":"Руда"}[resource],60,7,320,31,20)
  bag_center(material,str(have),416,7,92,31,22).add_theme_color_override("font_color",Color("f5c2ac") if have<need else pale)
  bag_center(material,str(need),517,7,115,31,22)
  shown+=1
 var note=bag_label(right,"Материалы будут списаны при создании." if ready else "Не хватает материалов. Сверь значения «Есть» и «Нужно».",24,479,647,33,18)
 note.add_theme_color_override("font_color",pale if ready else Color("efbcaa"))
 var create_button=bag_btn(right,"Создать",420,529,249,55,craft_selected.bind(id),23)
 create_button.disabled=not ready
 bag_btn(window,"В инвентарь",43,679,252,54,inventory,20)
func select_craft_recipe(index:int):
 if index==craft_recipe_index:return
 craft_recipe_index=index
 crafting(craft_example)
func craft_selected(id:String):
 if world.craft_item(id):crafting(craft_example)
const ATTR_ORDER=[0,2,1,4,3,5]
const ATTR_NAMES=["Сила","Ловкость","Интеллект","Выносливость","Скорость","Удача"]
const ATTR_HINTS=["+1 физического урона","+0,5 физического урона · +0,5 п. п. крита","+2 огненного урона · +6 к запасу маны","+10 к запасу здоровья · +1,5 брони","+0,2 м/с к скорости ходьбы и бега","+0,25 п. п. к шансу критического удара"]
const ATTR_TONES=["c88c61","8eae84","8c9fd0","b66e6d","81b5b4","d1b571"]
func stats():
 draft=[0,0,0,0,0,0]
 stats_view()
func stats_used()->int:
 var n:=0
 for value in draft:n+=value
 return n
func stats_view():
 close()
 mode="K"
 window=panel_at(self,365,86,1190,907)
 window.add_theme_stylebox_override("panel",MenuMetal.slot(1190,907,Color("8582a5"),0))
 var stone=put(window,Control.new(),2,2,1186,903)
 stone.mouse_filter=MOUSE_FILTER_IGNORE
 stone.draw.connect(func():
  stone.draw_texture_rect(preload("res://Ресурсы игры/Интерфейс/Камень_дерева.webp"),Rect2(Vector2.ZERO,stone.size),false)
  stone.draw_rect(Rect2(Vector2(8,8),stone.size-Vector2(16,16)),Color("57536c"),false,1.))
 var h=bag_label(window,"Характеристики",43,29,505,54,38)
 h.add_theme_font_override("font",MENU_SERIF)
 h.add_theme_color_override("font_color",pale)
 bag_label(window,"Уровень %d   ·   Каждый новый уровень даёт 3 очка"%world.level,46,87,640,31,20)
 var available:int=world.points-stats_used()
 var points_card=panel_at(window,805,83,337,48)
 points_card.add_theme_stylebox_override("panel",MenuMetal.slot(337,48,Color("8582a5"),0))
 bag_label(points_card,"Свободные очки: %d"%available,14,1,307,27,20).add_theme_color_override("font_color",gold)
 bag_label(points_card,"Распределено: %d"%stats_used(),14,23,307,23,15).add_theme_color_override("font_color",Color("bedd9d") if stats_used()>0 else pale)
 menu_close(window,1190,close,43,31,48)
 bag_label(window,"ПАРАМЕТР",119,138,354,31,17).add_theme_color_override("font_color",gold)
 bag_center(window,"СЕЙЧАС",683,138,110,31,17).add_theme_color_override("font_color",gold)
 bag_center(window,"ПОСЛЕ",801,138,110,31,17).add_theme_color_override("font_color",gold)
 for k in ATTR_ORDER.size():
  var i:int=ATTR_ORDER[k]
  var y:=178+k*82
  var tone:=Color(ATTR_TONES[i])
  var row=panel_at(window,43,y,1102,74)
  row.mouse_filter=MOUSE_FILTER_IGNORE
  row.add_theme_stylebox_override("panel",MenuMetal.slot(1102,74,tone,0))
  inv_emblem(row,UI_STAT_ICON_ORDER[i],16,9,56,tone)
  var stat_heading=bag_label(row,ATTR_NAMES[i],82,4,244,36,26)
  bag_head(stat_heading)
  stat_heading.add_theme_color_override("font_color",pale)
  bag_label(row,ATTR_HINTS[i],82,39,556,28,18).add_theme_color_override("font_color",tone.lightened(.20))
  bag_center(row,str(world.total_attr(i)),640,10,110,54,26)
  bag_center(row,"→",747,10,22,54,20).add_theme_color_override("font_color",gold)
  bag_center(row,str(world.total_attr(i)+draft[i]),758,10,110,54,26).add_theme_color_override("font_color",Color("bedd9d") if draft[i]>0 else pale)
  if draft[i]>0:
   var delta=panel_at(row,869,22,44,28)
   delta.mouse_filter=MOUSE_FILTER_IGNORE
   delta.add_theme_stylebox_override("panel",skin(Color("263021"),Color("758451")))
   bag_center(delta,"+"+str(draft[i]),0,0,44,28,17).add_theme_color_override("font_color",Color("cbe4ae"))
  bag_btn(row,"+",961,13,82,48,inc.bind(i,1),28).disabled=available<=0
 var summary=panel_at(window,43,683,1102,124)
 summary.add_theme_stylebox_override("panel",MenuMetal.slot(1102,124,Color("8582a5"),0))
 bag_label(summary,"ИТОГ ПОСЛЕ РАСПРЕДЕЛЕНИЯ",20,5,490,30,17).add_theme_color_override("font_color",gold)
 var cards=[
  ["Здоровье",world.max_hp(),world.max_hp(draft[3]),"%d"],
  ["Мана",world.max_mp(),world.max_mp(draft[2]),"%d"],
  ["Броня",world.armor_value(),world.armor_value(draft[3]),"%.1f"],
  ["Урон атаки",world.skill_damage(0),world.skill_damage(0,draft),"%.1f"],
  ["Крит",world.attack_stats(0).crit*100.,world.attack_stats(0,draft).crit*100.,"%.2f%%"],
  ["Скорость",world.walking_speed(),world.walking_speed(draft[4]),"%.1f"]]
 for i in cards.size():
  var card:Array=cards[i]
  var x:=14+i*181
  if i>0:
   var line=put(summary,ColorRect.new(),x,41,1,67)
   line.color=Color("574734")
   line.mouse_filter=MOUSE_FILTER_IGNORE
  bag_center(summary,card[0],x,40,181,29,17).add_theme_color_override("font_color",gold)
  var before:String=card[3]%card[1]
  var after:String=card[3]%card[2]
  bag_center(summary,before+" → "+after if after!=before else before,x,71,181,35,24).add_theme_color_override("font_color",Color("bedd9d") if after!=before else pale)
 var allocated:=stats_used()
 var note:="Очки не потрачены. Изменения можно сбросить." if allocated>0 else "Выбери характеристики кнопками +."
 if world.points==0:note="Нет свободных очков. Получи новый уровень."
 bag_label(window,note,46,837,495,38,17)
 bag_btn(window,"Сбросить",552,831,168,53,reset_stats_draft,21).disabled=allocated==0
 bag_btn(window,"Отмена",735,831,175,53,close,21)
 bag_btn(window,"Применить",925,831,220,53,commit,22).disabled=allocated==0
func reset_stats_draft():
 if mode!="K" or stats_used()==0:return
 draft=[0,0,0,0,0,0]
 stats_view()
func inc(i,v):
 if mode!="K" or i<0 or i>=draft.size():return
 if draft[i]+v>=0 and (v<0 or stats_used()<world.points):draft[i]+=v
 stats_view()
func commit():
 if mode=="K" and world.apply_attributes(draft):
  draft=[0,0,0,0,0,0]
  stats_view()
func add_vital_pair(p):
 for i in 2:
  var orb=preload("res://Код/Сфера.gd").new()
  orb.world=world
  orb.mana=i==1
  put(p,orb,601 if i==0 else 1167,912,150,156)
func icon_at(p,x,y,w):
 var icon=TextureRect.new()
 icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 icon.mouse_filter=MOUSE_FILTER_IGNORE
 return put(p,icon,x,y,w,w)
func tree_panel(p,x,y,w,h):
 var o=panel_at(p,x,y,w,h)
 o.add_theme_stylebox_override("panel",MenuMetal.slot(96,96,Color("8582a5"),0))
 return o

func add_tree_skillbar(p):
 var rail=tree_panel(p,755,970,410,84)
 rail.mouse_filter=MOUSE_FILTER_IGNORE
 for i in 6:
  var tile=tree_panel(rail,13+64*i,13,58,58)
  tile.mouse_filter=MOUSE_FILTER_IGNORE
  var icon=icon_at(tile,6,6,46)
  icon.texture=slot_icon(assign[i])
  bag_label(tile,key(i+5),4,0,50,16,14)
 add_vital_pair(p)

var skill_board
var skill_card
var skill_counter
var draft_catalog:Dictionary={}
var book_counter
var selected_sector=-1
var tree_viewport:Viewport
var tree_previous_disable_3d:=false
func restore_world_view()->void:
 if is_instance_valid(tree_viewport):tree_viewport.disable_3d=tree_previous_disable_3d
 tree_viewport=null

func tree():
 close()
 mode="Tab"
 # The skill tree has a fully opaque RGB backdrop. Don't submit hidden terrain and shadows.
 tree_viewport=get_viewport()
 tree_previous_disable_3d=tree_viewport.disable_3d
 tree_viewport.disable_3d=true
 window=put(self,Control.new(),0,0,1920,1080)
 skill_board=put(window,preload("res://Код/КартаНавыков.gd").new(),0,0,1920,1080)
 skill_board.world=world
 skill_board.pick.connect(choose_skill)
 skill_board.pick_sector.connect(choose_sector)
 var banner=tree_panel(window,639,20,642,113)
 banner.mouse_filter=MOUSE_FILTER_IGNORE
 var title=bag_label(window,"ДРЕВО НАВЫКОВ",0,29,1920,60,46)
 title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 title.add_theme_font_override("font",MENU_SERIF)
 var sub=bag_label(window,Profiles.NAMES[Profiles.index(world.class_id)]+"  ·  УРОВЕНЬ "+str(world.level)+"  ·  1 000 УЗЛОВ / "+str(preload("res://Код/Ветви.gd").LIVE_COUNT)+" РАБОЧИХ",0,100,1920,30,18)
 sub.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 bag_btn(window,"Закрыть  ×",1720,43,161,46,close)
 skill_counter=bag_label(window,"",1513,103,350,34,22)
 skill_counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 skill_counter.add_theme_color_override("font_color",Color("e9be72"))
 book_counter=bag_label(window,"",1418,141,445,29,17)
 book_counter.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var legend=tree_panel(window,36,47,247,143)
 bag_head(bag_label(legend,"ОБОЗНАЧЕНИЯ",20,10,210,29,18))
 for i in 3:
  var swatch=put(legend,Control.new(),18,41+29*i,29,27)
  swatch.mouse_filter=MOUSE_FILTER_IGNORE
  swatch.draw.connect(skill_board.legend_badge.bind(swatch,i))
  bag_label(legend,["Пассивный навык","Активное умение","Стык направлений"][i],55,39+29*i,175,29,18)
 bag_btn(window,"Обзор",1635,927,94,40,overview_tree,17)
 bag_btn(window,"−",1739,927,43,40,skill_board.center_zoom.bind(.86))
 bag_btn(window,"+",1789,927,43,40,skill_board.center_zoom.bind(1.16))
 bag_btn(window,"⌂",1839,927,43,40,skill_board.reset)
 var hint=bag_label(window,"ЛКМ · выбрать   /   Перетяни · осмотреть   /   Колесо · приблизить   /   "+key(0)+" · закрыть",30,1020,560,36,14)
 hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 add_tree_skillbar(window)
 selected=-1
 selected_sector=-1
 skill_card=null
 update_tree_card()
func overview_tree():
 selected=-1
 selected_sector=-1
 skill_board.overview()
 update_tree_card()
func choose_skill(i):
 skill_board.focused_requirement=-1
 selected_sector=-1
 selected=i
 update_tree_card()
func choose_sector(i:int):
 skill_board.focused_requirement=-1
 selected=-1
 selected_sector=i
 update_tree_card()
func open_selected_sector():
 if world.unlock_sector(selected_sector):update_tree_card()
func learn(with_book:=false):
 if world.learn_skill(selected,with_book):
  skill_board.glow_new_skill(selected)
  update_tree_card()
func update_tree_card():
 skill_counter.text="ОЧКИ НАВЫКОВ   "+str(world.skill_points)
 book_counter.text="Книги:  путь %d   ·   навык %d"%[world.bag.get("book_path",0),world.bag.get("book_skill",0)]
 skill_board.selected=selected
 skill_board.refresh_graph()
 var previous=skill_card
 skill_card=null
 if is_instance_valid(previous):
  if previous.get_parent()==window:window.remove_child(previous)
  if not previous.is_queued_for_deletion():previous.queue_free()
 var branches=preload("res://Код/Ветви.gd")
 if selected_sector>=0:
  var card=tree_panel(window,1539,280,343,424)
  skill_card=card
  var opened:bool=selected_sector in world.sectors
  bag_label(card,"НАПРАВЛЕНИЕ ИСТОКА",20,10,307,31,16).add_theme_color_override("font_color",gold)
  var card_title=bag_label(card,branches.SECTORS[selected_sector],20,47,307,39,30)
  bag_head(card_title)
  var msg="Открыто. Можно изучать связанные узлы." if opened else "Закрыто. Книга пути открывает это направление. Очки навыков не тратятся."
  bag_label(card,msg,20,110,298,114,19).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  if not opened:bag_btn(card,"Открыть книгой",20,349,303,49,open_selected_sector).disabled=not world.can_open_sector(selected_sector)
  return
 if selected<0:return
 var node_data=branches.NODE[selected]
 if branches.HYBRIDS.has(selected):
  render_hybrid(branches.HYBRIDS[selected],branches)
  return
 var future=not branches.is_live(selected) and not world.learned_skill(selected)
 if future:
  render_draft_node(node_data,branches)
  return
 var name=Profiles.SKILL[selected] if selected<6 else ("Закрытый узел" if future else node_data[3])
 var expanded_name:String=branches.expanded_name(selected)
 if not expanded_name.is_empty():name=expanded_name
 if selected==Air.PATH:name=name.trim_prefix("Воздух · ")
 var passive=selected>=6 or selected==2
 skill_card=tree_panel(window,1539,280,343,424)
 var card=skill_card
 bag_label(card,("БУДУЩЕЕ РАСШИРЕНИЕ" if future else "ПАССИВНЫЙ НАВЫК" if passive else "АКТИВНОЕ УМЕНИЕ"),20,10,307,31,16).add_theme_color_override("font_color",gold)
 var card_title=bag_label(card,name,20,47,234,39,25)
 card_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 bag_head(card_title)
 if selected==82:
  # Fit this canonical long title without replacing the approved font or moving the badge.
  var title_face:Font=card_title.get_theme_font("font")
  for title_size in range(25,18,-1):
   if title_face.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1.,title_size).x<=card_title.size.x:
    card_title.add_theme_font_size_override("font_size",title_size)
    break
 add_catalog_badge(card,selected,274,42)
 bag_label(card,branches.SECTORS[node_data[5]]+" · "+branches.ring_name(node_data[4]),20,82,307,27,15).add_theme_color_override("font_color",Color("ac987d"))
 var description="Ветка видна на карте, но сюда пока нельзя вложить очки." if future else Profiles.DESCRIPTION[selected] if selected<6 else "+%d%s · %s"%[branches.bonus(selected),"%" if node_data[2]==8 else "",branches.STATS[node_data[2]]]
 if not future and selected==0 and world.weapon_id=="spear":
  description="Обычный выпад копьём. Нажми ПКМ по цели."
 var expanded_description:String=branches.expanded_detail(selected)
 if not expanded_description.is_empty():description=expanded_description
 var spell_id:int=world.spell_for_node(selected)
 if spell_id>=0:description+="\nОткрывает: "+slot_name(spell_id)+"."
 var intro=bag_label(card,description,20,118,301,78,19)
 intro.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 if future:return
 var details="Изучено" if world.learned_skill(selected) else (
  "Сначала открой направление" if not node_data[5] in world.sectors else
  ("Цена: 1 очко или книга" if world.can_reach_skill(selected) else "Сначала изучи связанный узел"))
 var requirement:String=branches.expanded_requirement(selected)
 if not requirement.is_empty():details+="\n"+requirement
 if selected==0 and world.weapon_id=="spear":
  details+="\nУрон до защиты: %.1f\nДальность: %.2f м · откат: %.2f с\nЗапас: %.1f · цена выпада: %.0f"%[world.skill_damage(0),world.ranged_weapon.reach(),world.ranged_weapon.weapon_cooldown("spear"),100.-world.fatigue,world.ranged_weapon.spear_cost()]
 elif selected in [0,1]:
  details+="\nУрон до защиты: %.1f\nМана: %.2f    Откат: %.2f с"%[world.skill_damage(selected),world.skill_mana_cost(selected),world.skill_cooldown(selected)]
 elif selected==2 and not world.learned_skill(0):details+="\nСначала изучи «Удар»."
 elif not passive:details+="\nМана: %.2f    Откат: %.2f с"%[world.skill_mana_cost(selected),world.skill_cooldown(selected)]
 if selected==Water.WATER_PATH:
  details+="\nМана: %s · дальность: %s м\nОткат: %s с · урон: %.0f\n−%.0f%% на %s с. Боссов не замедляет."%[decimal_ru(world.water.cost(world),2),decimal_ru(world.water.reach(world),2),decimal_ru(Water.RECOVERY,2),Water.BASE_DAMAGE,Water.SLOW*100.,decimal_ru(Water.SPAN,1)]
 if selected==Air.PATH:
  details+="\n%d маны · %d м · откат %d с\nТолчок %s м, без урона.\nНе действует на боссов."%[Air.COST,Air.REACH,Air.RECOVERY,decimal_ru(Air.DISTANCE,1)]
 var details_label=bag_label(card,details,20,205,306,103 if selected==Air.PATH else 95,17)
 details_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 if not world.learned_skill(selected):
  bag_btn(card,"За очко",20,349,142,49,learn).disabled=not world.can_learn(selected)
  bag_btn(card,"Книгой",177,349,146,49,learn.bind(true)).disabled=not world.can_read_skill(selected)
 elif spell_id>=0 and world.can_assign_skill(spell_id):
  var offered:bool=assign.has(-1) or assign.has(spell_id)
  bag_label(card,"Назначить на свободную клавишу" if offered else "Освободи слот для умения",20,313,300,32,16)
  for i in assign.size():
   var button=bag_btn(card,key(i+5),20+i*51,355,47,42,bind_slot.bind(i))
   button.disabled=assign[i]>=0 and assign[i]!=spell_id
 elif not passive:
  bag_label(card,"Назначить на клавишу",20,305,300,32,16)
  for i in 6:bag_btn(card,key(i+5),20+i*51,355,47,42,bind_slot.bind(i))

func add_catalog_badge(card,id:int,x:float,y:float):
 var icon=put(card,Control.new(),x,y,54,54)
 icon.mouse_filter=MOUSE_FILTER_IGNORE
 icon.draw.connect(skill_board.card_badge.bind(icon,id))

func render_draft_node(data,branches):
 if draft_catalog.is_empty() and FileAccess.file_exists("res://Код/ПроектУзлов.json"):
  var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://Код/ПроектУзлов.json"))
  if parsed is Dictionary:draft_catalog=parsed
 var row:Dictionary=draft_catalog.get(str(selected),{})
 var card=tree_panel(window,1461,215,421,535)
 skill_card=card
 bag_label(card,"ПРОЕКТ · ЕЩЁ НЕЛЬЗЯ ИЗУЧИТЬ",18,10,394,30,16).add_theme_color_override("font_color",gold)
 var card_title=bag_label(card,row.get("title",data[3]),18,46,322,44,25)
 card_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 bag_head(card_title)
 add_catalog_badge(card,selected,350,44)
 bag_label(card,branches.SECTORS[data[5]]+" · "+branches.ring_name(data[4]),18,93,387,34,17)
 bag_label(card,row.get("effect","Эффект уточняется."),18,137,383,82,20).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 bag_label(card,row.get("condition",""),18,226,383,96,18).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 bag_label(card,row.get("cap",""),18,329,383,73,17).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 if row.has("level"):bag_label(card,"Планируемый уровень: "+str(int(row.level)),18,430,383,45,17)
 if branches.TERMINAL_WAYS.has(selected):
  var line:Array=branches.TERMINAL_WAYS[selected]
  bag_label(card,"Конец ветки · %d узлов от развилки"%(line.size()-1),18,481,383,40,17).add_theme_color_override("font_color",Color("96cbe1"))
func render_hybrid(data,branches):
 var card=tree_panel(window,1461,188,421,681)
 skill_card=card
 var planned=not branches.is_live(selected)
 var n:int=data.sectors.size()
 var caption="СТЫК "+["","","ДВУХ","ТРЁХ","ЧЕТЫРЁХ"][n]+" НАПРАВЛЕНИЙ"
 bag_label(card,caption,19,12,296,28,16).add_theme_color_override("font_color",gold)
 var back=bag_btn(card,"К стыку",316,9,86,30,skill_board.focus_node.bind(selected,false),14)
 back.tooltip_text="Показать выбранный стык на дереве"
 var card_title=bag_label(card,data.name,19,44,327,39,26)
 card_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 bag_head(card_title)
 add_catalog_badge(card,selected,351,40)
 var intro=bag_label(card,data.effect,19,87,387,154,17)
 intro.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var status_a="Уровень героя: %d / %d"%[world.level,data.level]
 if planned:status_a="Запланировано · "+status_a
 bag_label(card,status_a,19,247,387,34,16).add_theme_color_override("font_color",gold)
 var ranks:Array=data.get("ranks",[])
 for i in n:
  var c:int=data.sectors[i]
  var anchor:int=data.anchors[i]
  var required:int=ranks[i] if i<ranks.size() else data.get("count",1)
  var actual:int=world.branch_rank(c)
  var rank="%d/%d"%[actual,required]
  var name=Profiles.SKILL[anchor] if anchor<6 else branches.NODE[anchor][3]
  var met:bool=world.tree_route().has(anchor) and actual>=required and c in world.sectors
  var state="✓" if met else "○"
  var heading=bag_label(card,state+"  "+branches.SECTORS[c]+" · "+rank,19,292+60*i,387,25,17)
  heading.add_theme_color_override("font_color",Color("a4c391") if met else Color("d3b88a"))
  var prereq=bag_label(card,"Нужен узел: "+name,41,317+60*i,270,25,15)
  prereq.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  var jump=bag_btn(card,"К узлу",320,314+60*i,82,30,skill_board.focus_node.bind(anchor),13)
  jump.tooltip_text="Показать узел «"+name+"» на дереве"
 var y=293+60*n
 for id in data.get("requires",[]):
  var present:bool=world.learned_skill(id)
  var prereq_name:String=branches.HYBRIDS[id].name
  bag_label(card,("✓  " if present else "○  ")+"Стык: "+prereq_name,19,y,292,24,16).text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  var jump=bag_btn(card,"К узлу",320,y-1,82,24,skill_board.focus_node.bind(id),13)
  jump.tooltip_text="Показать стык «"+prereq_name+"» на дереве"
  y+=25
 if planned:return
 if world.learned_skill(selected):
  bag_label(card,"Изучено",19,596,387,40,22)
  return
 bag_btn(card,"Очки: "+str(world.skill_cost(selected)),19,609,183,45,learn).disabled=not world.can_learn(selected)
 bag_btn(card,"Книгой",221,609,181,45,learn.bind(true)).disabled=not world.can_read_skill(selected)

func bind_slot(i):
 var spell_id:int=world.spell_for_node(selected)
 var id:int=spell_id if spell_id>=0 else selected
 if i<0 or i>=assign.size() or not world.can_assign_skill(id):return
 if spell_id>=0 and assign[i]>=0 and assign[i]!=id:return
 var j=assign.find(id)
 if j>=0:assign[j]=assign[i]
 assign[i]=id
 update_slots()
 world.save_session()
 close()
func canvas(p,x,y,w,h,small):
 var o=put(p,Control.new(),x,y,w,h)
 o.clip_contents=true
 o.draw.connect(draw_map.bind(o,small))
 o.gui_input.connect(map_input.bind(small))
 return o
const MAP_FOG=Color("131620")
const MAP_HERO=Color("eae8fa")
const MAP_PIN=Color("ffc66d")
func big_map():
 open_page("M","",180,94,1560,892)
 window.add_theme_stylebox_override("panel",MenuMetal.slot(144,144,Color("586582"),0))
 bag_head(bag_label(window,("Карта подземелья · " if world.crypt else "Карта мира · ")+world.location_title(),35,14,1105,47,34))
 map=canvas(window,32,70,1160,748,false)
 var legend=panel_at(window,1212,70,309,748)
 legend.add_theme_stylebox_override("panel",MenuMetal.slot(96,96,Color("596480"),0))
 legend.mouse_filter=MOUSE_FILTER_IGNORE
 bag_head(bag_label(legend,"Условные знаки",23,14,266,48,25))
 var symbols=put(legend,Control.new(),24,74,40,180)
 symbols.mouse_filter=MOUSE_FILTER_IGNORE
 symbols.draw.connect(func():
  map_symbol(symbols,Vector2(12,14),0)
  map_symbol(symbols,Vector2(12,56),1)
  symbols.draw_rect(Rect2(3,89,18,18),Color("8a8961"))
  symbols.draw_rect(Rect2(3,131,18,18),MAP_FOG)
  symbols.draw_rect(Rect2(3,131,18,18),Color("595f73"),false,1.))
 for row in [["Вы здесь",73],["Ваша метка",115],["Разведано",157],["Не исследовано",199]]:
  bag_label(legend,row[0],59,row[1],226,32,21)
 bag_head(bag_label(legend,"Управление",23,296,260,43,25))
 for row in [["Колесо: масштаб",350],["ПКМ: сдвиг карты",388],["ЛКМ: поставить метку",426]]:
  bag_label(legend,row[0],23,row[1],269,33,19)
 bag_label(window,"Разведанная местность остаётся на карте",38,828,1100,31,18)

 var chapter:String=world.story.stage()
 if chapter=="ACT_I_DONE" and not world.crypt:
  bag_btn(window,"Журнал находок",1214,827,308,46,bridge_facts,24)
 elif chapter in ["M01","M02","M03","M04","M05","M06"] and world.story.can_record:
  bag_btn(window,"Журнал находок",1214,827,308,46,first_act_facts,24)

func first_act_facts():
 var story=world.story
 var chapter:String=story.stage()
 if not story.can_record or chapter not in ["M01","M02","M03","M04","M05","M06"]:return
 var hint: String
 match chapter:
  "M01":
   if story.has_fact(story.SHADOW_REPULSED):hint="Иди по тропе к Глухоброду."
   elif story.has_fact(story.GATE_SEEN):hint="Вернись к ясеню по той же тропе."
   else:hint="Спустись по тропе к тени."
  "M02":hint="Найди алтарь Эйны за входом."
  "M03":
   hint="Следы ведут к Волчьей кромке." if story.has_fact(story.BARN_CLUE) else "Осмотри доску у амбара у западного тракта."
  "M04":hint="Сделай капюшон следопыта из волокна."
  "M05":
   hint="Войди через найденный вход в склеп." if story.has_fact(story.CRYPT_SEEN) else "Найди вход в склеп."
  "M06":
   if not world.crypt or world.mine.floor_id!=0:hint="Вернись к найденному входу в склеп."
   elif story.has_fact(story.CRYPT_BOSS):hint="Осмотри плиту."
   elif story.has_fact(story.CRYPT_GATE):hint="Продолжай путь за открытыми вратами."
   elif story.stored_seals().size()==1:hint="Активируй вторую печать."
   else:hint="Активируй обе печати."

 var facts:Array[String]=[]
 for item in [[story.SHADOW_REPULSED,"Тень у ясеня отогнана."],[story.GATE_SEEN,"Ворота Глухоброда найдены."],
  [story.SAFE_REST_KNOWN,"Алтарь Эйны найден."],[story.BARN_CLUE,"Доска у амбара осмотрена."],
  [story.BARN_THREAT,"Угроза у амбара устранена."],[story.BARN_REPORTED,"О волках сообщено Торвену."],
  [story.FIRST_CRAFT,"Капюшон изготовлен."]]:
  if story.has_fact(item[0]):facts.append(item[1])
 if chapter in ["M05","M06"] and story.has_fact(story.CRYPT_SEEN):facts.append("Вход в склеп найден.")
 if chapter=="M06":
  if not story.stored_seals().is_empty():facts.append("Печати активированы: %d / 2."%story.stored_seals().size())
  if story.has_fact(story.CRYPT_GATE):facts.append("Врата открыты.")
  if story.has_fact(story.CRYPT_BOSS):facts.append("Ратник побеждён.")
 open_pause_page("act_one_facts","Журнал находок",590,340,740,400)
 menu_label(window,"Сейчас",38,71,650,32,21).add_theme_color_override("font_color",gold)
 menu_label(window,hint,38,103,660,43,29)
 if not facts.is_empty():
  menu_label(window,"Что уже известно",38,171,650,31,21).add_theme_color_override("font_color",gold)
  for i in mini(3,facts.size()):
   menu_label(window,facts[facts.size()-1-i],38,207+i*34,650,32,24)
 menu_button(window,"К карте",38,319,222,50,big_map,24)

func bridge_facts():
 if world.crypt or world.story.stage()!="ACT_I_DONE":return
 open_pause_page("act_two_facts","Журнал находок",590,340,740,400)
 var clue=world.east_cart
 var known:Dictionary=clue.state if int(clue.state.get("version",0))<=clue.VERSION else {}
 var reported:int=int(known.get(clue.TORVEN_REPORTED,0))
 var found:=0
 for fact in [[clue.CLUE,clue.TORVEN_CARGO,"Груз на месте"],
  [clue.TRACK_CLUE,clue.TORVEN_TRACKS,"Следы пошли к реке"],
  ["river_wagoner_heard",clue.TORVEN_WAGONER,"Возчик рассказал о телеге"]]:
  if not bool(known.get(String(fact[0]),false)):continue
  var y:=114+found*54
  menu_label(window,fact[2],38,y,396,45,28)
  var told:=bool(reported&int(fact[1]))
  var status_label:Label=menu_label(window,"Сообщено Торвену" if told else "Не сообщено",448,y,250,45,23)
  status_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
  status_label.add_theme_color_override("font_color",gold if told else Color("c4b8a4"))
  found+=1
 if not found:menu_label(window,"Находок пока нет.",38,114,650,46,28)
 menu_button(window,"К карте",38,319,222,50,big_map,24)

func map_symbol(o,at:Vector2,kind:int,rotation:=0.):
 if kind==0:
  var corners=PackedVector2Array([Vector2(0,10),Vector2(-7,-6),Vector2(0,-3),Vector2(7,-6),Vector2(0,10)])
  for i in corners.size():corners[i]=at+corners[i].rotated(rotation)
  o.draw_colored_polygon(corners,MAP_HERO)
  o.draw_polyline(corners,Color("171121"),2.5,true)
 else:
  var diamond=PackedVector2Array([at+Vector2(0,-8),at+Vector2(7,0),at+Vector2(0,8),at+Vector2(-7,0),at+Vector2(0,-8)])
  o.draw_colored_polygon(diamond,MAP_PIN)
  o.draw_polyline(diamond,Color("321f11"),2.,true)
  o.draw_circle(at,2.,Color("3e2914"),true,-1.,true)

func map_input(e,small):
 if e is InputEventMouseMotion and not small and e.button_mask&2:pan+=e.relative
 if not e is InputEventMouseButton or not e.pressed:return
 if e.button_index==2 and small:turn=not turn
 if e.button_index==1:
  if small:big_map()
  else:
   var dest=(e.position-map.size*.5-pan)/zoom+Vector2(world.hero.position.x,world.hero.position.z)
   if known(dest):mark=null if mark!=null and mark.distance_to(dest)<4 else dest
 if e.button_index in [4,5]:
  if small:zoom=3.4 if e.button_index==4 and zoom>=2.04 else (1.275 if e.button_index==5 and zoom<=2.04 else 2.04)
  else:zoom=clampf(zoom*(1.3 if e.button_index==4 else .77),.6,8.)
func known(q):
 for pt in seen.get(world.map_area_key(),{}):
  if q.distance_squared_to(Vector2(pt))<225:return true
 return false
func draw_map(o,small):
 var pos=Vector2(world.hero.position.x,world.hero.position.z)
 var center=o.size*.5+(Vector2.ZERO if small else pan)
 var angle=world.hero.rotation.y+PI if turn and small else 0.
 o.draw_rect(Rect2(Vector2.ZERO,o.size),MAP_FOG)
 if not small:
  for x in range(32,int(o.size.x),48):o.draw_line(Vector2(x,0),Vector2(x,o.size.y),Color("1c2231"))
  for y in range(32,int(o.size.y),48):o.draw_line(Vector2(0,y),Vector2(o.size.x,y),Color("1c2231"))
 o.draw_set_transform(center,angle,Vector2.ONE*zoom)
 if world.crypt:
  for k in remembered:
   var q=Vector2(k)
   if small and q.distance_squared_to(pos)>12000:continue
   o.draw_rect(Rect2(q-pos,Vector2.ONE),Color("b89c70") if world.terrain.sight(Vector3(k.x,0,k.y)) else Color("534e46"))
 else:
  for k in atlas:
   if small and Vector2(k).distance_squared_to(pos)>15000:continue
   var t=atlas[k]
   o.draw_texture_rect_region(t[0],Rect2(Vector2(k)-pos,Vector2.ONE*4.05),Rect2(t[1],Vector2.ONE*16))
 o.draw_set_transform(Vector2.ZERO)
 if mark!=null and known(mark):
  var direction=Vector2(mark)-pos
  if small:direction=direction.limit_length(77./zoom)
  map_symbol(o,center+direction.rotated(angle)*zoom,1)
 map_symbol(o,center,0,angle-world.hero.rotation.y)
 var north=o.size*.5+Vector2(0,-o.size.y*(.36 if small else .43)).rotated(angle)
 o.draw_circle(north,11.,Color("191b29"),true,-1.,true)
 o.draw_arc(north,11.,0,TAU,24,Color("8b8298"),1.1,true)
 o.draw_string(MENU_ACTION,north+Vector2(-4,5),"С",HORIZONTAL_ALIGNMENT_LEFT,-1,15,MAP_HERO)
 var rim=Rect2(Vector2(4,4),o.size-Vector2(8,8))
 o.draw_rect(rim,Color("272939"),false,7.)
 o.draw_rect(rim,Color("8f879f"),false,1.5)
 o.draw_rect(rim.grow(-5.),Color("484753"),false,1.)
 for x in [9.,o.size.x-9.]:
  for y in [9.,o.size.y-9.]:
   o.draw_circle(Vector2(x,y),2.2,Color("a79cac"),true,-1.,true)

func update_survey(pt:Vector2i,stamp:int)->void:
 if world.crypt:
  if previous_cell.distance_to(pt)>1:survey(pt)
  return
 var hero_pos:=Vector2(world.hero.position.x,world.hero.position.z)
 if not survey_last_motion_position.is_finite() or survey_last_motion_position.distance_squared_to(hero_pos)>.0004:
  survey_idle_since=stamp
  survey_last_motion_position=hero_pos
 if survey_last_queue.distance_to(pt)>4:
  survey_last_queue=pt
  var xy:=Vector2i(floori(pt.x/4.)*4,floori(pt.y/4.)*4)
  # Seen cells are recorded immediately. Photos are lower priority and wait for an idle player.
  if not atlas.has(xy) or survey_pending.is_empty():
   survey_pending[xy]=true
   if survey_pending.size()>SURVEY_PENDING_LIMIT:survey_pending.erase(survey_pending.keys()[0])
 if taking or stamp<survey_not_before:return
 if mode!="M" and (mode!="" or stamp-survey_idle_since<SURVEY_IDLE_MS or world.hero.velocity.length_squared()>.08):return
 var queued:=survey_pending.keys()
 queued.reverse()
 for xy in queued:
  survey_pending.erase(xy)
  if not world.terrain.active.has(world.terrain.index(Vector3(xy.x,0.,xy.y))):continue
  # Capturing a newer overlapping square may already have covered older pending cells.
  if atlas.has(xy) and xy!=queued[0]:continue
  survey_not_before=stamp+SURVEY_SPACING_MS
  survey(xy)
  break

func survey(pt):
 previous_cell=pt
 if world.crypt:
  if world.terrain.rays.size():
   for tile in world.terrain.tiles:
    if world.terrain.sight(Vector3(tile.x,0,tile.y)):remembered[tile]=true
  return
 if taking:return
 taking=true
 for mob in world.enemies:
  for mesh in mob.find_children("*","MeshInstance3D",true,false):mesh.layers=2
 var base=Vector2i(floori(pt.x/4.)*4,floori(pt.y/4.)*4)
 top.position=Vector3(base.x,45,base.y)
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 survey_post_draw=finish_survey.bind(base)
 RenderingServer.frame_post_draw.connect(survey_post_draw,CONNECT_ONE_SHOT)

func finish_survey(base:Vector2i)->void:
 survey_post_draw=Callable()
 if mode!="M" and (mode!="" or world.hero.velocity.length_squared()>.08):
  survey_pending[base]=true
  taking=false
  return
 var photo:Image=view.get_texture().get_image()
 if photo==null or photo.is_empty():
  taking=false
  return
 var texture:=ImageTexture.create_from_image(photo)
 for x in range(-4,4):
  for y in range(-4,4):
   var d=Vector2i(x*4,y*4)
   if Vector2(d).distance_to(Vector2(-2,-2))<16:atlas[base+d]=[texture,Vector2(d)*4+Vector2(128,128)]
 taking=false
func _draw():
 if aim:
  draw_arc(get_local_mouse_position(),22,0,TAU,32,Color("79bccf") if aim_id==Water.ID else Air.RETICLE if aim_id==Air.ID else gold,2)
 if until>Time.get_ticks_msec():
  var pt=world.cam.unproject_position(destination)
  var tint=[Color("73da97"),Color("e15144"),gold,Color("d63a30")][signal_kind]
  draw_arc(pt,16,0,TAU,30,tint,3)
  draw_string(ThemeDB.fallback_font,pt+Vector2(-7,7),["","⚔","E","×"][signal_kind],0,-1,20,tint)
 if world.target_has_health(world.target):
  var r=Rect2(840,74,240,10)
  draw_rect(r,ink)
  r.size.x*=clampf(world.target.get_meta("hp")/world.target.get_meta("max_hp",60.),0.,1.)
  draw_rect(r,Color("b54137"))
 if danger!=null:
  draw_arc(world.cam.unproject_position(danger),76,0,TAU,48,Color("f84d34"),6)
