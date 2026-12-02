extends SceneTree
func _initialize():
 var r=preload('res://atlas_integration/renderer.gd').new()
 var result={}
 for family in ['cells','viruses']:
  var id='core' if family=='cells' else 'virus_basic'
  var tex=r.texture_for(id,'idle');var tile=tex.get_width()/8
  tex.get_image().get_region(Rect2i(0,0,tile,tile)).save_png('res://atlas_integration/review/body-'+family+'.png')
  var spec=r.data.characters[id]
  result[family]={'width':spec.width,'face':spec.get('frame_faces',{}).get('idle',[spec.face])[0]}
 var f=FileAccess.open('res://atlas_integration/review/body-layout.json',FileAccess.WRITE);f.store_string(JSON.stringify(result))
 quit()
