/** Opt-in Linux/X11 fixture controller, never a product process or watcher. */
import fs from 'node:fs';
import path from 'node:path';
import {execFileSync,spawn} from 'node:child_process';
export async function driveFocus(project:string,out:string,signal:AbortSignal){
 const manager=spawn('openbox',['--sm-disable'],{stdio:'ignore'});
 const helper=spawn('xmessage',['-name','EstragonFocusControl','Separate application for native focus proof'],{stdio:'ignore'});
 const wait=(ms:number)=>new Promise(resolve=>setTimeout(resolve,ms));
 const x=(args:string[])=>execFileSync('xdotool',args,{encoding:'utf8',timeout:5000}).trim();
 const ancestry=(window:string,owner:string,pid:string)=>{
  const chain:string[]=[window];
  for(let depth=0;depth<12;depth++){
   if(chain.at(-1)===owner)return chain;
   // Native Godot popups can be separate WM-managed top levels, rather
   // than descendants of the editor's main X window. Authenticate them.
   try{
    const ownerPid=execFileSync('xdotool',['getwindowpid',chain.at(-1)!],{encoding:'utf8',timeout:5000,stdio:['ignore','pipe','ignore']}).trim();
    if(ownerPid===pid){chain.push('pid:'+ownerPid);return chain;}
   }catch{}
   const properties=execFileSync('xprop',['-id',chain.at(-1)!,'WM_TRANSIENT_FOR'],{encoding:'utf8',timeout:5000});
   const transient=/window id # (0x[0-9a-f]+)/i.exec(properties)?.[1];
   if(transient){const next=String(Number.parseInt(transient,16));if(next!=='0'&&!chain.includes(next)){chain.push(next);continue;}}
   const info=execFileSync('xwininfo',['-id',chain.at(-1)!,'-tree'],{encoding:'utf8',timeout:5000});
   const parent=/Parent window id: (0x[0-9a-f]+)/i.exec(info)?.[1];
   if(!parent)break;
   const next=String(Number.parseInt(parent,16));if(next==='0'||chain.includes(next))break;chain.push(next);
  }
  throw Error('Native focus is outside expected application window: '+JSON.stringify({chain,owner}));
 };
 const activate=async(owner:string,pid:string,dwell:number)=>{
  // --sync waits for one exact top-level to become active and can hang
  // when the application legitimately activates a modal/transient window.
  for(let attempt=0;attempt<3;attempt++){
   x(['windowactivate',owner]);
   for(let poll=0;poll<20;poll++){
    await wait(50);const actual=x(['getwindowfocus']);
    try{ancestry(actual,owner,pid);}catch{continue;}
    await wait(dwell);const stable=x(['getwindowfocus']);
    try{return {actual:stable,chain:ancestry(stable,owner,pid)};}catch{break;}
   }
  }
  throw Error('Native application focus did not settle: '+JSON.stringify({owner,pid}));
 };
 const trace:unknown[]=[];let cycle=0,disk=0;
 try{
  await wait(600);
  for(let elapsed=0;elapsed<580000;elapsed+=100){
   if(signal.aborted)return;
   const request=path.join(project,'focus-request.json');
   if(fs.existsSync(request)){
    const current=JSON.parse(fs.readFileSync(request,'utf8'));
    if(current.cycle>cycle){
     cycle=current.cycle;
     const editor=x(['search','--onlyvisible','--pid',String(current.pid)]).split('\n')[0]!;
     const control=x(['search','--name','EstragonFocusControl']).split('\n')[0]!;
     const start=performance.now();
     const out_wall_us=Date.now()*1000;
     x(['mousemove','--window',control,'10','10']);
     const outside=await activate(control,String(helper.pid),300);
     const actualOut=outside.actual;
     const in_wall_us=Date.now()*1000;
     const inside=await activate(editor,String(current.pid),100);
     x(['mousemove','--window',editor,'10','10']);
     const actualIn=inside.actual;
     trace.push({...current,editor,control,actualOut,actualIn,out_wall_us,in_wall_us,controller_ms:performance.now()-start});
     fs.writeFileSync(path.join(out,'x11-focus.json'),JSON.stringify(trace,null,2));
     const outAncestors=outside.chain,inAncestors=inside.chain;
     Object.assign(trace.at(-1) as object,{outAncestors,inAncestors});
     fs.writeFileSync(path.join(out,'x11-focus.json'),JSON.stringify(trace,null,2));
     fs.writeFileSync(path.join(project,'focus-ack-'+cycle),'actual X11 focus completed');
    }
   }
   const diskRequest=path.join(project,'disk-request.json');
   if(fs.existsSync(diskRequest)){
    const request=JSON.parse(fs.readFileSync(diskRequest,'utf8'));
    if(request.id>disk){
     disk=request.id;const file=path.resolve(project,request.path);
     if(!file.startsWith(path.resolve(project)+path.sep))throw Error('Fixture disk path escaped sandbox');
     const before=fs.existsSync(file)?fs.statSync(file):null;
     if(request.text===null)fs.rmSync(file,{force:true});
     else{fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,request.text);if(before&&request.same_mtime)fs.utimesSync(file,before.atime,before.mtime);}
     fs.writeFileSync(path.join(project,'disk-ack-'+disk),JSON.stringify({same_mtime:request.same_mtime,before_mtime:before?.mtimeMs,after_mtime:fs.existsSync(file)?fs.statSync(file).mtimeMs:null}));
    }
   }
   const result=path.join(project,'edit-perf.json');
   if(fs.existsSync(result)&&JSON.parse(fs.readFileSync(result,'utf8')).ok!==undefined)return;
   await wait(100);
  }
  throw Error('Focus controller timed out');
 }catch(error){fs.writeFileSync(path.join(out,'focus-controller-error.txt'),String(error));throw error;}finally{helper.kill();manager.kill();}
}
