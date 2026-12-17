extends Control
signal pick(id:int)
signal pick_sector(id:int)
const Branches=preload("res://Код/Ветви.gd")
const Profiles=preload("res://Код/Профили.gd")
const Serif=preload("res://Код/Оформление.gd").MENU_SERIF
const Body=preload("res://Код/Оформление.gd").MENU_BODY
const SymbolSerif=preload("res://Ресурсы игры/Интерфейс/DejaVuSerif.ttf")
const SLATE=preload("res://Ресурсы игры/Интерфейс/Камень_дерева.webp")
const INACTIVE=Color("4e4537")
const BRASS=Color("ac844b")
const LIT=Color("f8ce78")
const BONE=Color("e9dbc0")
const ZONES=[Color("8ca9df"),Color("96af81"),Color("dcac5c"),Color("a999dc"),Color("49b1ad"),Color("d37b63")]
const ORIGIN=Vector2(960,540)
var world
var selected=-1
var focused_requirement: int=-1
var hovered=-1
var sector=-1
var over_sector=-1
const ZOOM_DEFAULT=1.
const FAR=.25
var shift=Vector2.ZERO
var zoom=1.
var grab=false
var travel=0.
var drag_button=0
var frame_layer:Control
# The canvas keeps its draw commands while the zoomed-out board slides.
# Only the fixed frame and mouse hit area stay attached to the screen.
const OVERVIEW_PAN_BUFFER:=160.
var graph_layer:Control
var graph_shift:=Vector2.ZERO
var graph_zoom:=0.
var drawing_graph:=false
static var graph_edges:Array[Vector2i]=[]
var draw_route:Dictionary={}
var draw_ready:Dictionary={}
var draw_ranks:Array[int]=[-1,-1,-1,-1,-1,-1]
const THREAD_GOLD=Color("eab665")
const THREAD_HOT=Color("ffe1a0")
const LIGHT_TINT=Color(1.,.66,.25)
static var halo_strip: ImageTexture
static var halo_rim: ImageTexture
static var halo_spark: ImageTexture
static var tree_mist: ImageTexture
var fog_layer: Control
var fog_dissolve_id: int=-1
const FOG_TINT=Color("040508")
var light_layer: Control
var pulse_light: Control
var light_edges: Array[PackedVector2Array]=[]
var light_nodes: Array[int]=[]
var pulse_layer: Control
var pulse_tween: Tween
var pulse_id: int=-1
var pulse_edges: Array[PackedVector2Array]=[]
var pulse_progress: float=0.
var hover_layer: Control
var hover_tween: Tween
var hover_strength: float=0.
var hover_name: String=""
var hover_description: String=""
var draft_labels: Dictionary={}
var draft_labels_loaded: bool=false
func _ready():
 mouse_filter=MOUSE_FILTER_STOP
 _build_light_textures()
 _build_tree_mist()
 frame_layer=Control.new()
 frame_layer.mouse_filter=MOUSE_FILTER_IGNORE
 frame_layer.show_behind_parent=true
 frame_layer.draw.connect(frame_art)
 add_child(frame_layer)
 resized.connect(frame_layer.queue_redraw)
 graph_layer=Control.new()
 graph_layer.mouse_filter=MOUSE_FILTER_IGNORE
 graph_layer.draw.connect(_draw_graph)
 add_child(graph_layer)
 resized.connect(refresh_graph)
 fog_layer=Control.new()
 fog_layer.mouse_filter=MOUSE_FILTER_IGNORE
 fog_layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 fog_layer.draw.connect(_draw_dispersing_mist)
 add_child(fog_layer)
 var additive:=CanvasItemMaterial.new()
 additive.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
 light_layer=_light_canvas(additive,_draw_static_light)
 pulse_light=_light_canvas(additive,_draw_moving_light)
 pulse_layer=Control.new()
 pulse_layer.mouse_filter=MOUSE_FILTER_IGNORE
 pulse_layer.draw.connect(_draw_pulse)
 add_child(pulse_layer)
 hover_layer=Control.new()
 hover_layer.mouse_filter=MOUSE_FILTER_IGNORE
 hover_layer.draw.connect(_draw_hover)
 add_child(hover_layer)
 visibility_changed.connect(_on_glow_visibility)
 _build_graph_edges()
 mouse_exited.connect(_clear_tree_hover)
func glow_new_skill(id:int):
 if not is_visible_in_tree() or not Branches.NODE.has(id):return
 if pulse_tween!=null:pulse_tween.kill()
 pulse_id=id
 fog_dissolve_id=id if Branches.NODE[id][4]>=3 else -1
 pulse_progress=0.
 pulse_edges.clear()
 refresh_graph()
 pulse_tween=create_tween()
 pulse_tween.tween_method(_advance_glow,0.,1.,.78)
 pulse_tween.tween_callback(_clear_glow)

func _on_glow_visibility():
 if is_visible_in_tree():return
 if pulse_tween!=null:pulse_tween.kill()
 _clear_glow()
 _clear_tree_hover()

func _clear_glow():
 pulse_id=-1
 fog_dissolve_id=-1
 fog_layer.queue_redraw()
 pulse_edges.clear()
 pulse_layer.queue_redraw()
 pulse_light.queue_redraw()
 refresh_graph()

func _advance_glow(value:float):
 pulse_progress=value
 if fog_dissolve_id>=0:fog_layer.queue_redraw()
 pulse_layer.queue_redraw()
 pulse_light.queue_redraw()

func _offset_thread(points:PackedVector2Array,delta:Vector2)->PackedVector2Array:
 var result:=PackedVector2Array()
 for point in points:result.append(point+delta)
 return result

func _light_canvas(material_value:CanvasItemMaterial,paint:Callable)->Control:
 var layer:=Control.new()
 layer.mouse_filter=MOUSE_FILTER_IGNORE
 layer.material=material_value
 layer.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 layer.draw.connect(paint)
 add_child(layer)
 return layer

func _build_light_textures():
 if halo_strip!=null:return
 # Local Gaussian falloff; no screen copy, HDR or fullscreen blur in Compatibility.
 var strip:=Image.create_empty(2,128,false,Image.FORMAT_RGBA8)
 for y in 128:
  var x:=absf(float(y)/127.*2.-1.)
  var value:=exp(-5.3*x*x)*(1.-smoothstep(.72,1.,x))
  for col in 2:strip.set_pixel(col,y,Color(1.,1.,1.,value))
 halo_strip=ImageTexture.create_from_image(strip)
 var rim:=Image.create_empty(96,96,false,Image.FORMAT_RGBA8)
 var spark:=Image.create_empty(48,48,false,Image.FORMAT_RGBA8)
 for y in 96:
  for x in 96:
   var d:=Vector2(x-47.5,y-47.5).length()/47.5
   var delta:=(d-.62)/.19
   var value:=exp(-delta*delta)*(1.-smoothstep(.83,1.,d))*smoothstep(.42,.59,d)
   rim.set_pixel(x,y,Color(1.,1.,1.,value))
 for y in 48:
  for x in 48:
   var d:=Vector2(x-23.5,y-23.5).length()/23.5
   var value:=exp(-4.3*d*d)*(1.-smoothstep(.74,1.,d))
   spark.set_pixel(x,y,Color(1.,1.,1.,value))
 halo_rim=ImageTexture.create_from_image(rim)
 halo_spark=ImageTexture.create_from_image(spark)

