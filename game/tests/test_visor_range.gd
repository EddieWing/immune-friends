extends SceneTree
var failures=0
func check(ok,label):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok:failures+=1
func _initialize():
 var optics=preload('res://scripts/camera_optics.gd').new()
 check(is_equal_approx(optics.visor_state(0.5).radius,0.72),'RG-008: widest visor at x0.5')
 check(is_equal_approx(optics.visor_state(3.0).radius,0.54),'RG-008: smallest visor at x3')
 check(optics.visor_state(1.5).radius>optics.visor_state(2.0).radius and optics.visor_state(2.0).radius>optics.visor_state(3.0).radius,'RG-008: visor keeps moving above x1.5')
 var previous=optics.visor_state(0.5).radius
 var monotonic=true
 for i in range(1,251):
  var current=optics.visor_state(0.5+i*0.01).radius
  monotonic=monotonic and current<previous and previous-current<0.002
  previous=current
 check(monotonic,'RG-008: continuous monotonic travel throughout x0.5 to x3')
 check(is_equal_approx(optics.visor_state(0.45).radius,0.72) and is_equal_approx(optics.visor_state(4).radius,0.54),'RG-008: radius clamps outside animation range')
 check(optics.visor_state(0.525).rim>0 and optics.visor_state(0.525).rim<1 and optics.visor_state(0.45).rim==0 and optics.visor_state(0.6).rim==1,'RG-008: low zoom vignette fade preserved')
 quit(failures)
