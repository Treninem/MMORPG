extends RefCounted

static var styles:Dictionary={}
static var backdrop:ImageTexture
static var pedestal:ImageTexture

static func texture(w:int,h:int,body:String) -> ImageTexture:
 var img=Image.new()
 var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>'%[w,h,w,h,body]
 if img.load_svg_from_string(svg)!=OK:return null
 return ImageTexture.create_from_image(img)

static func grain(w:int,h:int,count:int,seed_value:int,alpha:float) -> String:
 var rng=RandomNumberGenerator.new()
 rng.seed=seed_value
 var paths=["",""]
 for i in count:
  var x=rng.randf_range(0,w)
  var y=rng.randf_range(0,h)
  paths[i%2]+="M%.1f %.1fq0.8 -0.5 %.1f 0.1 "%[x,y,rng.randf_range(0.7,2.5)]
 return '<path d="%s" stroke="#e0b778" opacity="%.3f"/><path d="%s" stroke="#060305" opacity="%.3f"/>'%[paths[0],alpha,paths[1],alpha*1.65]

static func slot(w:int,h:int,tone:Color,state:int) -> StyleBoxTexture:
 var id="%d:%d:%s:%d"%[w,h,tone.to_html(),state]
 if styles.has(id):return styles[id]
 var metal=Color("8582a5").lerp(tone,.14)
 if state==1:metal=metal.lerp(Color("a7a4c6"),.45)
 if state==2:metal=Color("59576e")
 var top=metal.lightened(.24).to_html(false)
 var base=metal.darkened(.50).to_html(false)
 var core_color=Color("222030").lerp(tone,.12)
 if state==2:core_color=Color("13121a")
 if state==1:core_color=core_color.lightened(.11)
 var core=core_color.to_html(false)
 var body='<defs><linearGradient id="m" x2="0" y2="100%%"><stop stop-color="#252430"/><stop offset=".18" stop-color="#%s"/><stop offset=".49" stop-color="#%s"/><stop offset=".79" stop-color="#%s"/><stop offset="1" stop-color="#38364a"/></linearGradient><radialGradient id="l"><stop stop-color="#%s"/><stop offset="1" stop-color="#100f10"/></radialGradient></defs>'%[top,base,top,core]
 body+='<rect x="1" y="2" width="%d" height="%d" rx="8" fill="#060708"/><rect x="2" y="1" width="%d" height="%d" rx="7" fill="url(#m)" stroke="#%s"/><rect x="6" y="5" width="%d" height="%d" rx="4" fill="url(#l)" stroke="#100d0b" stroke-width="2"/><rect x="8" y="7" width="%d" height="%d" rx="3" fill="none" stroke="#%s" stroke-opacity=".4"/>'%[w-2,h-2,w-4,h-4,base,w-12,h-11,w-16,h-15,top]
 # Restrict hammered texture to the rim; artwork sits on uncluttered stone.
 body+='<clipPath id="rim"><path d="M2 3H%dV%dH2Z M11 11V%dH%dV11Z" fill-rule="evenodd" clip-rule="evenodd"/></clipPath><g clip-path="url(#rim)">%s</g>'%[w-2,h-2,h-10,w-10,grain(w-4,h-4,int(w*h*.06),723,.19)]
 body+='<rect x="10" y="9" width="%d" height="%d" rx="3" fill="none" stroke="#a29eba" stroke-opacity=".27"/>'%[w-20,h-18]
 if state!=2:
  var lip=metal.lightened(.33 if state==1 else .12).to_html(false)
  body+='<path d="M12 5H%dM6 12V%d" fill="none" stroke="#%s" stroke-opacity="%.2f" stroke-linecap="round"/>'%[w-12,h-13,lip,.93 if state==1 else .68]
 if state==1:
  body+='<rect x="4" y="3" width="%d" height="%d" rx="6" fill="none" stroke="#a9a7ce" stroke-opacity=".86" stroke-width="1.5"/>'%[w-8,h-7]
 for x in [9,w-9]:
  for y in ([8,h-8] if state!=2 else [8]):
   body+='<circle cx="%d" cy="%d" r="2.4" fill="#100c0b"/><circle cx="%d" cy="%d" r="1.6" fill="#%s"/><circle cx="%.1f" cy="%.1f" r=".65" fill="#ead5ad" opacity=".8"/>'%[x,y+1,x,y,base,x-.5,y-.5]
 var box=StyleBoxTexture.new()
 box.texture=texture(w,h,body)
 for s in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:box.set_texture_margin(s,12.)
 styles[id]=box
 return box

static func leather() -> ImageTexture:
 if backdrop!=null:return backdrop
 var body='<defs><radialGradient id="b"><stop stop-color="#403732"/><stop offset=".52" stop-color="#252325"/><stop offset="1" stop-color="#121319"/></radialGradient></defs><rect width="960" height="540" fill="url(#b)"/>'
 body+=grain(960,540,12500,651,.092)
 backdrop=texture(960,540,body)
 return backdrop