func _build_tree_mist():
 if tree_mist!=null:return
 var noise:=FastNoiseLite.new()
 noise.seed=1719
 noise.frequency=.051
 var img:=Image.create_empty(96,64,false,Image.FORMAT_RGBA8)
 for y in 64:
  for x in 96:
   var p:=Vector2((x-47.5)/47.5,(y-31.5)/31.5)
   var shape:=p.length()
   var fade:=1.-smoothstep(.10,.99,shape)
   var grain:=.93+noise.get_noise_2d(float(x),float(y))*.53
   img.set_pixel(x,y,Color(1.,1.,1.,clampf(fade*grain,0.,1.)))
 tree_mist=ImageTexture.create_from_image(img)

func _tree_fog_strength(id:int,learned:bool)->float:
 var depth:int=Branches.NODE[id][4]
 if learned or depth<3:return 0.
 # Reachable nodes retain a trace, so the final release remains visible on purchase.
 if available_node(id):return .21
 return lerpf(.54,.72,clampf(float(depth-3)/7.,0.,1.))

func _fog_paint(canvas:CanvasItem,p:Vector2,r:float,strength:float,phase:float=0.):
 var reach:=Vector2(r*2.35+15.*zoom,r*1.78+10.*zoom)*(1.+phase*.28)
 canvas.draw_texture_rect(tree_mist,Rect2(p-reach,reach*2.),false,Color(FOG_TINT,strength))

func _draw_far_mist():
 # Draw on the stone before graph geometry so connections, locks and names stay legible.
 for id:int in Branches.NODE:
  if Branches.NODE[id][4]<3:continue
  var p:=pos(id)
  if not is_in_view(p):continue
  var strength:=_tree_fog_strength(id,world.learned_skill(id))
  if strength<=0.:continue
  _fog_paint(graph_layer,p,radius(id),strength*(.63 if zoom<=.35 else 1.))

func _draw_dispersing_mist():
 if fog_dissolve_id<0 or not is_in_view(pos(fog_dissolve_id)):return
 var progress:=smoothstep(.04,.91,pulse_progress)
 var center:=pos(fog_dissolve_id)
 var r:=radius(fog_dissolve_id)
 var drift:Vector2=Vector2(.94,-.35)*(r+14.*zoom)*progress
 var opacity:=(1.-progress)*(.55 if zoom<=.35 else 1.)
 # Part away in two thin wisps. The layer is below the golden light and above the stone.
 _fog_paint(fog_layer,center-drift,r*.86,.20*opacity,progress)
 _fog_paint(fog_layer,center+drift,r*.82,.18*opacity,progress)

func _ribbon(canvas:CanvasItem,points:PackedVector2Array,strength:float,clipped_tip:=false):
 if points.size()<2:return
 var half_width:=clampf(35.*zoom,6.,50.)
 var colors:=PackedColorArray([Color(LIGHT_TINT,strength)])
 var uv:=PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
 var previous:=Vector2.ZERO
 # Round the illuminated ends too: a square-cut bloom reads as a painted bar.
 var start_uv:=PackedVector2Array([Vector2(0,0),Vector2(.5,0),Vector2(.5,1),Vector2(0,1)])
 var end_uv:=PackedVector2Array([Vector2(.5,0),Vector2(1,0),Vector2(1,1),Vector2(.5,1)])
 for i in range(1,points.size()):
  var normal:=(points[i]-points[i-1]).normalized().orthogonal()
  if normal==Vector2.ZERO:continue
  var tangent:=-normal.orthogonal()
  if i==1:
   previous=normal*half_width
   var start:=points[0]
   var cap:=start-tangent*half_width*.42
   canvas.draw_polygon(PackedVector2Array([cap+previous,start+previous,start-previous,cap-previous]),colors,start_uv,halo_spark)
  var next:=normal*half_width
  if i+1<points.size():
   var following:=(points[i+1]-points[i]).normalized().orthogonal()
   var bisector:=(normal+following).normalized()
   if bisector!=Vector2.ZERO:next=bisector*half_width/maxf(.75,bisector.dot(normal))
  var strip:=PackedVector2Array([points[i-1]+previous,points[i]+next,points[i]-next,points[i-1]-previous])
  # A pulse can clip the last segment so short that the wide joins cross.
  # Keep the tip cap and the rest of the glow; only omit the untriangulable strip.
  if not clipped_tip or i!=points.size()-1 or not Geometry2D.triangulate_polygon(strip).is_empty():
   canvas.draw_polygon(strip,colors,uv,halo_strip)
  if i==points.size()-1:
   var tip:=points[i]
   var cap:=tip+tangent*half_width*.42
   canvas.draw_polygon(PackedVector2Array([tip+next,cap+next,cap-next,tip-next]),colors,end_uv,halo_spark)
  previous=next

func _light_stamp(canvas:CanvasItem,texture:Texture2D,center:Vector2,r:float,strength:float):
 canvas.draw_texture_rect(texture,Rect2(center-Vector2.ONE*r,Vector2.ONE*(2.*r)),false,Color(LIGHT_TINT,strength))

func _draw_static_light():
 for points in light_edges:_ribbon(light_layer,points,.55)
 for id in light_nodes:
  var r:=radius(id)
  # Transparent center: the glow catches the metal, not the skill illustration.
  _light_stamp(light_layer,halo_rim,pos(id)+graph_shift-shift,(r+2.*zoom)/.62,.49)

func _gold_thread(canvas:CanvasItem,points:PackedVector2Array,strength:float):
 if points.size()<2:return
 canvas.draw_polyline(points,Color(THREAD_GOLD,strength),maxf(.85,2.2*zoom),true)
 if zoom>.55:
  canvas.draw_polyline(_offset_thread(points,Vector2(0,-.32*zoom)),Color(THREAD_HOT,.69*strength),maxf(.75,.85*zoom),true)

func _light_prefix(points:PackedVector2Array,amount:float)->PackedVector2Array:
 var length:=0.
 for i in range(1,points.size()):length+=points[i-1].distance_to(points[i])
 var stop:=length*amount
 var lit:=PackedVector2Array([points[0]])
 for i in range(1,points.size()):
  var d:=points[i-1].distance_to(points[i])
  if d>=stop:
   lit.append(points[i-1].lerp(points[i],clampf(stop/maxf(d,.001),0.,1.)))
   break
  lit.append(points[i])
  stop-=d
 return lit

