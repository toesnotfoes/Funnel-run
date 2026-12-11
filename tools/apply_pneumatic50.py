from pathlib import Path
import re, sys
source=Path(sys.argv[1]); dest=Path(sys.argv[2]); js=Path(sys.argv[3]).read_text(); s=source.read_text()
def once(a,b):
 global s
 assert s.count(a)==1,(a,s.count(a));s=s.replace(a,b,1)
once('const prebuiltCatalogue=',js+'\nconst prebuiltCatalogue=')
once('prebuiltCatalogue.lists[2].push("rogerMouth");','prebuiltCatalogue.lists[4].unshift("vacuumLift50");catalogueCategoryCache.set("vacuumLift50",4);prebuiltCatalogue.lists[2].push("rogerMouth");')
marker='frameAnimated.forEach(p=>{const deck=p.g.userData.springDeck;'
once(marker,"frameAnimated.forEach(p=>{const u=p.g.userData.vacuum50;if(!u)return;const m=p.zone?.machine;u.chamber.rotation.z=m?.angle||0;const moving=m?.phase==='intake'||m?.phase==='rise'||m?.phase==='discharge';u.fan.rotation.z+=dt*(moving?22:0);u.needle.rotation.z=moving?-1.5:.8;for(let i=0;i<u.wisps.length;i++){const o=u.wisps[i],a=i*2.39996;o.visible=!!moving;o.position.set(V50X+.24*Math.cos(a),1.07+((tAnim*4.5+i*.27)%2.85),.24*Math.sin(a));}});\n frameAnimated.forEach(p=>{const deck=p.g.userData.springDeck;")
once('DEVELOPMENT EDITION · SCULPTED CAST 49','DEVELOPMENT EDITION · PNEUMATIC WORKS 50')
once('Local HTML development · Revision 49','Local HTML development · Revision 50')
once('<summary>What’s new</summary>','<summary>What’s new</summary><p><b>Pneumatic Works 50:</b> New glass vacuum lift with a rotating discharge chamber, pressure gauge and moving airflow; enclosed Sugar Plum conservatory and observatory with continuous plum-coloured walls and brass arch ribs.</p>')
s=re.sub(r'<title>[^<]*</title>','<title>Funnel Run – Pneumatic Works 50</title>',s,count=1)
dest.write_text(s)
