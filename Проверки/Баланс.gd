extends SceneTree
const B=preload("res://Код/Бой.gd")
func _initialize():
 var d={"hp":500.}
 var a={"physical":50.}
 assert(B.strike({},d,a,{},0.,1.)==50)
 d.physical=50
 assert(B.strike({},d,a,{},0.,1.)==25)
 assert(B.strike({"pen":20},d,a,{},0.,1.)==31.25)
 d.merge({"fire":25,"shield":.3,"angle":true,"stamina":1})
 d.absorb=10
 assert(is_equal_approx(B.strike({},d,{"physical":50,"fire":20},{},0.,1.),16.83333333))
 assert(B.strike({},d,a,{},0.,1.)==25)
 d.angle=false
 d.stamina=1
 assert(B.strike({},d,a,{},0.,1.)==25 and d.stamina==1)
 var wall={"hp":30}
 var before=d.hp
 B.strike({},d,a,{"barrier":wall},0.,1.)
 assert(wall.hp==0 and d.hp==before)
 assert(B.strike({},d,a,{},.99,0.)==0)
 assert(B.strike({},d,a,{},0.,.049)==37.5)
 assert(B.strike({},d,a,{},0.,.05)==25)
 var p={"hp":80,"max_hp":100,"count":2}
 assert(B.drink(p,50)==20 and p.hp==100 and p.count==1)
 print("BALANCE OK")
 quit()