func _draw_moving_light():
 if pulse_id<0 or pulse_edges.is_empty():return
 var travel:=smoothstep(0.,.78,pulse_progress)
 var head:=sin(PI*smoothstep(0.,.85,pulse_progress))
 for points in pulse_edges:
  var lit:=_light_prefix(points,travel)
  _ribbon(pulse_light,lit,.55,true)
  if head>0.:
   _light_stamp(pulse_light,halo_spark,lit[-1],clampf(26.*zoom,5.,43.),.85*head)
 var arrival:=sin(PI*smoothstep(.57,1.,pulse_progress))
 if arrival>0.:
  _light_stamp(pulse_light,halo_rim,pos(pulse_id),(radius(pulse_id)+2.*zoom)/.62,.68*arrival)

func _draw_pulse():
 if pulse_id<0 or pulse_edges.is_empty():return
 var travel:=smoothstep(0.,.78,pulse_progress)
 for points in pulse_edges:
  var lit:=_light_prefix(points,travel)
  if travel>.005:_gold_thread(pulse_layer,lit,1.)
  if pulse_progress<.85 and travel>.005:
   var head:float=sin(PI*smoothstep(0.,.85,pulse_progress))
   pulse_layer.draw_circle(lit[-1],maxf(.95,1.8*zoom),Color(1.,.91,.66,.85*head),true,-1.,true)
 var arrival:=sin(PI*smoothstep(.57,1.,pulse_progress))
 if arrival>0.:
  var p:=pos(pulse_id)
  var r:=radius(pulse_id)
  pulse_layer.draw_arc(p,r+1.4*zoom,0.,TAU,32,Color(1.,.88,.59,.65*arrival),maxf(.8,2.25*zoom),true)

func _clear_tree_hover():
 if hovered<0 and over_sector<0 and hover_name.is_empty():return
 hovered=-1
 over_sector=-1
 hover_name=""
 hover_description=""
 if hover_tween!=null:hover_tween.kill()
 hover_layer.queue_redraw()
 refresh_graph()

func _hover_title(id:int)->String:
 if id<6:return Profiles.SKILL[id]
 var expanded:=Branches.expanded_name(id)
 if not expanded.is_empty():return expanded
 if Branches.HYBRIDS.has(id) or Branches.is_live(id):return Branches.NODE[id][3]
 if not draft_labels_loaded:
  draft_labels_loaded=true
  var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://Код/ПроектУзлов.json"))
  if parsed is Dictionary:draft_labels=parsed
 var row:Dictionary=draft_labels.get(str(id),{})
 return row.get("title",Branches.NODE[id][3])

func _hover_description(id:int)->String:
 if id<0 or not Branches.NODE.has(id):return ""
 if Branches.HYBRIDS.has(id):return str(Branches.HYBRIDS[id].effect)
 if id<6:
  if id==0 and world.weapon_id=="spear":return "Обычный выпад копьём. Нажми ПКМ по цели."
  return Profiles.DESCRIPTION[id]
 var detail:=Branches.expanded_detail(id)
 if not detail.is_empty():return detail
 if not Branches.is_live(id):return "Проект · пока нельзя изучить"
 var stat:int=Branches.NODE[id][2]
 return "+%d%s · %s"%[Branches.bonus(id),"%" if stat==8 else "",Branches.STATS[stat]]

func _change_tree_hover():
 if hover_tween!=null:hover_tween.kill()
 hover_name=Branches.SECTORS[over_sector] if over_sector>=0 else _hover_title(hovered) if hovered>=0 else ""
 hover_description=_hover_description(hovered) if over_sector<0 else ""
 hover_strength=0.
 hover_layer.queue_redraw()
 if hover_name.is_empty():return
 hover_tween=create_tween()
 hover_tween.tween_method(_advance_hover,0.,1.,.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _advance_hover(value:float):
 hover_strength=value
 hover_layer.queue_redraw()

func _draw_hover():
 if hover_name.is_empty():return
 var on_origin:bool=over_sector>=0
 var p:=pos(-1 if on_origin else hovered)
 if not Rect2(Vector2.ZERO,size).has_point(p):return
 var r:float=68.*zoom if on_origin else radius(hovered)+(3.*zoom if Branches.HYBRIDS.has(hovered) else 0.)
 if not on_origin and hover_strength>0.:
  var aura:float=r+lerpf(7.5,3.8,hover_strength)*zoom
  hover_layer.draw_arc(p,aura,0.,TAU,32,Color(1.,.65,.29,.2*hover_strength),maxf(1.15,3.8*zoom),true)
  hover_layer.draw_arc(p,aura-1.6*zoom,0.,TAU,32,Color(1.,.85,.56,.58*hover_strength),maxf(.95,1.35*zoom),true)
 const TITLE_SIZE:=25
 var shown:=hover_name
 const MAX_WIDTH:=520.
 while Serif.get_string_size(shown,HORIZONTAL_ALIGNMENT_LEFT,-1,TITLE_SIZE).x>MAX_WIDTH:
  shown=shown.left(shown.length()-2)+"…"
 const BODY_SIZE:=18
 var detail:=hover_description.replace("\n"," ")
 while Body.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,BODY_SIZE).x>MAX_WIDTH:
  detail=detail.left(detail.length()-2)+"…"
 var w:=maxf(Serif.get_string_size(shown,HORIZONTAL_ALIGNMENT_LEFT,-1,TITLE_SIZE).x,Body.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,BODY_SIZE).x)+32.
 var right:=1408. if selected>=0 or sector>=0 else size.x-34.
 var left:=clampf(p.x-w*.5,36.,right-w)
 var h:=36. if detail.is_empty() else 60.
 var y:=p.y-r-h-13.
 if y<197.:y=p.y+r+16.
 var plate:=Rect2(Vector2(left,clampf(y,197.,914.-h)),Vector2(w,h))
 hover_layer.draw_rect(Rect2(plate.position+Vector2(2,3),plate.size),Color(.015,.011,.01,.77))
 hover_layer.draw_rect(plate,Color("221c19"))
 hover_layer.draw_rect(plate,Color("9b7347"),false,1.2)
 hover_layer.draw_string(Serif,plate.position+Vector2(16,26),shown,HORIZONTAL_ALIGNMENT_LEFT,-1,TITLE_SIZE,BONE)
 if not detail.is_empty():hover_layer.draw_string(Body,plate.position+Vector2(16,49),detail,HORIZONTAL_ALIGNMENT_LEFT,-1,BODY_SIZE,Color("c7b698"))

func pos(id:int)->Vector2:
 return ORIGIN+(graph_shift if drawing_graph else shift)+(Vector2.ZERO if id<0 else Branches.NODE[id][0])*zoom
func radius(id:int)->float:
 return (29. if id<6 else 25. if Branches.HYBRIDS.has(id) else 19. if Branches.NODE[id][6] else 10.)*zoom
func focus_node(id:int, requirement:=true):
 if not Branches.NODE.has(id):return
 focused_requirement=id if requirement else -1
 zoom=clampf(zoom,.9,1.35)
 # Keep the target outside the right-hand card, header and HUD.
 shift=Vector2(790.,520.)-ORIGIN-Branches.NODE[id][0]*zoom
 sector=-1
 refresh_graph()
