from pathlib import Path
import json,base64
root=Path(__file__).parent
assets=root.parent.parent/'assets/atlas_integration'
profiles={f:json.loads((assets/f'faces-{f}.json').read_text(encoding='utf-8')) for f in ['cells','viruses']}
names=profiles['cells']['poses']
def uri(p):return 'data:image/png;base64,'+base64.b64encode(p.read_bytes()).decode()
images={f'{family}-{name}':uri(root/f'{family}-{name}.png') for name in names for family in profiles}
data={'profiles':profiles,'layout':json.loads((root/'body-layout.json').read_text()),'bodies':{f:uri(root/f'body-{f}.png') for f in profiles}}
html=(root/'template.html').read_text(encoding='utf-8').replace('__IMAGES__',json.dumps(images)).replace('__EMOTIONS__',json.dumps(list(names)))
html=html.replace('</header>','</header>'+ (root/'transition.html').read_text(encoding='utf-8'))
js='const TRANSITION_DATA='+json.dumps(data)+';\n'+(root/'transition-renderer.js').read_text(encoding='utf-8')+'\n'+(root/'transition-ui.js').read_text(encoding='utf-8')
html=html.replace('</html>','<script>'+js+'</script></html>')
(root/'eyes.html').write_text(html,encoding='utf-8')
