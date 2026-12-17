extends Control
const Wardrobe=preload("res://Код/Гардероб.gd")
const Profiles=preload("res://Код/Профили.gd")
const gold=Color("c9a768")
const ink=Color("10161b")
const pale=Color("f1e6cf")
func put(parent,o,x,y,w,h):
 parent.add_child(o)
 o.position=Vector2(x,y)
 o.size=Vector2(w,h)
 return o
func skin(bg,edge):
 var s=StyleBoxFlat.new()
 s.bg_color=bg
 s.border_color=edge
 s.set_border_width_all(1)
 s.set_corner_radius_all(5)
 return s
func panel_at(p,x,y,w,h):
 var o=put(p,Panel.new(),x,y,w,h)
 o.add_theme_stylebox_override("panel",skin(Color("10161bf5"),Color("806543")))
 return o
func label(p,s,x,y,w,h,sz=18):
 var o=put(p,Label.new(),x,y,w,h)
 o.text=s
 o.mouse_filter=MOUSE_FILTER_IGNORE
 o.add_theme_font_size_override("font_size",sz)
 o.add_theme_color_override("font_color",pale)
 o.add_theme_constant_override("outline_size",3)
 return o
func btn(p,s,x,y,w,h,fn,sz=20):
 var o=put(p,Button.new(),x,y,w,h)
 o.text=s
 o.focus_mode=FOCUS_NONE
 o.add_theme_font_size_override("font_size",sz)
 o.add_theme_color_override("font_color",pale)
 for key in ["normal","hover","pressed","disabled","focus"]:
  var tone={"normal":"192129","hover":"35414a","pressed":"634b31","disabled":"12181d","focus":"192129"}
  o.add_theme_stylebox_override(key,skin(Color(tone[key]),Color("806543") if key in ["normal","disabled"] else gold))
 if fn.is_valid():o.pressed.connect(fn)
 else:o.disabled=true
 return o
# Menu-family helpers reuse the inventory's actual chosen #2 / #8 resources.
const MenuMetal=preload("res://Код/СумкаТема.gd")
const MENU_SERIF=preload("res://Ресурсы игры/Интерфейс/AshValleySerif-Semibold.ttf")
const MENU_BODY=preload("res://Ресурсы игры/Интерфейс/Jost_400Regular.ttf")
const MENU_ACTION=preload("res://Ресурсы игры/Интерфейс/Jost_700Bold.ttf")
static var menu_popup_theme:Theme
# Stable meanings across screens; resolved to the approved, shared artwork.
const UI_STAT_ICON_ORDER=["strength","agility","intellect","endurance","speed","luck"]
const UI_STAT_ART="res://Ресурсы игры/Интерфейс/Знаки/"
static var ui_stat_icons:Dictionary={}
static func ui_stat_icon(key:String)->Texture2D:
 if not ui_stat_icons.has(key):
  var asset=("kp_"+key) if key in UI_STAT_ICON_ORDER else key
  ui_stat_icons[key]=load(UI_STAT_ART+asset+".svg")
 return ui_stat_icons[key]
func menu_panel(p,x,y,w,h):
 var o=panel_at(p,x,y,w,h)
 o.add_theme_stylebox_override("panel",MenuMetal.slot(96,96,Color("8582a5"),0))
 return o
func menu_label(p,s,x,y,w,h,sz=18,heading=false):
 var o=label(p,s,x,y,w,h,sz)
 o.add_theme_font_override("font",MENU_SERIF if heading else MENU_BODY)
 return o
func menu_chrome(o,w:int,h:int):
 for state in ["normal","hover","pressed","disabled","focus"]:
  o.add_theme_stylebox_override(state,MenuMetal.button(w,h,state))
 o.add_theme_font_override("font",MENU_ACTION)
 o.add_theme_color_override("font_color",Color("edddba"))
 o.add_theme_color_override("font_hover_color",Color("fff1cb"))
 o.add_theme_color_override("font_pressed_color",Color("ffe7af"))
 return o
func menu_button(p,s,x,y,w,h,fn,sz=20):
 return menu_chrome(btn(p,s,x,y,w,h,fn,sz),w,h)