func reset():
 focused_requirement=-1
 zoom=ZOOM_DEFAULT
 shift=Vector2.ZERO
 sector=-1
 refresh_graph()
func overview():
 focused_requirement=-1
 zoom=FAR
 # Reserve the title at the top and the fixed combat HUD at the bottom.
 shift=Vector2(0,-22)
 sector=-1
 refresh_graph()
func sector_at(p:Vector2)->int:
 var d=p-pos(-1)
 if d.length()>68.*zoom or d.length()<13.*zoom:return -1
 return posmod(roundi((d.angle()+PI*.5)*6./TAU),6)
func zoom_at(p:Vector2,value:float):
 var new_zoom=clampf(zoom*value,FAR,2.85)
 shift=(p-ORIGIN)-(p-ORIGIN-shift)*new_zoom/zoom
 zoom=new_zoom
 refresh_graph()
func center_zoom(value:float):
 zoom_at(Vector2(960,535),value)
func hit(p:Vector2)->int:
 for id in Branches.NODE:
  if p.distance_to(pos(id))<=maxf(4.5,radius(id)+4.*zoom):return id
 return -1
func _gui_input(e):
 if e is InputEventMouseButton:
  if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
   zoom_at(e.position,1.14 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .877)
   accept_event()
  elif e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
   if e.pressed:
    grab=true
    drag_button=e.button_index
    travel=0.
   elif grab and e.button_index==drag_button:
    grab=false
    if drag_button==MOUSE_BUTTON_LEFT and travel<6.:
     var sec=sector_at(e.position)
     if sec>=0:
      sector=sec
      pick_sector.emit(sec)
      refresh_graph()
     else:pick.emit(hit(e.position))
   accept_event()
 elif e is InputEventMouseMotion:
  var moved:=false
  if grab and e.button_mask:
   travel+=e.relative.length()
   if travel>=6.:
    if hovered>=0 or over_sector>=0:_clear_tree_hover()
    var next_shift:Vector2=(shift+e.relative).clamp(Vector2(-7300,-4600),Vector2(7300,4600))
    moved=shift!=next_shift
    shift=next_shift
  elif not e.button_mask:grab=false
  var next=hit(e.position)
  var sec=sector_at(e.position)
  if next!=hovered or sec!=over_sector:
   hovered=next
   over_sector=sec
   _change_tree_hover()
   moved=true
  if moved:
   var delta:Vector2=shift-graph_shift
   var can_slide:bool=zoom==FAR and graph_zoom==zoom and grab and travel>=6.
   can_slide=can_slide and hovered<0 and over_sector<0 and pulse_id<0 and focused_requirement<0
   if can_slide and delta.length_squared()<OVERVIEW_PAN_BUFFER*OVERVIEW_PAN_BUFFER:
    graph_layer.position=delta
    light_layer.position=delta
   else:refresh_graph()
func title_at(p:Vector2,s:String,sz:int,col:Color):
 var w=Serif.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 graph_layer.draw_string(Serif,p-Vector2(w*.5,0),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func frame_art():
 frame_layer.draw_texture_rect(SLATE,Rect2(Vector2.ZERO,size),false)
 var origin=Vector2(960,540)
 for r in [459.,469.,487.]:
  frame_layer.draw_arc(origin,r,0.,TAU,160,Color(.61,.39,.22,.11 if r!=469. else .22),1.,true)
 for i in 144:
  var direction=Vector2.from_angle(i*TAU/144.)
  var mark=13. if i%12==0 else 6. if i%3==0 else 3.
  frame_layer.draw_line(origin+direction*(487.-mark),origin+direction*487.,Color(.72,.49,.28,.25 if i%12==0 else .13),1.,true)
 for pad in [12.,20.]:
  frame_layer.draw_rect(Rect2(Vector2(pad,pad),size-Vector2.ONE*pad*2.),Color("735936") if pad==12. else Color("332e2b"),false,1.)
 for x in [-1,1]:
  for y in [-1,1]:
   var c=Vector2(960+x*926,540+y*506)
   frame_layer.draw_polyline(PackedVector2Array([c-Vector2(x*155,0),c-Vector2(x*53,0),c,c-Vector2(0,y*53),c-Vector2(0,y*123)]),BRASS,1.6,true)
 frame_layer.draw_line(Vector2(420,968),Vector2(1500,968),Color("5a4831"),1.,true)
func is_in_view(p:Vector2)->bool:
 var margin:=85.+(OVERVIEW_PAN_BUFFER if drawing_graph and zoom==FAR else 0.)
 return Rect2(-Vector2.ONE*margin,size+Vector2.ONE*margin*2.).has_point(p)
func engraving(r:float,a:float)->Vector2:
 return pos(-1)+Vector2(cos(a)*1.24,sin(a)*.69)*r*zoom
func engraved_arc(r:float,a:float,b:float,c:Color,w:float):
 var points=PackedVector2Array()
 var steps=maxi(10,int((b-a)*r*zoom*.055))
 for i in steps+1:points.append(engraving(r,lerpf(a,b,float(i)/steps)))
 graph_layer.draw_polyline(points,c,w,true)
func draw_engraving():
 for i in 6:
  var a=-PI*.5+i*TAU/6.
  for pair in [[64.,369.],[433.,1059.],[1117.,2072.]]:
   var start:float=pair[0]
   var end:float=pair[1]
   var panel=PackedVector2Array()
   for j in 17:panel.append(engraving(end,a+lerpf(-.475,.475,j/16.)))
   for j in 17:panel.append(engraving(start,a+lerpf(.475,-.475,j/16.)))
   var accent=ZONES[i]
   graph_layer.draw_colored_polygon(panel,Color(.12,.12,.15,.28).lerp(Color(accent,.24),.32 if sector==i else .09))
   for end_radius in [start,end]:
    engraved_arc(end_radius,a-.48,a+.48,Color("3a3031"),maxf(2.4,8.*zoom))
    engraved_arc(end_radius,a-.48,a+.48,Color("6b523d"),maxf(1.05,1.9*zoom))
    engraved_arc(end_radius+11.,a-.46,a+.46,Color("423633"),1.)
   for sign_x in [-1,1]:
    graph_layer.draw_line(engraving(start,a+sign_x*.493),engraving(end,a+sign_x*.493),Color("5a453a"),1.15,true)
   for j in [1,3,5,7,9]:
    var q=a+lerpf(-.43,.43,j/10.)
    var corner=engraving(end+5.,q)
    if is_in_view(corner):graph_layer.draw_circle(corner,maxf(1.,2.8*zoom),Color("a18056"),true,-1.,true)
const Pins=preload("res://Код/ЗначкиУзлов.gd")
const ICON_PATH="res://Ресурсы игры/Интерфейс/Медальоны/"
var artwork:Dictionary={}
func painted_icon(p:Vector2,r:float,key:String,tone:float)->bool:
 if key.is_empty():return false
 if not artwork.has(key):
  var source=ICON_PATH+key+".png"
  artwork[key]=load(source) if ResourceLoader.exists(source) else null
 var tex:Texture2D=artwork[key]
 if tex==null:return false
 graph_layer.draw_texture_rect(tex,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(tone,tone,tone,1.))
 return true
func art_key(id:int)->String:
 return Pins.key(id)
func draw_badge(p:Vector2,r:float,key:String,tone:float,theme:Color):
 if Pins.GLYPHS.has(key):
  graph_layer.draw_circle(p,r,Color("141922").lerp(theme,.15),true,-1.,true)
  glyph(p,r*.72,int(Pins.GLYPHS[key]),theme.lightened(.5)*Color(tone,tone,tone,1.))
 elif not painted_icon(p,r,key,tone):
  glyph(p,r*.62,6,theme.lightened(.31))
func node_texture(id:int)->Texture2D:
 return preload("res://Код/Руны.gd").tree_icon(id)
func node_portrait(p:Vector2,r:float,id:int,tone:float,theme:Color):
 var tex=node_texture(id)
 if tex:graph_layer.draw_texture_rect(tex,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(tone,tone,tone,1.))
 else:draw_badge(p,r,art_key(id),tone,theme)

func card_badge(c:Control,id:int):
 var p=c.size*.5
 var r=minf(c.size.x,c.size.y)*.45
 c.draw_circle(p,r+2.,Color("17171f"),true,-1.,true)
 c.draw_arc(p,r+1.5,0.,TAU,42,BRASS,1.6,true)
 var full=node_texture(id)
 if full:
  c.draw_texture_rect(full,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),false)
  return
 # Draw icons on the card's Control, not the board canvas.
 var key=Pins.key(id)
 if not artwork.has(key) and not Pins.GLYPHS.has(key):
  var source=ICON_PATH+key+".png"
  artwork[key]=load(source) if ResourceLoader.exists(source) else null
 var tex:Texture2D=artwork.get(key,null)
 if tex:c.draw_texture_rect(tex,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),false)
 else:c.draw_string(SymbolSerif,p+Vector2(-6,7),{"dash":"›","spear":"╱","bow":"↗","heart":"♥","target":"◎","bolt":"ϟ","axe":"⚒","banner":"⚑"}.get(key,"◇"),HORIZONTAL_ALIGNMENT_LEFT,-1,22,LIT)
