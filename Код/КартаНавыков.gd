extends Control
signal pick(id:int)
signal pick_sector(id:int)
const Branches=preload("res://Код/Ветви.gd")
const Profiles=preload("res://Код/Профили.gd")
const Serif=preload("res://Ресурсы игры/Интерфейс/DejaVuSerif.ttf")
const INACTIVE=Color("4e4537")
const BRASS=Color("ac844b")
const LIT=Color("f8ce78")
const BONE=Color("e9dbc0")
const ZONES=[Color("8ca9df"),Color("96af81"),Color("dcac5c"),Color("a999dc"),Color("49b1ad"),Color("d37b63")]
const ORIGIN=Vector2(960,540)
var world
var selected=-1
var hovered=-1
var sector=-1
var over_sector=-1
const ZOOM_DEFAULT=1.
const FAR=.31
var shift=Vector2.ZERO
var zoom=1.
var grab=false
var travel=0.
var drag_button=0
var stars=PackedVector2Array()
func _ready():
 mouse_filter=MOUSE_FILTER_STOP
 var rng=RandomNumberGenerator.new()
 rng.seed=1950
 for i in 550:stars.append(Vector2(rng.randf_range(24,1896),rng.randf_range(15,1065)))
 mouse_exited.connect(func():hovered=-1;queue_redraw())
func pos(id:int)->Vector2:
 return ORIGIN+shift+(Vector2.ZERO if id<0 else Branches.NODE[id][0])*zoom
func radius(id:int)->float:
 return (29. if id<6 else 25. if Branches.HYBRIDS.has(id) else 19. if Branches.NODE[id][6] else 10.)*zoom
func reset():
 zoom=ZOOM_DEFAULT
 shift=Vector2.ZERO
 sector=-1
 queue_redraw()
func overview():
 zoom=FAR
 shift=Vector2.ZERO
 sector=-1
 queue_redraw()
func sector_at(p:Vector2)->int:
 var d=p-pos(-1)
 if d.length()>68.*zoom or d.length()<13.*zoom:return -1
 return posmod(roundi((d.angle()+PI*.5)*6./TAU),6)
func zoom_at(p:Vector2,value:float):
 var new_zoom=clampf(zoom*value,FAR,2.85)
 shift=(p-ORIGIN)-(p-ORIGIN-shift)*new_zoom/zoom
 zoom=new_zoom
 queue_redraw()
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
      queue_redraw()
     else:pick.emit(hit(e.position))
   accept_event()
 elif e is InputEventMouseMotion:
  if grab and e.button_mask:
   travel+=e.relative.length()
   if travel>=6.:
    shift+=e.relative
    shift=shift.clamp(Vector2(-7300,-4600),Vector2(7300,4600))
  elif not e.button_mask:grab=false
  var next=hit(e.position)
  var sec=sector_at(e.position)
  if next!=hovered or sec!=over_sector:
   hovered=next
   over_sector=sec
   tooltip_text=Branches.SECTORS[sec] if sec>=0 else "" if next<0 else Profiles.SKILL[next] if next<6 else Branches.NODE[next][3] if Branches.is_live(next) or Branches.HYBRIDS.has(next) else "Закрытый узел"
  queue_redraw()