func menu_close(p,panel_width:int,fn,inset_x:=18,inset_y:=18,side:=42,tip:="Закрыть"):
 var cross=menu_button(p,"×",panel_width-inset_x-side,inset_y,side,side,fn,25)
 # Preserve the shared frame texture; compact text padding prevents min-height growth.
 for state in ["normal","hover","pressed","disabled","focus"]:
  var compact:StyleBox=cross.get_theme_stylebox(state).duplicate()
  compact.set_content_margin(SIDE_TOP,2.)
  compact.set_content_margin(SIDE_BOTTOM,2.)
  cross.add_theme_stylebox_override(state,compact)
 cross.size=Vector2(side,side)
 cross.tooltip_text=tip
 return cross
func menu_popups()->Theme:
 if menu_popup_theme!=null:return menu_popup_theme
 var theme=Theme.new()
 var panel=MenuMetal.slot(96,96,Color("8582a5"),0)
 theme.default_font=MENU_BODY
 theme.default_font_size=19
 theme.set_font("title_font","Window",MENU_SERIF)
 theme.set_stylebox("embedded_border","Window",panel)
 theme.set_stylebox("embedded_unfocused_border","Window",panel)
 theme.set_stylebox("panel","AcceptDialog",panel)
 theme.set_stylebox("panel","PopupMenu",panel)
 theme.set_stylebox("hover","PopupMenu",MenuMetal.button(220,32,"hover"))
 theme.set_color("font_color","PopupMenu",pale)
 theme.set_color("font_hover_color","PopupMenu",Color("fff1cb"))
 theme.set_constant("v_separation","PopupMenu",8)
 menu_popup_theme=theme
 return theme
func menu_option(p,x,y,w,h):
 var o=put(p,OptionButton.new(),x,y,w,h)
 menu_chrome(o,w,h)
 o.add_theme_font_size_override("font_size",19)
 o.get_popup().theme=menu_popups()
 return o
func menu_text_field(p,x,y,w,h):
 var o=put(p,LineEdit.new(),x,y,w,h)
 o.add_theme_stylebox_override("normal",MenuMetal.button(w,h,"pressed"))
 o.add_theme_stylebox_override("focus",MenuMetal.button(w,h,"focus"))
 o.add_theme_font_override("font",MENU_BODY)
 o.add_theme_font_size_override("font_size",23)
 o.add_theme_color_override("font_color",pale)
 o.add_theme_color_override("font_placeholder_color",Color("c0b5a3"))
 return o
func menu_dialog(o):
 o.theme=menu_popups()
 menu_chrome(o.get_ok_button(),190,41)
 if o is ConfirmationDialog:menu_chrome(o.get_cancel_button(),150,41)
 return o

func clear(o):
 for n in o.get_children():
  o.remove_child(n)
  n.queue_free()