func draw_hybrid_frame(canvas:Control,p:Vector2,r:float,col:Color,width:float):
 var frame=PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0),p+Vector2(0,-r)])
 canvas.draw_polyline(frame,col,width,true)
func legend_badge(c:Control,kind:int):
 var p=c.size*.5
 var r=6.5 if kind==0 else 8.5
 var theme=ZONES[2]
 c.draw_circle(p,r,Color("151922").lerp(theme,.24),true,-1.,true)
 c.draw_arc(p,r,0.,TAU,24,BRASS,1.5,true)
 if kind==0:
  c.draw_circle(p,2.1,theme.lightened(.25),true,-1.,true)
 elif kind==1:
  c.draw_arc(p,r*.65,0.,TAU,20,theme,1.,true)
  for i in 4:
   var d=Vector2.from_angle(PI/4.+i*PI/2.)
   c.draw_line(p+d*(r-2.),p+d*(r+3.),BRASS,1.4,true)
 else:draw_hybrid_frame(c,p,13.,BRASS,1.4)
func metal_rim(c:Vector2,r:float,gold:bool):
 var edge=Color("f1c782") if gold else Color("c2b9ab")
 var metal=Color("a6723f") if gold else Color("827970")
 var shade=Color("4a2d20") if gold else Color("443e38")
 graph_layer.draw_arc(c,r,0.,TAU,64,shade,2.4*zoom,true)
 graph_layer.draw_arc(c,r-.8*zoom,0.,TAU,64,metal,1.05*zoom,true)
 graph_layer.draw_arc(c,r-.65*zoom,PI*.95,PI*1.79,31,edge,1.2*zoom,true)
 graph_layer.draw_arc(c,r+.66*zoom,PI*.06,PI*.71,24,shade.lightened(.14),.88*zoom,true)
func engraving_texture(key:String)->Texture2D:
 var texture_path=ICON_PATH+"Гравюры/"+key+".png"
 if not artwork.has(texture_path):artwork[texture_path]=load(texture_path) if ResourceLoader.exists(texture_path) else null
 return artwork[texture_path]
