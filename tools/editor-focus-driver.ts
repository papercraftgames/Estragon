/** Opt-in Linux/X11 fixture controller, never a product process or watcher. */
import fs from 'node:fs';
import path from 'node:path';
import {execFileSync,spawn} from 'node:child_process';
export async function driveFocus(project:string,out:string,signal:AbortSignal){
 const helper=spawn('xmessage',['-name','EstragonFocusControl','Separate application for native focus proof'],{stdio:'ignore'});
 const wait=(ms:number)=>new Promise(resolve=>setTimeout(resolve,ms));
 const x=(args:string[])=>execFileSync('xdotool',args,{encoding:'utf8',timeout:5000}).trim();
 const trace:unknown[]=[];let cycle=0;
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
     if(actualOut!==control||actualIn!==editor)throw Error('Native X focus did not reach expected window');
     fs.writeFileSync(path.join(project,'focus-ack-'+cycle),'actual X11 focus completed');
     fs.writeFileSync(path.join(out,'x11-focus.json'),JSON.stringify(trace,null,2));
    }
   }
   const result=path.join(project,'edit-perf.json');
   if(fs.existsSync(result)&&JSON.parse(fs.readFileSync(result,'utf8')).ok!==undefined)return;
   await wait(100);
  }
  throw Error('Focus controller timed out');
 }catch(error){fs.writeFileSync(path.join(out,'focus-controller-error.txt'),String(error));throw error;}finally{helper.kill();}
}