func title_at(p:Vector2,s:String,sz:int,col:Color):
 var w=Serif.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 draw_string(Serif,p-Vector2(w*.5,0),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func frame_art():
 draw_rect(Rect2(Vector2.ZERO,size),Color("090d15"))
 for i in 33:
  var color=Color("172333")
  color.a=.032
  draw_circle(Vector2(960,490),960-i*24,color)
 for i in stars.size():
  var c=Color("9dacc1");c.a=(.05+(i%9)*.020)
  draw_circle(stars[i],1.45 if i%23==0 else .7,c)
 for r in [88.,369.]:
  for i in 6:
   var theta=-PI*.5+i*TAU/6.
   engraved_arc(r,theta-.34,theta+.34,Color("3c3336"),1.1)
 for pad in [12.,20.]:
  draw_rect(Rect2(Vector2(pad,pad),size-Vector2.ONE*pad*2.),Color("735936") if pad==12. else Color("332e2b"),false,1.)
 for x in [-1,1]:
  for y in [-1,1]:
   var c=Vector2(960+x*926,540+y*506)
   draw_polyline(PackedVector2Array([c-Vector2(x*155,0),c-Vector2(x*53,0),c,c-Vector2(0,y*53),c-Vector2(0,y*123)]),BRASS,1.6,true)
 draw_line(Vector2(420,968),Vector2(1500,968),Color("5a4831"),1.,true)
func is_in_view(p:Vector2)->bool:
 return Rect2(Vector2(-85,-85),size+Vector2(170,170)).has_point(p)
func engraving(r:float,a:float)->Vector2:
 return pos(-1)+Vector2(cos(a)*1.24,sin(a)*.69)*r*zoom
func engraved_arc(r:float,a:float,b:float,c:Color,w:float):
 var points=PackedVector2Array()
 var steps=maxi(10,int((b-a)*r*zoom*.055))
 for i in steps+1:points.append(engraving(r,lerpf(a,b,float(i)/steps)))
 draw_polyline(points,c,w,true)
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
   draw_colored_polygon(panel,Color(.12,.12,.15,.28).lerp(Color(accent,.24),.32 if sector==i else .09))
   for end_radius in [start,end]:
    engraved_arc(end_radius,a-.48,a+.48,Color("3a3031"),maxf(2.4,8.*zoom))
    engraved_arc(end_radius,a-.48,a+.48,Color("6b523d"),maxf(1.05,1.9*zoom))
    engraved_arc(end_radius+11.,a-.46,a+.46,Color("423633"),1.)
   for sign_x in [-1,1]:
    draw_line(engraving(start,a+sign_x*.493),engraving(end,a+sign_x*.493),Color("5a453a"),1.15,true)
   for j in [1,3,5,7,9]:
    var q=a+lerpf(-.43,.43,j/10.)
    var corner=engraving(end+5.,q)
    if is_in_view(corner):draw_circle(corner,maxf(1.,2.8*zoom),Color("a18056"),true,-1.,true)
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
 draw_texture_rect(tex,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(tone,tone,tone,1.))
 return true
func art_key(id:int)->String:
 return Pins.key(id)
func draw_badge(p:Vector2,r:float,key:String,tone:float,theme:Color):
 if Pins.GLYPHS.has(key):
  draw_circle(p,r,Color("141922").lerp(theme,.15),true,-1.,true)
  glyph(p,r*.72,int(Pins.GLYPHS[key]),theme.lightened(.5)*Color(tone,tone,tone,1.))
 elif not painted_icon(p,r,key,tone):
  glyph(p,r*.62,6,theme.lightened(.31))
func node_texture(id:int)->Texture2D:
 return preload("res://Код/Руны.gd").atlas_icon(id)
func node_portrait(p:Vector2,r:float,id:int,tone:float,theme:Color):
 var tex=node_texture(id)
 if tex:draw_texture_rect(tex,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(tone,tone,tone,1.))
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
 else:c.draw_string(Serif,p+Vector2(-6,7),{"dash":"›","spear":"╱","bow":"↗","heart":"♥","target":"◎","bolt":"ϟ","axe":"⚒","banner":"⚑"}.get(key,"◇"),HORIZONTAL_ALIGNMENT_LEFT,-1,22,LIT)
func _draw():
 if not is_instance_valid(world):return
 frame_art()
 var drawn:Dictionary={}
 for id in Branches.NODE:
  var prior:Array=Branches.NODE[id][1]
  if prior.is_empty():line_between(-1,id)
  for other in prior:
   var edge=Vector2i(mini(id,other),maxi(id,other))
   if drawn.has(edge):continue
   drawn[edge]=true
   line_between(other,id)
 var preview: Array=Branches.TERMINAL_WAYS.get(selected,[])
 for j in range(1,preview.size()):
  var aa=pos(preview[j-1])
  var bb=pos(preview[j])
  draw_line(aa,bb,Color(.39,.75,.91,.19),6.*zoom,true)
  draw_line(aa,bb,Color("79bdd6"),maxf(1.2,2.*zoom),true)
 for id in Branches.NODE:
  if is_in_view(pos(id)):node_art(id)
 var c=pos(-1)
 var rr=68.*zoom
 if not is_in_view(c):return
 for k in [16.,10.,6.]:
  draw_circle(c,rr+k*zoom,Color(.02,.01,.015,.32),true,-1.,true)
 draw_circle(c,rr+5.*zoom,Color("241a1a"),true,-1.,true)
 draw_arc(c,rr+4.5*zoom,0.,TAU,92,Color("b1875b"),2.1*zoom,true)
 draw_arc(c,rr+5.*zoom,3.8,5.4,48,Color("f7d7a1"),1.75*zoom,true)
 draw_circle(c,rr,Color("111820"))
 for i in 6:
  var theta=-PI*.5+i*TAU/6.
  var pts=PackedVector2Array([c])
  for j in 17:
   var edge=theta-PI/6.+PI/3.*float(j)/16.
   pts.append(c+Vector2.from_angle(edge)*(rr-3.*zoom))
  var tint=ZONES[i]
  var on:bool=i in world.sectors
  var color=Color("141925").lerp(tint,.66 if on else .16 if over_sector==i or sector==i else .035)
  draw_colored_polygon(pts,color)
  draw_line(c,c+Vector2.from_angle(theta-PI/6.)*rr,BRASS,1.3*zoom,true)
  if on:draw_arc(c,rr-1.*zoom,theta-PI/6.+.025,theta+PI/6.-.025,16,LIT,3.8*zoom,true)
  var center=c+Vector2.from_angle(theta)*rr*.62
  draw_circle(center,17.*zoom,Color("131622").lerp(tint,.21 if on else .09),true,-1.,true)
  draw_arc(center,17.*zoom,0.,TAU,35,LIT if on else Color("695b4e"),1.1*zoom,true)
  if not painted_icon(center,15.2*zoom,["magic","shield","arrows","light","","sword"][i],1. if on else .64):
   glyph(center,13.*zoom,[1,3,11,5,12,0][i],tint.lightened(.70) if on else tint.lightened(.17))
  var d=Vector2.from_angle(theta)
  draw_circle(c+d*(rr+4.5*zoom),2.6*zoom,LIT if on else BRASS,true,-1.,true)
 draw_arc(c,rr,0.,TAU,64,BRASS,2.9*zoom,true)
 draw_arc(c,rr-3.*zoom,0.,TAU,64,LIT,1.2*zoom,true)
 draw_circle(c,16.*zoom,Color("291b1c"),true,-1.,true)
 draw_arc(c,15.*zoom,0.,TAU,35,BRASS,1.8*zoom,true)
 glyph(c,9.*zoom,7,LIT)
 if sector>=0 and zoom>.55:
  title_at(c+Vector2(0,83)*zoom,Branches.SECTORS[sector].to_upper(),maxi(17,int(18*zoom)),LIT)
 if zoom<=.54:
  for i in 6:
   var d=Vector2.from_angle(-PI*.5+i*TAU/6.)
   var p=ORIGIN+shift+d*Vector2(818,330)
   title_at(p,Branches.SECTORS[i].to_upper(),24,ZONES[i].lightened(.38))
func sector_mark(id:int)->int:
 return [1,3,11,5,12,0][Branches.NODE[id][5]]
func line_between(a:int,b:int):
 var aa=pos(a)
 var bb=pos(b)
 if not is_in_view(aa) and not is_in_view(bb):return
 var route:Dictionary=world.tree_route()
 var acquired=(a<0 or route.has(a)) and route.has(b)
 var next=((a<0 or route.has(a)) and world.can_learn(b)) or (a>=0 and route.has(b) and world.can_learn(a))
 var future=not Branches.is_live(b) and not world.learned_skill(b)
 var hybrid=Branches.HYBRIDS.has(b) or Branches.HYBRIDS.has(a)
 if hybrid:
  var at=b if Branches.HYBRIDS.has(b) else a
  if zoom>.65 and not Branches.is_live(at) and Branches.HYBRIDS[at].sectors.size()<4 and at!=selected and at!=hovered:return
 var c=LIT if acquired else BRASS if next else Color("4f4641") if future else Color("a2835a")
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
   lit_part=route.has(part) and world.branch_rank(sec)>=needed
  else:lit_part=world.learned_skill(part)
  c=Color("94be87") if lit_part else Color("e1bb83") if selected==id or hovered==id else Color("9b7052")
 if sector>=0 and Branches.NODE[b][5]!=sector and not acquired:c=c.darkened(.45)
 var pts=PackedVector2Array([aa])
 if a>=0 and Branches.NODE[a][4]==Branches.NODE[b][4]:
  var x:Vector2=Branches.NODE[a][0]/Vector2(1.24,.69)
  var y:Vector2=Branches.NODE[b][0]/Vector2(1.24,.69)
  var diff=angle_difference(x.angle(),y.angle())
  if absf(diff)<.34:
   for j in range(1,6):
    pts.append(engraving(lerpf(x.length(),y.length(),j/6.),x.angle()+diff*j/6.))
 pts.append(bb)
 if acquired:draw_polyline(pts,Color(.84,.59,.22,.21),9.*zoom,true)
 draw_polyline(pts,c,maxf(.85,(3. if acquired else 1.38)*zoom),true)
func node_art(id:int):
 var p=pos(id)
 var r=radius(id)
 var learned:bool=world.learned_skill(id)
 var open:bool=world.can_learn(id)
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
 if learned or id==selected:
  for i in [3.,7.,12.]:draw_circle(p,r+i*zoom,Color(.96,.62,.20,.075))
 draw_circle(p,r+1.5*zoom,Color(.035,.025,.026,.87),true,-1.,true)
 draw_circle(p,r,Color("151922").lerp(theme,.44 if learned or open else .22),true,-1.,true)
 if zoom>.65:
  draw_arc(p,r*.86,PI*.95,PI*1.94,15,theme.lightened(.23),1.*zoom,true)
 draw_arc(p,r,0.,TAU,44,col,(3. if big else 2.)*zoom,true)
 if big:
  draw_arc(p,r-5.*zoom,0.,TAU,36,theme.darkened(.13 if learned else .48),1.6*zoom,true)
  for i in 4:
   var d=Vector2.from_angle(i*TAU/4.+PI/4.)
   draw_line(p+d*(r-3.*zoom),p+d*(r+6.*zoom),col,2.*zoom,true)
  if zoom>.54 or id<6:
   node_portrait(p,r*.83,id,1. if learned else .88 if open else .72,theme)
 elif Branches.NODE[id][6]:
  glyph(p,r*.7,6,col)
 elif zoom>.68:
  var feature=[0,4,1,3,4,5,8,3,11,1,0][Branches.NODE[id][2]]
  node_portrait(p,r*.84,id,.91 if learned or open else .72,theme)
 else:
  draw_circle(p,2.8*zoom,theme.lightened(.25))
 if Branches.HYBRIDS.has(id) and zoom>=.80:
  var sigils=Pins.badges(id)
  for i in sigils.size():
   var alpha=PI*.21+float(i)*PI*.58/maxf(1.,sigils.size()-1.)
   var q=p+Vector2.from_angle(alpha)*(r+5.*zoom)
   draw_circle(q,6.8*zoom,Color("171a21"),true,-1.,true)
   draw_badge(q,5.3*zoom,sigils[i],.92 if learned or open else .68,theme)
 if Branches.HYBRIDS.has(id):
  var frame=PackedVector2Array([p+Vector2(0,-r-6.*zoom),p+Vector2(r+6.*zoom,0),p+Vector2(0,r+6.*zoom),p+Vector2(-r-6.*zoom,0),p+Vector2(0,-r-6.*zoom)])
  draw_polyline(frame,col,1.4*zoom,true)
  if (id==selected or id==hovered) and zoom>.63:title_at(p+Vector2(0,r+32.*zoom),Branches.NODE[id][3],maxi(15,int(19*zoom)),BONE)
 if future and big and zoom>.74:
  var pad=p+Vector2(r*.71,r*.63)
  draw_circle(pad,6.6*zoom,Color("1a1820"),true)
  var lock=Color("b8a188")
  draw_arc(pad-Vector2(0,1.8*zoom),2.3*zoom,PI,TAU,8,lock,1.2*zoom,true)
  draw_rect(Rect2(pad-Vector2(3.35*zoom,1.65*zoom),Vector2(6.7,5.6)*zoom),lock,true)
 if id in Branches.TERMINALS and zoom>.55:
  var tip=p+Vector2(0,r+8.*zoom)
  draw_line(tip-Vector2(5.,0)*zoom,tip+Vector2(5.,0)*zoom,BRASS,1.9*zoom,true)
  draw_line(tip-Vector2(0.,3.)*zoom,tip+Vector2(0.,3.)*zoom,BRASS,1.6*zoom,true)
  if selected==id or hovered==id:title_at(tip+Vector2(0.,21.)*zoom,"КОНЕЦ ВЕТКИ",maxi(12,int(15*zoom)),BONE)
 if id in Branches.ELEMENTS and zoom>=.75 and zoom<=1.5:
  title_at(p+Vector2(0,r+16.*zoom),Branches.ELEMENTS[id],maxi(12,int(15*zoom)),BONE)
 if id==hovered and id<6 and zoom<=1.4:
  title_at(p+Vector2(0,r+24.*zoom),Profiles.SKILL[id],maxi(13,int(18*zoom)),BONE if learned else col)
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
  draw_polyline(points,c,maxf(1.5,r*.113),true)
