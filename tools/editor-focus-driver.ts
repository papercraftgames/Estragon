/** Opt-in Linux/X11 fixture controller, never a product process or watcher. */
import fs from 'node:fs';
import path from 'node:path';
import {execFileSync,spawn} from 'node:child_process';
export async function driveFocus(project:string,out:string,signal:AbortSignal){
 const helper=spawn('xmessage',['-name','EstragonFocusControl','Separate application for native focus proof'],{stdio:'ignore'});
 const wait=(ms:number)=>new Promise(resolve=>setTimeout(resolve,ms));
 const x=(args:string[])=>execFileSync('xdotool',args,{encoding:'utf8',timeout:5000}).trim();
 const trace:unknown[]=[];let cycle=0,disk=0;
 try{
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
     x(['windowfocus','--sync',control]);await wait(300);
     const actualOut=x(['getwindowfocus']);
     x(['windowfocus','--sync',editor]);await wait(100);
     const actualIn=x(['getwindowfocus']);
     trace.push({...current,editor,control,actualOut,actualIn,controller_ms:performance.now()-start});
     fs.writeFileSync(path.join(out,'x11-focus.json'),JSON.stringify(trace,null,2));
     const inPid=x(['getwindowpid',actualIn]);
     const outPid=x(['getwindowpid',actualOut]);
     if(outPid!==String(helper.pid)||inPid!==String(current.pid))throw Error('Native X focus did not reach expected application: '+JSON.stringify(trace.at(-1)));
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
 }catch(error){fs.writeFileSync(path.join(out,'focus-controller-error.txt'),String(error));throw error;}finally{helper.kill();}
}
