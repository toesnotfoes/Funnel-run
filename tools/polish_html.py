"""Apply small, reviewable improvements to the complete original HTML game.
The original is kept untouched so a failed polish pass cannot destroy the game.
Usage: python tools/polish_html.py INPUT OUTPUT
"""
import re
import sys
from pathlib import Path

source = Path(sys.argv[1]).read_text(encoding="utf-8")
s = source

def replace(old, new):
    global s
    if s.count(old) != 1:
        raise SystemExit("Unexpected original source: " + old[:120])
    s = s.replace(old, new, 1)

replace("CHRISTMAS VILLAGE 2.0 · STARLIGHT WINTER", "CHRISTMAS VILLAGE · WINTER LANTERN EDITION")
replace("<p><b>Phone tip:</b>", "<p><b>Play with friends:</b> share the website address. No account, installation or file download is needed. Your railway is saved locally on this device.</p><details><summary>Optional offline copy</summary><p><b>Phone tip:</b>")
replace("</p><p>Drag to look, joystick to move.", "</p></details><p>Drag to look, joystick to move.")
replace('<button id="offlineStart" style="margin-top:8px">', '<button id="shareWebsite" style="margin-top:8px">Share game link</button><button id="offlineStart" style="margin-top:8px">')
replace("renderer.toneMappingExposure=.62;", "renderer.toneMappingExposure=.66;")
replace("new THREE.AmbientLight(0xd5dcf5,.027)", "new THREE.AmbientLight(0xdce1f2,.031)")
replace("new THREE.HemisphereLight(0xa8c1e9,0x806c59,.093)", "new THREE.HemisphereLight(0xb5c8ee,0x94745a,.102)")
# Keep the snowy blue ambient light and localized colored lights, rather than washing
# the room out with an extra directional light. More restrained lantern falloff.
replace("small?.44:win?1.20:tree?.96:funnel?1.44:beacon?1.16:kind==='routeLamp'?1.39:1.23", "small?.46:win?1.28:tree?1.01:funnel?1.50:beacon?1.16:kind==='routeLamp'?1.43:1.25")
# Give more lots a chance before resorting to tiny ornaments, within the original
# overlap, ground contact, route clearance and height checks.
replace("const houseTarget=u.sweep?.length>5?3:u.sweep?.length>2.2?2:1;", "const houseTarget=u.sweep?.length>4.5?4:u.sweep?.length>1.9?3:2;")
replace("for(const scale of (kind>=3?[1,.80]:[1,.94,.86]))", "for(const scale of (kind>=3?[1,.80]:[1,.94,.86,.76]))")
replace("const nearby=reserveSeen.filter", "const nearby=reserveSeen.filter")
replace("if(checks>(mobileGPU?280:520))", "if(checks>(mobileGPU?380:640))")
# A real previous cottage can use its existing terrace; do not deliberately
# increase the allowed amount of intersection with rails or structures.
replace("if(u.scenicNoLots?.length&&!previousReserve)continue;", "if(u.scenicNoLots?.length&&!previousReserve&&!(u.sweep?.length>2.8))continue;")
# Additional wall-mounted Christmas details: use the existing batched house meshes,
# stay within the existing facade footprint, and add no individual scene lights.
replace(" // Physically mounted wall lantern and a single tidy light string.", """ // Short fitted copper downspouts and snow-capped side window frames.
 if(!glasshouse){for(const side of [-1,1]){const x=side*(w*.5+.035),z=front-.11;C(4,x,base+h*.50,z,.012,h*.86);B(4,x,base+h*.94,z,.026,.045,.048);B(8,x,base+.10,z,.055,.05,.07);}}
 if(!retail&&!glasshouse&&kind!=='firehouse'&&kind!=='chapel'){for(const sign of [-1,1]){const x=sign*w*.29,yy=base+h-.13;B(8,x,yy,front+.032,w*.24,.034,.057);S(6,x,yy+.025,front+.047,w*.105,.020,.026);}}
 // Physically mounted wall lantern and a single tidy light string.""")
# Preserve all existing controls and the start-screen layout. Browser sharing is
# explicitly a website link, never an upload of the user's local save data.
share = """<script>
(function(){
 const b=document.getElementById('shareWebsite');
 if(!b)return;
 const url=location.protocol.startsWith('http')?new URL('./',location.href).href:'https://toesnotfoes.github.io/Funnel-run/';
 b.onclick=async()=>{
   try{
     if(navigator.share){await navigator.share({title:'Funnel Run · Christmas Village',url});return;}
     if(navigator.clipboard){await navigator.clipboard.writeText(url);b.textContent='Link copied';return;}
   }catch(e){if(e.name==='AbortError')return;}
   window.prompt('Copy the public game link',url);
 };
})();
</script>"""
replace('<script id="bootGuard">', share + '\n<script id="bootGuard">')
# A hosted copy serves the pinned engine from this same GitHub Pages deployment.
# Keep the original fallbacks for downloaded / standalone copies.
replace("const urls=window.__funnelEngineURLs=[", "const urls=window.__funnelEngineURLs=[...(location.protocol.startsWith('http')?[new URL('engine/three-r128.min.js',location.href).href]:[]),")
replace('<script id="engineLoader">', '<script id="engineLoader">')
Path(sys.argv[2]).write_text(s, encoding="utf-8")
print("Polished HTML:", len(s), "characters; original preserved.")