static func dais() -> ImageTexture:
 if pedestal!=null:return pedestal
 var body='<defs><linearGradient id="s" x2="0" y2="100%"><stop stop-color="#88735b"/><stop offset=".5" stop-color="#352f2d"/><stop offset=".78" stop-color="#635343"/><stop offset="1" stop-color="#282123"/></linearGradient><radialGradient id="t"><stop stop-color="#6b6258"/><stop offset="1" stop-color="#373131"/></radialGradient></defs><ellipse cx="226" cy="81" rx="218" ry="25" fill="#09080a" opacity=".6"/><path d="M25 51 Q225 5 425 51 L425 72 Q225 132 25 72 Z" fill="url(#s)" stroke="#1b1513" stroke-width="3"/><ellipse cx="225" cy="50" rx="200" ry="42" fill="url(#t)" stroke="#987d57" stroke-width="2"/><ellipse cx="225" cy="50" rx="179" ry="34" fill="none" stroke="#a08b69" opacity=".5"/><ellipse cx="225" cy="50" rx="166" ry="30" fill="none" stroke="#241f1d" opacity=".7"/><path d="M225 21L342 50 225 79 108 50Z M118 30L332 69 M332 30L118 69" fill="none" stroke="#ae9668" opacity=".32"/>'
 pedestal=texture(450,110,body)
 return pedestal

static var gear_icons:Dictionary={}
static func gear_icon(i:int) -> ImageTexture:
 if gear_icons.has(i):return gear_icons[i]
 if i==6:
  gear_icons[i]=texture(64,64,'<ellipse cx="32" cy="38" rx="17" ry="15" fill="none" stroke="#ad8c60" stroke-opacity=".62" stroke-width="4"/><path d="M22 18L27 12H37L42 18L37 27H27Z" fill="#806b50" stroke="#ad8c60" stroke-opacity=".68" stroke-width="1.25" stroke-linejoin="round"/>')
  return gear_icons[i]
 var shapes=[
  "M11 45V31Q11 12 32 10Q53 12 53 31V45L45 47V35L35 33V52H29V33L19 35V47Z",
  "M9 15L23 10L32 16L41 10L55 15L58 29L48 33L46 55H18L16 33L6 29Z",
  "M19 54L14 38L7 29Q7 24 11 25L19 31V14Q19 11 23 12L27 25V9Q28 5 32 8L35 23L37 10Q39 7 42 10L43 25L46 16Q49 13 52 16L51 39L44 54Z",
  "M16 12H48L51 49L45 55H35L32 27L29 55H19L13 49Z",
  "M25 10L45 11L43 37L52 44Q56 48 53 53H15L11 48L19 39Z",
  "M54 8L54 21L33 41L37 45L33 49L27 43L17 53L11 47L21 37L15 31L19 27L23 31L43 10Z"]
 var body='<path d="%s" fill="#9d8056" fill-opacity=".29" stroke="#ad8c60" stroke-opacity=".65" stroke-width="1.25" stroke-linejoin="round"/>'%shapes[clampi(i,0,5)]
 gear_icons[i]=texture(64,64,body)
 return gear_icons[i]

static func button(w:int,h:int,state:String)->StyleBoxTexture:
 var id="button:%d:%d:%s"%[w,h,state]
 if styles.has(id):return styles[id]
 var colors={
  "normal":["58566d","312f43","1e1d2b","8582a5"],
  "hover":["75738c","464359","2c293d","a5a2c2"],
  "pressed":["272536","38364c","54516e","aaa6c1"],
  "disabled":["59566e","403d54","2e2b3d","9894b1"],
  "focus":["00000000","00000000","00000000","a29eba"]}[state]
 var body='<defs><linearGradient id="b" x2="0" y2="100%%"><stop stop-color="#%s"/><stop offset=".35" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>'%[colors[0],colors[1],colors[2]]
 body+='<rect x="1" y="1" width="%d" height="%d" rx="6" fill="url(#b)" stroke="#%s"/>'%[w-2,h-3,colors[3]]
 if state!="focus":
  body+='<rect x="5" y="4" width="%d" height="%d" rx="3" fill="none" stroke="#a29eba" stroke-opacity=".35"/>'%[w-10,h-9]
  body+='<path d="M7 4h%d" stroke="#ffe0a2" stroke-opacity=".24"/><path d="M6 %dh%d" stroke="#160e0a" stroke-opacity=".76" stroke-width="2"/>'%[w-14,h-6,w-12]
  body+=grain(w-2,h-2,int(w*h*.028),551,.13)
 var box=StyleBoxTexture.new()
 box.texture=texture(w,h,body)
 for s in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:box.set_texture_margin(s,8.)
 styles[id]=box
 return box
