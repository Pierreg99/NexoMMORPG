(function () {
'use strict';
var canvas=document.getElementById('world'), errorBox=document.getElementById('error');
function fail(message){errorBox.textContent=message;errorBox.style.display='block';document.getElementById('fps').textContent='WebGL nicht verfügbar';}
var gl=canvas.getContext('webgl2',{antialias:true,alpha:false,powerPreference:'high-performance'});
if(!gl){fail('Dieser Prototyp benötigt WebGL 2. Bitte verwende einen aktuellen Browser mit aktivierter Hardwarebeschleunigung.');return;}
var VERT='#version 300 es\nprecision highp float;\nin vec3 position;in vec3 normal;uniform mat4 uModel,uView,uProj;out vec3 vNormal;out float vDepth;void main(){vec4 p=uView*uModel*vec4(position,1.);gl_Position=uProj*p;vDepth=-p.z;vNormal=mat3(uModel)*normal;}';
var FRAG='#version 300 es\nprecision highp float;\nin vec3 vNormal;in float vDepth;uniform vec3 uColor;out vec4 outputColor;void main(){vec3 n=normalize(vNormal);float lambert=max(dot(n,normalize(vec3(.4,.9,.5))),0.);vec3 lit=uColor*(.34+.7*lambert);float fog=clamp((vDepth-15.)/55.,0.,.86);outputColor=vec4(mix(lit,vec3(.052,.115,.19),fog),1.);}';
function compile(type,src){var shader=gl.createShader(type);gl.shaderSource(shader,src);gl.compileShader(shader);if(!gl.getShaderParameter(shader,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(shader));return shader;}
var program;
try{program=gl.createProgram();gl.attachShader(program,compile(gl.VERTEX_SHADER,VERT));gl.attachShader(program,compile(gl.FRAGMENT_SHADER,FRAG));gl.linkProgram(program);if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(program));}catch(e){fail('3D-Shader konnte nicht gestartet werden: '+e.message);return;}
gl.useProgram(program);gl.enable(gl.DEPTH_TEST);
var loc={pos:gl.getAttribLocation(program,'position'),norm:gl.getAttribLocation(program,'normal'),model:gl.getUniformLocation(program,'uModel'),view:gl.getUniformLocation(program,'uView'),proj:gl.getUniformLocation(program,'uProj'),color:gl.getUniformLocation(program,'uColor')};
function cube(){
var p=[],n=[],idx=[];var faces=[
[[0,0,1],[-.5,-.5,.5],[.5,-.5,.5],[.5,.5,.5],[-.5,.5,.5]],
[[0,0,-1],[.5,-.5,-.5],[-.5,-.5,-.5],[-.5,.5,-.5],[.5,.5,-.5]],
[[1,0,0],[.5,-.5,.5],[.5,-.5,-.5],[.5,.5,-.5],[.5,.5,.5]],
[[-1,0,0],[-.5,-.5,-.5],[-.5,-.5,.5],[-.5,.5,.5],[-.5,.5,-.5]],
[[0,1,0],[-.5,.5,.5],[.5,.5,.5],[.5,.5,-.5],[-.5,.5,-.5]],
[[0,-1,0],[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5]]];
faces.forEach(function(f){var k=p.length/3;for(var i=1;i<5;i++){p.push.apply(p,f[i]);n.push.apply(n,f[0]);}idx.push(k,k+1,k+2,k,k+2,k+3);});return {p:p,n:n,i:idx};}
function sphere(){var p=[],n=[],idx=[],steps=20,rings=12;for(var y=0;y<=rings;y++){var v=Math.PI*y/rings;for(var x=0;x<=steps;x++){var u=2*Math.PI*x/steps,px=Math.sin(v)*Math.cos(u),py=Math.cos(v),pz=Math.sin(v)*Math.sin(u);p.push(px,py,pz);n.push(px,py,pz);}}for(var j=0;j<rings;j++)for(var i=0;i<steps;i++){var a=j*(steps+1)+i,b=a+steps+1;idx.push(a,b,a+1,a+1,b,b+1);}return {p:p,n:n,i:idx};}
function cone(){var p=[0,.5,0],n=[0,1,0],idx=[],steps=22;for(var i=0;i<=steps;i++){var a=i*Math.PI*2/steps;p.push(Math.cos(a)*.5,-.5,Math.sin(a)*.5);n.push(Math.cos(a),.45,Math.sin(a));}for(var t=1;t<=steps;t++)idx.push(0,t,t+1);return {p:p,n:n,i:idx};}
function upload(g){var v=[],i;for(i=0;i<g.p.length/3;i++)v.push(g.p[i*3],g.p[i*3+1],g.p[i*3+2],g.n[i*3],g.n[i*3+1],g.n[i*3+2]);var vao=gl.createVertexArray();gl.bindVertexArray(vao);gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(v),gl.STATIC_DRAW);gl.enableVertexAttribArray(loc.pos);gl.vertexAttribPointer(loc.pos,3,gl.FLOAT,false,24,0);gl.enableVertexAttribArray(loc.norm);gl.vertexAttribPointer(loc.norm,3,gl.FLOAT,false,24,12);gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,new Uint16Array(g.i),gl.STATIC_DRAW);gl.bindVertexArray(null);return {vao:vao,len:g.i.length};}
var meshes={box:upload(cube()),ball:upload(sphere()),cone:upload(cone())};
function mul(a,b){var o=new Float32Array(16);for(var c=0;c<4;c++)for(var r=0;r<4;r++)for(var k=0;k<4;k++)o[c*4+r]+=a[k*4+r]*b[c*4+k];return o;}
function translate(x,y,z){var a=ident();a[12]=x;a[13]=y;a[14]=z;return a;}
function scale(x,y,z){var a=ident();a[0]=x;a[5]=y;a[10]=z;return a;}
function rotate(y){var a=ident(),c=Math.cos(y),s=Math.sin(y);a[0]=c;a[2]=-s;a[8]=s;a[10]=c;return a;}
function ident(){var a=new Float32Array(16);a[0]=a[5]=a[10]=a[15]=1;return a;}
function perspective(fovy,aspect,near,far){var f=1/Math.tan(fovy/2),a=new Float32Array(16);a[0]=f/aspect;a[5]=f;a[10]=(far+near)/(near-far);a[11]=-1;a[14]=2*far*near/(near-far);return a;}
function norm(v){var m=Math.hypot(v[0],v[1],v[2])||1;return v.map(function(c){return c/m;});}
function cross(a,b){return [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];}
function dot(a,b){return a[0]*b[0]+a[1]*b[1]+a[2]*b[2];}
function look(eye,target){var z=norm(eye.map(function(v,i){return v-target[i];})),x=norm(cross([0,1,0],z)),y=cross(z,x);return new Float32Array([x[0],y[0],z[0],0,x[1],y[1],z[1],0,x[2],y[2],z[2],0,-dot(x,eye),-dot(y,eye),-dot(z,eye),1]);}
function rgb(hex){return [1,3,5].map(function(i){return parseInt(hex.slice(i,i+2),16)/255;});}
function draw(mesh,col,x,y,z,sx,sy,sz,rot,parent){var m=mul(mul(translate(x,y,z),rotate(rot||0)),scale(sx,sy,sz));if(parent)m=mul(parent,m);gl.uniformMatrix4fv(loc.model,false,m);gl.uniform3fv(loc.color,rgb(col));gl.bindVertexArray(meshes[mesh].vao);gl.drawElements(gl.TRIANGLES,meshes[mesh].len,gl.UNSIGNED_SHORT,0);}
var skins=[
{id:'nexus',title:'Nexus Scout',base:'#32c9de',secondary:'#284c7d',trim:'#e0edf2',glow:'#5af0fc'},
{id:'ember',title:'Ember Warden',base:'#e85d6d',secondary:'#60283e',trim:'#eebd81',glow:'#ff9770'},
{id:'tide',title:'Tide Mystic',base:'#5b90ea',secondary:'#653aaa',trim:'#e0e4fc',glow:'#61ebdc'},
{id:'shade',title:'Shadow Seeker',base:'#8d69d9',secondary:'#25263e',trim:'#d19dde',glow:'#ff6da8'}
];var active=0,skinPanel=document.getElementById('skins');
skins.forEach(function(s,i){var btn=document.createElement('button');btn.className='skin';btn.dataset.index=i;btn.setAttribute('aria-pressed',i===0?'true':'false');var swatch=document.createElement('i');swatch.style.background=s.glow;btn.appendChild(swatch);btn.appendChild(document.createTextNode(s.title));btn.addEventListener('click',function(){active=i;Array.prototype.forEach.call(skinPanel.children,function(b,j){b.setAttribute('aria-pressed',i===j?'true':'false');});});skinPanel.appendChild(btn);});
var keys={},player={x:0,z:2,facing:0},cam={angle:.76,distance:15,drag:false,lastX:0},last=0,elapsed=0,frames=0;
document.addEventListener('keydown',function(e){if(['KeyW','KeyA','KeyS','KeyD','ArrowUp','ArrowDown','ArrowLeft','ArrowRight','ShiftLeft','ShiftRight'].includes(e.code)){keys[e.code]=true;e.preventDefault();}});
document.addEventListener('keyup',function(e){keys[e.code]=false;});
window.addEventListener('blur',function(){keys={};cam.drag=false;});
canvas.addEventListener('pointerdown',function(e){cam.drag=true;cam.lastX=e.clientX;canvas.setPointerCapture(e.pointerId);});
canvas.addEventListener('pointermove',function(e){if(cam.drag){cam.angle+=(e.clientX-cam.lastX)*.009;cam.lastX=e.clientX;}});
canvas.addEventListener('pointerup',function(){cam.drag=false;});
canvas.addEventListener('pointercancel',function(){cam.drag=false;});
canvas.addEventListener('wheel',function(e){e.preventDefault();cam.distance=Math.min(25,Math.max(7,cam.distance+e.deltaY*.012));},{passive:false});
document.querySelectorAll('[data-key]').forEach(function(b){var code=b.dataset.key;b.addEventListener('pointerdown',function(e){e.preventDefault();b.setPointerCapture(e.pointerId);keys[code]=true;});['pointerup','pointercancel','lostpointercapture'].forEach(function(event){b.addEventListener(event,function(){keys[code]=false;});});});
function landmark(){
draw('box','#274b52',0,-.46,0,75,.9,75,0);draw('box','#1d3446',0,-.02,-9,15,.08,7,0);
for(var i=0;i<25;i++){var a=i*2.399,r=9+Math.sqrt(i)*4,x=Math.cos(a)*r,z=Math.sin(a)*r,green=i%3===0?'#1a8176':i%3===1?'#23786c':'#285a68';
draw('cone',green,x,2.1,z,2.4,5.1,2.4,0);draw('box','#4e4644',x,.33,z,.43,1.2,.43,0);}
for(var j=0;j<14;j++){var theta=j*4.42,rad=12+(j%5)*3;draw('cone',j%3===0?'#455a80':'#56677e',Math.sin(theta)*rad,2.9,Math.cos(theta)*rad,5,6,5,0);}
draw('box','#4c6d7e',0,2,-8,1.1,4,1.1,0);draw('box','#4c6d7e',5,2,-8,1.1,4,1.1,0);draw('box','#6b8dac',2.5,4.1,-8,6,.8,1.1,0);
draw('box','#59d4e3',2.5,1.9,-8,.07,3.3,.1,0);draw('ball','#6beefa',2.5,3.25,-8,.42,.68,.42,0);
for(var t=0;t<16;t++){var a=t*Math.PI*2/16;draw('ball',t%2?'#2f8497':'#48d8ed',2.5+Math.cos(a)*1.45,2.2+Math.sin(a)*1.45,-8,.14,.14,.14,0);}
draw('box','#365f70',-5,.7,-3,2.1,1.4,2.1,0);draw('cone','#8795ad',-5,2,-3,2.6,2.1,2.6,0);
}
function avatar(time,moving){var skin=skins[active],parent=mul(translate(player.x,0,player.z),rotate(player.facing)),step=moving?Math.sin(time*10)*.12:0,bob=moving?Math.abs(Math.sin(time*10))*.06:Math.sin(time*2)*.025;
draw('ball','#111c2f',0,.07,0,.65,.06,.45,0,parent);
draw('box',skin.secondary,-.23,.48+step,0,.28,.83,.36,0,parent);draw('box',skin.secondary,.23,.48-step,0,.28,.83,.36,0,parent);
draw('box','#172a38',-.23,.14+step,-.1,.34,.23,.54,0,parent);draw('box','#172a38',.23,.14-step,-.1,.34,.23,.54,0,parent);
draw('box',skin.base,0,1.37+bob,0,.8,1.1,.49,0,parent);
draw('box',skin.trim,0,1.68+bob,-.27,.36,.26,.06,0,parent);
draw('ball','#d9b9a8',0,2.25+bob,0,.36,.38,.32,0,parent);
draw('box',skin.secondary,0,2.53+bob,.09,.79,.18,.66,0,parent);
draw('box',skin.secondary,-.55,1.44+bob+step,0,.28,.84,.34,0,parent);draw('box',skin.secondary,.55,1.44+bob-step,0,.28,.84,.34,0,parent);
draw('ball',skin.glow,0,1.45+bob,-.29,.13,.13,.08,0,parent);
draw('ball','#171d38',-.13,2.29+bob,-.3,.035,.04,.04,0,parent);draw('ball','#171d38',.13,2.29+bob,-.3,.035,.04,.04,0,parent);
}
function animate(now){if(!document.body.contains(canvas))return;var time=now*.001,dt=Math.min((now-last)/1000||.016,.05);last=now;
var x=(keys.KeyD||keys.ArrowRight?1:0)-(keys.KeyA||keys.ArrowLeft?1:0),z=(keys.KeyS||keys.ArrowDown?1:0)-(keys.KeyW||keys.ArrowUp?1:0),moving=x!==0||z!==0;if(moving){var len=Math.hypot(x,z),speed=(keys.ShiftLeft||keys.ShiftRight)?6.8:3.2;player.x=Math.max(-16,Math.min(16,player.x+x/len*dt*speed));player.z=Math.max(-15,Math.min(15,player.z+z/len*dt*speed));player.facing=Math.atan2(-x,-z);}
var dpr=Math.min(window.devicePixelRatio||1,2),width=Math.floor(canvas.clientWidth*dpr),height=Math.floor(canvas.clientHeight*dpr);if(canvas.width!==width||canvas.height!==height){canvas.width=width;canvas.height=height;gl.viewport(0,0,width,height);}
gl.clearColor(.052,.115,.19,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);
gl.uniformMatrix4fv(loc.proj,false,perspective(.91,width/Math.max(height,1),.05,160));
var lookTarget=[player.x,1.15,player.z],eye=[player.x+Math.sin(cam.angle)*cam.distance,cam.distance*.65+1,player.z+Math.cos(cam.angle)*cam.distance];gl.uniformMatrix4fv(loc.view,false,look(eye,lookTarget));
landmark();avatar(time,moving);
frames++;elapsed+=dt;if(elapsed>=.75){document.getElementById('fps').textContent=Math.round(frames/elapsed)+' FPS · Local scene';frames=0;elapsed=0;}
requestAnimationFrame(animate);}
requestAnimationFrame(animate);
})();
