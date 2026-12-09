// Bake actual Funnel Run Three.js artwork into native GLB assets for Godot.
// Run from repository root after installing playwright and three@0.128.0.
const fs = require("node:fs");
const http = require("node:http");
const path = require("node:path");
const {execFileSync}=require("node:child_process");
const os=require("node:os");
const { chromium } = require("playwright");
const source = fs.readFileSync("game/migration/original_game.html","utf8");
const engine = fs.readFileSync(require.resolve("three/build/three.min.js"),"utf8");
const root = path.resolve("game/assets/original_pieces");
fs.mkdirSync(root,{recursive:true});
const marker = "let lastFrameError=0,frameFailures=0;";
if (!source.includes(marker)) throw Error("Original art hook not found");
const hook = String.raw`
window.__funnelBakePiece = async (id) => {
  if (!T[id]) throw Error("Unknown original piece "+id);
  const p = mkPiece(id,[0,5,0],0,T[id].pitch||0);
  const {g} = buildMesh(id,false,p);
  g.updateMatrixWorld(true);
  const output = new THREE.Scene(), groups = new Map();
  const geometry = new Set(), originalMaterials = new Set();
  const instance = new THREE.Matrix4(), world = new THREE.Matrix4();
  const color = new THREE.Color(), normal = new THREE.Vector3();
  let triangles = 0, meshes = 0;
  function visible(o) { for(let a=o;a;a=a.parent) if(!a.visible) return false; return true; }
  function matFor(m, useColor) {
    const key = JSON.stringify([m.type,m.color?.getHex()??16777215,m.emissive?.getHex()??0,m.emissiveIntensity??0,m.roughness??.65,m.metalness??0,m.transparent,m.opacity,m.side,m.map?.uuid,m.emissiveMap?.uuid,useColor]);
    if (!groups.has(key)) {
      // Keep the original surface colors, diffuse textures and illuminated windows.
      const opts={color:m.color?.getHex()??0xffffff,roughness:m.roughness??.65,metalness:m.metalness??0,side:m.side,transparent:m.transparent,opacity:m.opacity,vertexColors:useColor,map:m.map||null};
      let mat;
      if(m.isMeshBasicMaterial) mat=new THREE.MeshBasicMaterial({color:opts.color,map:opts.map,side:opts.side,transparent:opts.transparent,opacity:opts.opacity,vertexColors:useColor});
      else mat=new THREE.MeshStandardMaterial({...opts,emissive:m.emissive?.getHex()??0,emissiveIntensity:Math.min(1,m.emissiveIntensity??1),emissiveMap:m.emissiveMap||null});
      groups.set(key,{mat,parts:[],vertices:0});
    }
    return groups.get(key);
  }
  function flush(batch) {
    if(!batch.parts.length)return;
    const merged=THREE.BufferGeometryUtils.mergeBufferGeometries(batch.parts,false);
    if(!merged) throw Error("Cannot merge original geometry");
    output.add(new THREE.Mesh(merged,batch.mat));
    batch.parts.forEach(x=>x.dispose());batch.parts=[];batch.vertices=0;
  }
  g.traverse(o=>{
    if (!o.isMesh || !visible(o) || !o.geometry?.attributes?.position) return;
    const base=o.geometry, materials=Array.isArray(o.material)?o.material:[o.material];
    const subsets=materials.length>1&&base.groups.length?base.groups:[{start:0,count:base.index?.count??base.attributes.position.count,materialIndex:0}];
    geometry.add(base);materials.forEach(m=>originalMaterials.add(m));
    const count=o.isInstancedMesh?o.count:1;
    for(let i=0;i<count;i++){
      if(o.isInstancedMesh){o.getMatrixAt(i,instance);world.multiplyMatrices(o.matrixWorld,instance);}else world.copy(o.matrixWorld);
      const determinant=world.determinant();if(!Number.isFinite(determinant)||Math.abs(determinant)<1e-10)continue;
      const tint=!!(o.isInstancedMesh&&o.instanceColor);
      if(tint)o.getColorAt(i,color);
      for(const part of subsets){
        const m=materials[part.materialIndex];if(!m||m.opacity<.025||!m.visible)continue;
        // Extract only the attributes that glTF can import consistently.
        const gg=new THREE.BufferGeometry(),pos=base.attributes.position,n=base.attributes.normal,uv=base.attributes.uv,vc=base.attributes.color;
        const useColor=!!((m.vertexColors&&vc)||tint);
        const batch=matFor(m,useColor);
        const start=part.start, end=Math.min(start+part.count,base.index?.count??pos.count);
        // Compact each material subset; preserve indexed vertices rather than repeating every triangle.
        const remap=new Map(),p=[],nn=[],uu=[],cc=[],ix=[];
        for(let j=start;j+2<end;j+=3){
          const tri=[j,j+1,j+2];if(determinant<0)[tri[1],tri[2]]=[tri[2],tri[1]];
          for(const k of tri){
            const src=base.index?base.index.getX(k):k;
            let dest=remap.get(src);
            if(dest===undefined){
              dest=p.length/3;remap.set(src,dest);
              p.push(pos.getX(src),pos.getY(src),pos.getZ(src));
              if(n)nn.push(n.getX(src),n.getY(src),n.getZ(src));
              uu.push(uv?uv.getX(src):0,uv?uv.getY(src):0);
              if(useColor)cc.push((m.vertexColors&&vc?vc.getX(src):1)*(tint?color.r:1),(m.vertexColors&&vc?vc.getY(src):1)*(tint?color.g:1),(m.vertexColors&&vc?vc.getZ(src):1)*(tint?color.b:1));
            }
            ix.push(dest);
          }
        }
        if(!ix.length)continue;
        gg.setAttribute("position",new THREE.Float32BufferAttribute(p,3));
        gg.setIndex(ix);
        if(n)gg.setAttribute("normal",new THREE.Float32BufferAttribute(nn,3));else gg.computeVertexNormals();
        gg.setAttribute("uv",new THREE.Float32BufferAttribute(uu,2));
        if(useColor)gg.setAttribute("color",new THREE.Float32BufferAttribute(cc,3));
        gg.applyMatrix4(world);
        batch.parts.push(gg);batch.vertices+=p.length/3;triangles+=ix.length/3;meshes++;
        if(batch.vertices>100000)flush(batch);
      }
    }
  });
  for(const batch of groups.values())flush(batch);
  if(!triangles)throw Error("Empty artwork "+id);
  const binary=await new Promise((resolve,reject)=>{
    const timer=setTimeout(()=>reject(Error("GLB export timed out")),45000);
    try{new THREE.GLTFExporter().parse(output,result=>{clearTimeout(timer);resolve(result);},{binary:true,onlyVisible:true,maxTextureSize:512});}catch(e){clearTimeout(timer);reject(e);}
  });
  const bytes=new Uint8Array(binary);let encoded="";
  for(let i=0;i<bytes.length;i+=16384)encoded+=String.fromCharCode.apply(null,bytes.subarray(i,i+16384));
  output.traverse(o=>{o.geometry?.dispose();});for(const b of groups.values())b.mat.dispose();
  // The original uses shared geometry and textures. Leave them alive and recycle the browser page between batches.
  return {base64:btoa(encoded),triangles,meshes};
};
return;
`;
const pageSource = source.replace(marker, hook+"\n"+marker).replace("<script id=\"bootGuard\">","<script src=\"/three.js\"></script><script id=\"bootGuard\">");
const server = http.createServer((req,res)=>{
  if(req.url==="/three.js"){res.setHeader("Content-Type","text/javascript");res.end(engine);}
  else{res.setHeader("Content-Type","text/html; charset=utf-8");res.end(pageSource);}
});
const priority=["ramp","bakeryTube","curR","long","gingerHouse","mini","gumdropSpringWorks","citySwitchyard","chocolateJump","festiveReindeerRidge","lighthouseHelix","nsTheodore","chocolateKitchenTube","toyAssemblyTube","giftWrappingTube","marshmallowFalls","waferFalls","candyPressLine","wgate","whirl","twinrail","glass45L","glass45R","curL","flat","bendR","bendL","tube","railCandyStraight","noelPostOffice","nsTidalDrop","nsChurchPass","alpineGlacierBend","railRockiesTrestle","donutSpiral","midnightStraight","toyTrain","toyBearTurnR","hearthWhirl","candyDispenser","railL","railR"];
(async()=>{
  await new Promise(resolve=>server.listen(0,"127.0.0.1",resolve));
  const url="http://127.0.0.1:"+server.address().port;
  const browser=await chromium.launch({headless:true,args:["--no-sandbox","--use-angle=swiftshader","--enable-unsafe-swiftshader","--disable-dev-shm-usage"]});
  const manifest={};
  let page, startupFailures=0, totalBytes=0;
  async function newPage(){
    if(page)await page.close();
    page=await browser.newPage({viewport:{width:430,height:860},deviceScaleFactor:1,isMobile:true,hasTouch:true});
    page.on("pageerror",e=>console.log("Browser error:",String(e)));
    await page.goto(url,{waitUntil:"domcontentloaded",timeout:60000});
    await page.waitForFunction(()=>typeof window.__funnelBakePiece==="function",{},{timeout:45000});
    await page.addScriptTag({path:require.resolve("three/examples/js/utils/BufferGeometryUtils.js")});
    await page.addScriptTag({path:require.resolve("three/examples/js/exporters/GLTFExporter.js")});
  }
  try{
    for(let i=0;i<priority.length;i++){
      const id=priority[i],filename=path.join(root,id+".glb");
      if(!fs.existsSync("game/data/"+id+".json"))continue;
      try{
        if(!page||i%5===0){try{await newPage();startupFailures=0;}catch(e){startupFailures++;if(startupFailures>=2)throw Error("Original workshop startup repeatedly failed: "+e);throw e;}}
        const result=await page.evaluate(id=>window.__funnelBakePiece(id),id);
        const bytes=Buffer.from(result.base64,"base64");
        if(bytes.toString("ascii",0,4)!=="glTF")throw Error("Invalid GLB");
        const temp=fs.mkdtempSync(path.join(os.tmpdir(),"funnel-glb-"));
        let optimized=bytes;
        try {
          const raw=path.join(temp,"raw.glb"), out=path.join(temp,"packed.glb");
          fs.writeFileSync(raw,bytes);
          // Preserve smaller decorative details at a gentler ratio, while simplifying only
          // exceptionally heavy pieces. Standard float attributes avoid importer extensions.
          const ratio=bytes.length>24*1024*1024?"0.35":bytes.length>10*1024*1024?"0.55":"0.8";
          execFileSync(process.env.GLTFPACK||"/tmp/funnel-art/node_modules/.bin/gltfpack",["-i",raw,"-o",out,"-si",ratio,"-noq"],{timeout:90000,stdio:"pipe"});
          const packed=fs.readFileSync(out);
          if(packed.length<optimized.length&&packed.toString("ascii",0,4)==="glTF")optimized=packed;
        }catch(e){console.warn("Optimization fallback",id,String(e).slice(0,350));}finally{fs.rmSync(temp,{recursive:true,force:true});}
        if(optimized.length>16*1024*1024)throw Error("Artwork exceeds mobile model budget after optimization ("+optimized.length+" bytes)");
        if(totalBytes+optimized.length>96*1024*1024){console.log("Mobile art budget reached; deferring",id);continue;}
        fs.writeFileSync(filename,optimized);totalBytes+=optimized.length;
        manifest[id]={bytes:optimized.length,sourceBytes:bytes.length,sourceTriangles:result.triangles};
        console.log("BAKED",id,optimized.length,"from",bytes.length,result.triangles);
      }catch(err){console.error("BAKE SKIPPED",id,String(err));if(page){await page.close().catch(()=>{});page=null;}if(startupFailures>=2)break;}
    }
    fs.writeFileSync(path.join(root,"manifest.json"),JSON.stringify(manifest,null,2));
    if(!Object.keys(manifest).length)throw Error("No original piece artwork was exported");
    console.log("Original artwork exported:",Object.keys(manifest).length);
  }finally{await browser.close();server.close();}
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