func sector_silhouette(c:Vector2,index:int,active:bool):
 var symbol=engraving_texture("root_"+str(index)+("_on" if active else "_off"))
 if symbol:
  var r=23.*zoom
  graph_layer.draw_texture_rect(symbol,Rect2(c-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color.WHITE if active else Color(.86,.86,.86,1.))
func draw_art_origin(c:Vector2)->bool:
 var plate=engraving_texture("origin_plate")
 if plate==null:return false
 var r=85.*zoom
 var bounds=Rect2(c-Vector2.ONE*r,Vector2.ONE*r*2.)
 graph_layer.draw_circle(c+Vector2(0,2.4)*zoom,82.*zoom,Color(.02,.012,.008,.28),true,-1.,true)
 graph_layer.draw_texture_rect(plate,bounds,false)
 for i in world.sectors:
  var highlight=engraving_texture("origin_lit_%d"%i)
  if highlight:graph_layer.draw_texture_rect(highlight,bounds,false)
 if over_sector>=0 and zoom>.52:
  var a=-PI*.5+over_sector*TAU/6.
  graph_layer.draw_arc(c,67.8*zoom,a-PI/6.+.05,a+PI/6.-.05,22,Color("d9b677"),1.15*zoom,true)
 return true
func _build_graph_edges():
 if not graph_edges.is_empty():return
 var drawn:Dictionary={}
 for id in Branches.NODE:
  var prior:Array=Branches.NODE[id][1]
  if prior.is_empty():graph_edges.append(Vector2i(-1,id))
  for other in prior:
   var edge=Vector2i(mini(id,other),maxi(id,other))
   if drawn.has(edge):continue
   drawn[edge]=true
   graph_edges.append(Vector2i(other,id))

func refresh_graph():
 if graph_layer!=null:graph_layer.queue_redraw()

func _draw_graph():
 if not is_instance_valid(world):return
 graph_shift=shift
 graph_zoom=zoom
 graph_layer.position=Vector2.ZERO
 light_layer.position=Vector2.ZERO
 drawing_graph=true
 _paint_graph()
 drawing_graph=false

func _paint_graph():
 draw_route=world.tree_route()
 draw_ready.clear()
 draw_ranks.fill(-1)
 _draw_far_mist()
 pulse_edges.clear()
 light_edges.clear()
 light_nodes.clear()
 for edge in graph_edges:line_between(edge.x,edge.y)
 if fog_dissolve_id>=0:fog_layer.queue_redraw()
 if pulse_id>=0:
  pulse_layer.queue_redraw()
  pulse_light.queue_redraw()
 light_layer.queue_redraw()
 hover_layer.queue_redraw()
 var preview: Array=Branches.TERMINAL_WAYS.get(selected,[])
 for j in range(1,preview.size()):
  var aa=pos(preview[j-1])
  var bb=pos(preview[j])
  graph_layer.draw_line(aa,bb,Color(.39,.75,.91,.19),6.*zoom,true)
  graph_layer.draw_line(aa,bb,Color("79bdd6"),maxf(1.2,2.*zoom),true)
 for id in Branches.NODE:
  if is_in_view(pos(id)):node_art(id)
 if focused_requirement>=0:draw_requirement_marker(focused_requirement)
 var c=pos(-1)
 var rr=68.*zoom
 if not is_in_view(c):return
 if not draw_art_origin(c):
  for k in [16.,10.,6.]:
   graph_layer.draw_circle(c,rr+k*zoom,Color(.02,.01,.015,.32),true,-1.,true)
  graph_layer.draw_circle(c,rr+5.*zoom,Color("241a1a"),true,-1.,true)
  graph_layer.draw_circle(c,rr+8.*zoom,Color("2a1c17"),true,-1.,true)
  graph_layer.draw_circle(c,rr+4.8*zoom,Color("684325"),true,-1.,true)
  graph_layer.draw_circle(c,rr,Color("171313"),true,-1.,true)
  if zoom>.48:
   metal_rim(c,rr+8.*zoom,true)
   metal_rim(c,rr+4.9*zoom,false)
   for n in 72:
    var radial=Vector2.from_angle(n*TAU/72.)
    graph_layer.draw_line(c+radial*(rr+1.5*zoom),c+radial*(rr+4.4*zoom),Color("c69a5e") if n%6==0 else Color("523621"),.95*zoom,true)
  for i in 6:
   var theta=-PI*.5+i*TAU/6.
   var pts=PackedVector2Array([c])
   for j in 17:
    var edge=theta-PI/6.+PI/3.*float(j)/16.
    pts.append(c+Vector2.from_angle(edge)*(rr-3.*zoom))
   var tint=ZONES[i]
   var on:bool=i in world.sectors
   var color=Color("2b1d17").lerp(Color("ac6328") if on else tint,.68 if on else .22 if over_sector==i or sector==i else .10)
   graph_layer.draw_colored_polygon(pts,color)
   if on and zoom>.56:
    var glint=PackedVector2Array([c])
    for v in range(1,pts.size()):glint.append(c+(pts[v]-c)*.81)
    graph_layer.draw_colored_polygon(glint,Color(.91,.62,.24,.13))
    graph_layer.draw_arc(c,rr-8.*zoom,theta-PI/6.+.05,theta+PI/6.-.05,21,Color("e2ad5c"),1.1*zoom,true)
   var separator=Vector2.from_angle(theta-PI/6.)*rr
   graph_layer.draw_line(c,c+separator,Color("26160e"),3.7*zoom,true)
   graph_layer.draw_line(c,c+separator,BRASS,1.3*zoom,true)
   if on:graph_layer.draw_arc(c,rr-1.*zoom,theta-PI/6.+.025,theta+PI/6.-.025,16,LIT,3.8*zoom,true)
   var d=Vector2.from_angle(theta)
   var center=c+d*rr*.65
   if zoom>.48:
    var color_light=Color(.99,.69,.30,.15) if on else Color(.82,.71,.56,.05)
    for ray in range(-2,3):
     var end=Vector2.from_angle(theta+ray*.117)
     graph_layer.draw_line(c+end*22.*zoom,c+end*59.*zoom,color_light,.85*zoom,true)
    sector_silhouette(center,i,on)
    var crown=c+Vector2.from_angle(theta-PI/6.)*rr
    var tangent=(crown-c).orthogonal().normalized()
    var out=(crown-c).normalized()
    var jewel=PackedVector2Array([crown+out*14.*zoom,crown+tangent*4.*zoom,crown-out*7.*zoom,crown-tangent*4.*zoom])
    graph_layer.draw_colored_polygon(jewel,Color("a87a49"))
    graph_layer.draw_line(jewel[3],jewel[0],Color("edc793"),1.0*zoom,true)
    graph_layer.draw_line(jewel[0],jewel[1],Color("534230"),1.4*zoom,true)
   else:
    graph_layer.draw_circle(center,3.8*zoom,LIT if on else Color("837363"),true,-1.,true)
  metal_rim(c,rr,true)
  graph_layer.draw_circle(c,13.4*zoom,Color("331f15"),true,-1.,true)
  metal_rim(c,12.6*zoom,true)
  glyph(c,7.*zoom,7,LIT)
 if over_sector>=0 and zoom>.55:
  var caption:String=Branches.SECTORS[over_sector]
  var w=Serif.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
  var q=c+Vector2(0,(rr/zoom+27.)*zoom)
  graph_layer.draw_rect(Rect2(q-Vector2(w*.5+14.,23.),Vector2(w+28.,35.)),Color("191411"),true)
  title_at(q,caption,22,LIT)
 if zoom<=.54:
  for i in 6:
   var d=Vector2.from_angle(-PI*.5+i*TAU/6.)
   var p=ORIGIN+graph_shift+d*Vector2(818,330)
   title_at(p,Branches.SECTORS[i].to_upper(),24,ZONES[i].lightened(.38))
func sector_mark(id:int)->int:
 return [1,3,11,5,12,0][Branches.NODE[id][5]]
func available_node(id:int)->bool:
 if not Branches.is_live(id):return false
 if not draw_ready.has(id):
  draw_ready[id]=world.can_learn(id) or world.can_read_skill(id)
 return draw_ready[id]

func line_between(a:int,b:int):
 var aa=pos(a)
 var bb=pos(b)
 if not is_in_view(aa) and not is_in_view(bb):return
 var route:=draw_route
 var acquired=(a<0 or route.has(a) or (Branches.HYBRIDS.has(a) and world.learned_skill(a))) and (route.has(b) or (Branches.HYBRIDS.has(b) and world.learned_skill(b)))
 var next=(a<0 or route.has(a)) and available_node(b) or (a>=0 and route.has(b) and available_node(a))
 var future=(not Branches.is_live(b) and not world.learned_skill(b)) or (a>=0 and not Branches.is_live(a) and not world.learned_skill(a))
 var hybrid=Branches.HYBRIDS.has(b) or Branches.HYBRIDS.has(a)
 var tracked=(selected>=0 and (a==selected or b==selected)) or (hovered>=0 and (a==hovered or b==hovered))
 var c=LIT if acquired else Color("c4945d") if next else Color("45414a") if future else Color("635747")
 if hybrid and not acquired:
  var id=b if Branches.HYBRIDS.has(b) else a
  var part=a if id==b else b
  var entry=Branches.HYBRIDS[id]
  var lit_part:bool=false
  if entry.anchors.has(part):
   var k:int=entry.anchors.find(part)
   var sec:int=entry.sectors[k]
   var ranks:Array=entry.get("ranks",[])
   var needed:int=ranks[k] if k<ranks.size() else entry.get("count",1)
   if route.has(part):
    if draw_ranks[sec]<0:draw_ranks[sec]=world.branch_rank(sec)
    lit_part=draw_ranks[sec]>=needed
  else:lit_part=world.learned_skill(part)
  if lit_part and (tracked or not future):c=Color("94be87")
  elif tracked:c=Color("c8a980")
  elif next or available_node(id):
   c=Color("c4945d")
   next=true
  elif future:c=Color("514654")
 if sector>=0 and Branches.NODE[b][5]!=sector and not acquired:c=c.darkened(.45)
 var pts=PackedVector2Array([aa if a>=0 else aa+(bb-aa).normalized()*81.*zoom])
 if a>=0 and Branches.NODE[a][4]==Branches.NODE[b][4]:
  var x:Vector2=Branches.NODE[a][0]/Vector2(1.24,.69)
  var y:Vector2=Branches.NODE[b][0]/Vector2(1.24,.69)
  var diff=angle_difference(x.angle(),y.angle())
  if absf(diff)<.34:
   for j in range(1,6):
    pts.append(engraving(lerpf(x.length(),y.length(),j/6.),x.angle()+diff*j/6.))
 pts.append(bb)
 if zoom>.55 and (acquired or next or tracked):
  var under:=_offset_thread(pts,Vector2(.6,2.0)*zoom)
  graph_layer.draw_polyline(under,Color(.012,.008,.01,.58),maxf(2.4,8.2*zoom),true)
  graph_layer.draw_polyline(under,Color(.025,.016,.018,.90),maxf(2.,4.4*zoom),true)
 if acquired:
  var incoming:=pts.duplicate()
  var reversed:=a>=0 and a==pulse_id
  if reversed:incoming.reverse()
  var start_id:=b if reversed else a
  var finish_id:=a if reversed else b
  if start_id>=0:_trim_light_start(incoming,radius(start_id)*.96)
  incoming.reverse()
  _trim_light_start(incoming,radius(finish_id)*.96)
  incoming.reverse()
  if pulse_id>=0 and pulse_id in [a,b]:
   pulse_edges.append(incoming)
   graph_layer.draw_polyline(pts,Color("946c3e"),maxf(.8,1.4*zoom),true)
  else:
   light_edges.append(incoming)
   _gold_thread(graph_layer,pts,1.)
  return
 var width=maxf(.72,(1.62 if next else 1.22 if tracked else .95)*zoom)
 if not next and tracked and future and zoom>.65 and pts.size()==2:
  graph_layer.draw_dashed_line(pts[0],pts[1],c,width,5.*zoom,true,true)
 else:graph_layer.draw_polyline(pts,c,width,true)

func _trim_light_start(points:PackedVector2Array,distance:float):
 var origin:=points[0]
 while points.size()>2 and points[1].distance_to(origin)<distance:points.remove_at(1)
 var next:=points[1]-origin
 points[0]+=next.normalized()*minf(distance,next.length()*.8)

func draw_requirement_marker(id:int):
 var at=pos(id)
 if not is_in_view(at):return
 var r=radius(id)+9.*zoom
 var cyan=Color("9dd5ea")
 for i in 4:
  var start=i*TAU/4.+.16
  graph_layer.draw_arc(at,r,start,start+TAU/4.-.32,14,Color(.02,.07,.09,.9),5.,true)
  graph_layer.draw_arc(at,r,start,start+TAU/4.-.32,14,cyan,2.1,true)
 var caption="ТРЕБУЕТСЯ ДЛЯ СТЫКА"
 var at_label=at+Vector2(0.,-r-7.)
 var w=Serif.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
 var rect=Rect2(at_label-Vector2(w*.5+9.,19.),Vector2(w+18.,24.))
 graph_layer.draw_rect(rect,Color("111923"))
 graph_layer.draw_rect(rect,Color("4f788a"),false,1.)
 title_at(at_label,caption,16,cyan)
func node_art(id:int):
 var p=pos(id)
 var r=radius(id)
 var learned:bool=world.learned_skill(id)
 var open:=available_node(id)
 var col=LIT if learned else BRASS if open else Color("736347")
 if id==hovered or id==selected:col=BONE
 var future=(not Branches.is_live(id) or not Branches.NODE[id][5] in world.sectors) and not learned
 if future and id!=selected and id!=hovered:col=Color("80705e")
 var theme={13:Color("d67f54"),55:Color("6fa6d9"),56:Color("8da66a"),43:Color("95c8c0")}.get(id,ZONES[Branches.NODE[id][5]])
 if sector>=0 and sector!=Branches.NODE[id][5] and not learned:
  col=col.darkened(.45)
  theme=theme.darkened(.44)
 if future:theme=theme.darkened(.22)
 var big=id<6 or (Branches.NODE[id][6] and Branches.NODE[id][4]>2) or id in Branches.ELEMENTS or Branches.HYBRIDS.has(id)
 if learned and id!=pulse_id:light_nodes.append(id)
 if id==selected:graph_layer.draw_circle(p,r+3.*zoom,Color(.96,.62,.20,.10),true,-1.,true)
 graph_layer.draw_circle(p,r+1.5*zoom,Color(.035,.025,.026,.87),true,-1.,true)
 graph_layer.draw_circle(p,r,Color("151922").lerp(theme,.44 if learned or open else .22),true,-1.,true)
 if zoom>.65:
  graph_layer.draw_arc(p,r*.86,PI*.95,PI*1.94,15,theme.lightened(.23),1.*zoom,true)
 graph_layer.draw_arc(p,r,0.,TAU,36 if big else 20,col,(2.4 if big else 1.6)*zoom,true)
 if zoom>.65 and big:
  graph_layer.draw_arc(p,r+2.6*zoom,0.,TAU,40,Color("493124"),1.7*zoom,true)
  graph_layer.draw_arc(p,r+1.9*zoom,PI*.95,PI*1.89,20,col.lightened(.23),1.1*zoom,true)
  graph_layer.draw_arc(p,r*.82,0.,TAU,28,Color("8b6944") if learned or open else Color("433528"),.8*zoom,true)
 if big:
  graph_layer.draw_arc(p,r-5.*zoom,0.,TAU,36,theme.darkened(.13 if learned else .48),1.6*zoom,true)
  for i in 4:
   var d=Vector2.from_angle(i*TAU/4.+PI/4.)
   graph_layer.draw_line(p+d*(r-3.*zoom),p+d*(r+6.*zoom),col,2.*zoom,true)
 # The overview draws the actual miniature, not a dot of the branch colour.
 # The card and close zoom keep the exact same art at a readable scale.
 var portrait_radius=r*(.83 if big else .88)
 var fog:=_tree_fog_strength(id,learned)
 # Mild silhouette separation only; don't cover art, locks or any card details.
 var portrait_tone:=1. if learned else .94 if open else .78
 portrait_tone*=1.-fog*(.31 if id!=hovered and id!=selected else .23)
 node_portrait(p,portrait_radius,id,portrait_tone,theme)
 if open and zoom>.62:
  graph_layer.draw_arc(p,r+2.6*zoom,-2.16,-.98,12,Color("eed4a7"),1.65*zoom,true)
 if Branches.HYBRIDS.has(id) and zoom>=.80:
  var sigils=Pins.badges(id)
  for i in sigils.size():
   var alpha=PI*.21+float(i)*PI*.58/maxf(1.,sigils.size()-1.)
   var q=p+Vector2.from_angle(alpha)*(r+5.*zoom)
   graph_layer.draw_circle(q,6.8*zoom,Color("171a21"),true,-1.,true)
   draw_badge(q,5.3*zoom,sigils[i],.92 if learned or open else .68,theme)
 if Branches.HYBRIDS.has(id):
  draw_hybrid_frame(graph_layer,p,r+6.*zoom,col,1.4*zoom)
 if not learned and not open and ((big and zoom>.74) or r>=11.):
  var pad=p+Vector2(r*.71,r*.63)
  graph_layer.draw_circle(pad,6.6*zoom,Color("1a1820"),true)
  var lock=Color("b8a188")
  graph_layer.draw_arc(pad-Vector2(0,1.8*zoom),2.3*zoom,PI,TAU,8,lock,1.2*zoom,true)
  graph_layer.draw_rect(Rect2(pad-Vector2(3.35*zoom,1.65*zoom),Vector2(6.7,5.6)*zoom),lock,true)
 if id in Branches.TERMINALS and zoom>.55:
  var tip=p+Vector2(0,r+8.*zoom)
  graph_layer.draw_line(tip-Vector2(5.,0)*zoom,tip+Vector2(5.,0)*zoom,BRASS,1.9*zoom,true)
  graph_layer.draw_line(tip-Vector2(0.,3.)*zoom,tip+Vector2(0.,3.)*zoom,BRASS,1.6*zoom,true)
  if selected==id:title_at(tip+Vector2(0.,21.)*zoom,"КОНЕЦ ВЕТКИ",maxi(12,int(15*zoom)),BONE)
 if id in Branches.ELEMENTS and zoom>=.75 and zoom<=1.5:
  title_at(p+Vector2(0,r+16.*zoom),Branches.ELEMENTS[id],maxi(12,int(15*zoom)),BONE)
func glyph(p:Vector2,r:float,g:int,c:Color):
 var paths={
  0:[[[-.56,.64],[.55,-.62],[.34,.04],[-.37,.68],[-.56,.64]],[[-.68,.22],[-.16,.71]]],
  1:[[[0,-.8],[.27,-.32],[.55,-.46],[.66,.19],[.24,.7],[-.26,.68],[-.56,.23],[-.4,-.23],[-.19,.02],[0,-.8]],[[.05,.05],[.3,.42],[.02,.66],[-.16,.43],[.05,.05]]],
  2:[[[-.63,.43],[.49,-.56],[.74,-.55],[.66,-.28],[-.39,.6],[-.63,.43]],[[-.74,-.55],[.52,.62]],[[-.54,-.27],[-.66,-.6],[-.41,-.54],[-.19,-.24]]],
  3:[[[-.58,-.52],[0,-.72],[.58,-.52],[.53,.22],[.30,.53],[0,.71],[-.31,.53],[-.53,.22],[-.58,-.52]],[[0,-.5],[0,.47]],[[-.32,-.1],[.32,-.1]]],
  4:[[[-.74,-.31],[.02,-.31],[.02,-.63],[.72,-.03],[.02,.61],[.02,.27],[-.49,.27]],[[-.68,-.08],[-.29,-.08]],[[-.75,.48],[-.20,.48]]],
  5:[[[-.20,-.63],[.20,-.63],[.20,-.20],[.63,-.20],[.63,.20],[.20,.20],[.20,.63],[-.20,.63],[-.20,.20],[-.63,.20],[-.63,-.20],[-.20,-.20],[-.20,-.63]]],
  6:[[[0,-.74],[.63,0],[0,.74],[-.63,0],[0,-.74]],[[0,-.39],[.33,0],[0,.39],[-.33,0],[0,-.39]]],
  8:[[[0,-.73],[.55,.14],[.46,.53],[.16,.71],[-.2,.7],[-.49,.47],[-.55,.14],[0,-.73]],[[.24,.04],[.33,.23],[.29,.44]]],
  9:[[[-.70,.57],[-.16,-.67],[.17,-.05],[.41,-.39],[.72,.57],[-.70,.57]],[[-.16,-.67],[-.04,.57]]],
  10:[[[-.69,-.27],[.33,-.27],[.61,-.40],[.51,-.66],[.22,-.62]],[[-.76,.04],[.61,.04],[.73,.27],[.60,.46],[.36,.40]],[[-.56,.35],[.15,.35],[.33,.52],[.18,.66]]],
  11:[[[.5,-.74],[.21,-.51],[.01,-.11],[-.04,.27],[.18,.59]],[[.5,-.74],[.18,.59]],[[-.61,.12],[.57,-.27],[.38,-.37]],[[.57,-.27],[.44,-.06]]],
  13:[[[0,-.72],[0,-.28]],[[0,.28],[0,.72]],[[-.72,0],[-.28,0]],[[.28,0],[.72,0]],[[0,-.30],[.3,0],[0,.30],[-.3,0],[0,-.30]]],
  14:[[[0,.72],[-.59,.07],[-.57,-.33],[-.34,-.53],[0,-.27],[.33,-.53],[.58,-.34],[.57,.07],[0,.72]]],
  15:[[[.26,-.77],[-.36,.06],[-.03,.06],[-.27,.77],[.45,-.08],[.08,-.08],[.26,-.77]]],
  16:[[[-.55,.69],[.43,-.65]],[[.2,-.37],[.03,-.57],[.31,-.77],[.61,-.58],[.72,-.28],[.43,-.14],[.2,-.37]]],
  17:[[[-.44,.68],[-.44,-.69],[.55,-.65],[.42,-.33],[.56,-.11],[-.44,-.12]],[[0,-.57],[0,-.22]],[[-.16,-.39],[.17,-.39]]],
  12:[[[-.70,.70],[.46,-.46]],[[.24,-.24],[.31,-.57],[.71,-.72],[.58,-.32],[.24,-.24]]],
  7:[[[0,-.70],[.12,-.14],[.69,0],[.12,.14],[0,.70],[-.12,.14],[-.69,0],[-.12,-.14],[0,-.70]]],
 }
 for line in paths[g]:
  var points=PackedVector2Array()
  for a in line:points.append(p+Vector2(a[0],a[1])*r)
  graph_layer.draw_polyline(points,c,maxf(1.5,r*.113),true)
