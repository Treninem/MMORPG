extends Control
var world
var mana=false
var value=-1
var max_value=1
const R=61.
const FONT=preload("res://Ресурсы игры/Интерфейс/DejaVuSerif.ttf")
func _ready():
 mouse_filter=MOUSE_FILTER_IGNORE
func _process(_dt):
 if not is_instance_valid(world):return
 var next:int=ceili(world.mp if mana else world.hp)
 var limit:int=world.max_mp() if mana else world.max_hp()
 if next!=value or limit!=max_value:
  value=next
  max_value=limit
  queue_redraw()
func _draw():
 var c=Vector2(75,77)
 var base=Color("1478bf") if mana else Color("b82d42")
 var rim=Color("ddb879")
 var dd=clampf(float(value)/maxf(1.,float(max_value)),0.,1.)
 draw_circle(c,R+9.,Color(.01,.015,.025,.75),true,-1.,true)
 draw_circle(c,R,Color("141723"),true,-1.,true)
 var threshold=R*(1.-2.*dd)
 if dd>.001:
  var start=asin(clampf(threshold/R,-1.,1.))
  var shape=PackedVector2Array()
  for i in 65:
   var a=lerpf(start,PI-start,float(i)/64.)
   shape.append(c+Vector2.from_angle(a)*R)
  draw_colored_polygon(shape,base.darkened(.21))
  var bright=PackedVector2Array()
  var color=PackedColorArray()
  for i in 65:
   var a=lerpf(start,PI-start,float(i)/64.)
   bright.append(c+Vector2.from_angle(a)*(R-2.))
   var y=sin(a)
   color.append(base.lightened(.31 if y<.18 else .06).darkened(maxf(0.,y)*.38))
  draw_polygon(bright,color)
  var edge=sqrt(maxf(0.,R*R-threshold*threshold))
  if dd<.999:draw_line(c+Vector2(-edge,threshold),c+Vector2(edge,threshold),base.lightened(.38),1.6,true)
 draw_arc(c,R+5.,0.,TAU,82,rim.darkened(.36),3.7,true)
 draw_arc(c,R+1.,0.,TAU,82,rim,1.3,true)
 draw_arc(c,R-6.,PI*1.10,PI*1.75,44,Color(1.,1.,1.,.23),2.6,true)
 for i in 3:
  var a=PI*(.19+i*.31)
  var dir=Vector2.from_angle(a)
  var t=Vector2(-dir.y,dir.x)
  var p=c+dir*(R+8.)
  draw_colored_polygon(PackedVector2Array([p+dir*6,p+t*5,p-dir*6,p-t*5]),rim)
 var title="МАНА" if mana else "ЗДОРОВЬЕ"
 var num="%d / %d"%[maxi(0,value),max_value]
 draw_text(c+Vector2(0,-6),title,14,Color("fff1d2"))
 draw_text(c+Vector2(0,18),num,20,Color("fff5df"))
func draw_text(p:Vector2,s:String,sz:int,col:Color):
 var width=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var at=p-Vector2(width*.5,0)
 draw_string_outline(FONT,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,3,Color("141318"))
 draw_string(FONT,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