func preview(parent,path,x,y,w,h,character=false,look:Dictionary={},weapon_preview=false):
 var con=put(parent,SubViewportContainer.new(),x,y,w,h)
 var v=SubViewport.new()
 v.own_world_3d=true
 v.transparent_bg=true
 v.size=Vector2i(w,h) if character else Vector2i(128,128)
 con.stretch=true
 con.add_child(v)
 v.render_target_update_mode=SubViewport.UPDATE_ALWAYS if character else SubViewport.UPDATE_ONCE
 var root=Node3D.new()
 v.add_child(root)
 var model=load("res://Ресурсы игры/"+path).instantiate()
 root.add_child(model)
 var bounds=AABB()
 var initialized=false
 for m in model.find_children("*","MeshInstance3D",true,false):
  var part=m.global_transform*m.get_aabb()
  bounds=bounds.merge(part) if initialized else part
  initialized=true
 var center=bounds.get_center()
 var radius=maxf(.01,bounds.size.length())
 if character:
  center=Vector3(0,.94,0)
  radius=2.15
  style_hero(model,"Female" in path,look)
  var id:String=look.get("preview_weapon","")
  if Profiles.WEAPONS.has(id):
   var arm=model.find_children("*","Skeleton3D",true,false)[0]
   var grip=BoneAttachment3D.new()
   arm.add_child(grip)
   var equip:Dictionary=Profiles.WEAPONS[id]
   grip.bone_name=equip.get("hand","hand_r")
   var weapon=load("res://Ресурсы игры/"+equip.path).instantiate()
   grip.add_child(weapon)
   weapon.rotation=equip.get("angles",Vector3(-PI/2,0,0))
   weapon.scale=Vector3.ONE*equip.scale
  var pl=model.find_children("*","AnimationPlayer",true,false)[0]
  pl.get_animation("Idle").loop_mode=Animation.LOOP_LINEAR
  pl.play("Idle")
 if not character and "Ranger_Arms_Bracer" in path:
  center.x=bounds.position.x+bounds.size.x*.07
  radius=.32
 var cam=Camera3D.new()
 v.add_child(cam)
 cam.current=true
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=radius
 cam.position=center+Vector3(.32,.08,1.3)*radius if character else center+Vector3(.9,.65,1.3)*radius
 if weapon_preview:
  # View the widest face of the actual mesh without altering its materials.
  var face=Vector3.RIGHT if bounds.size.x<bounds.size.z else Vector3.BACK
  cam.position=center+(face+Vector3.UP*.10+face.cross(Vector3.UP)*.16)*radius*1.65
  cam.size=radius*.94
 cam.look_at(center)
 if weapon_preview:cam.rotate_object_local(Vector3.BACK,deg_to_rad(30.))
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-42,30,0)
 v.add_child(light)
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color.WHITE
 env.ambient_light_energy=.74 if weapon_preview and "Sword_Bronze" in path else .55
 cam.environment=env
 if not character:
  var bounce=DirectionalLight3D.new()
  bounce.light_color=Color("f1e4ce")
  bounce.light_energy=.45
  bounce.rotation_degrees=Vector3(-24,135,0)
  v.add_child(bounce)
  if weapon_preview:
   bounce.global_transform=cam.global_transform
   bounce.light_color=Color("fff1d2")
   bounce.light_energy=3.0 if "Sword_Bronze" in path else .30
 if character:
  con.gui_input.connect(func(e):
   if e is InputEventMouseMotion and e.button_mask&1:root.rotate_y(e.relative.x*.012))
 else:
  if "Potion_" in path:
   for m in model.find_children("*","MeshInstance3D",true,false):
    var mat=StandardMaterial3D.new()
    mat.albedo_color=Color("df2925") if "Potion_1" in path else Color("2468ef")
    mat.roughness=.25
    m.material_override=mat
  v.render_target_update_mode=SubViewport.UPDATE_ONCE
  con.mouse_filter=MOUSE_FILTER_IGNORE
 return model

static func tint(model,kind:String,color:Color):
 if color==Color.WHITE:return
 for mesh in model.find_children("*","MeshInstance3D",true,false):
  for i in mesh.mesh.get_surface_count():
   var mat=mesh.get_active_material(i)
   if not mat is StandardMaterial3D or (not kind.is_empty() and not kind in mat.resource_name.to_lower()):continue
   var copy=mat.duplicate() as StandardMaterial3D
   copy.albedo_color=color
   mesh.set_surface_override_material(i,copy)

static func style_hero(model,female:bool,look:Dictionary={}):
 var sk=model.find_children("*","Skeleton3D",true,false)[0]
 var idx=sk.find_bone("Head")
 if idx>=0:
  var face=clampi(int(look.get("face",0)),0,2)
  sk.set_bone_pose_scale(idx,[Vector3.ONE,Vector3(1.11,.96,1.04),Vector3(.91,1.045,.95)][face])
 tint(model,"superhero",Profiles.SKIN_COLORS[clampi(int(look.get("skin",0)),0,3)])
 tint(model,"eyes",Profiles.EYE_COLORS[clampi(int(look.get("eyes",0)),0,3)])
 var style=hair(model,female,look)
 Wardrobe.apply(model,female,look.get("equipped",{}),look.get("clothes",{}))
 return style

static func hair(model,female:bool,look:Dictionary={}):
 var choice=clampi(int(look.get("hair",0)),0,3)
 if choice==3:return null
 var sk=model.find_children("*","Skeleton3D",true,false)[0]
 var a=BoneAttachment3D.new()
 a.name="ГардеробВолос"
 sk.add_child(a)
 a.bone_name="Head"
 var file="Hair_Buns" if choice==2 or (choice==0 and female) else "Hair_SimpleParted"
 var h=load("res://Ресурсы игры/Долина/"+file+".gltf").instantiate()
 a.add_child(h)
 h.transform=sk.get_bone_global_rest(sk.find_bone("Head")).affine_inverse()*h.transform
 tint(h,"",Profiles.HAIR_COLORS[clampi(int(look.get("hair_color",0)),0,4)])
 return h
