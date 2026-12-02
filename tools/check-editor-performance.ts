/** EDIT-PERF real stock editor before/after interactions. Never routine CI. */
import fs from 'node:fs';
import path from 'node:path';
import {driveFocus} from './editor-focus-driver.ts';
import {ROOT,parseCLI,newSandbox,runCommand,writeJSON,sha256,indexProject,gitHead,gitDirty,ERROR} from './compat-kit.ts';
import {buttonImportsPackage} from './button-imports-package.ts';
const formatting=process.argv.includes('--format'),formatSavedOnly=process.argv.includes('--format-saved-only'),elementPath=process.argv.includes('--element-path');
if(formatSavedOnly&&!formatting)throw Error('--format-saved-only requires --format');
const focus=formatting||process.argv.includes('--focus'),controlGd=process.argv.includes('--control-gd');
const baseline=process.argv.includes('--baseline'),disabled=process.argv.includes('--disabled'),keysOnly=process.argv.includes('--keys-only');
if(controlGd&&(!focus||!disabled||!baseline))throw Error('--control-gd requires --focus --disabled --baseline');
const referenceIndex=process.argv.indexOf('--reference-package');
const reference=referenceIndex<0?null:process.argv[referenceIndex+1];
if(referenceIndex>=0&&(!baseline||!reference||!path.isAbsolute(reference)))throw Error('Absolute reference package manifest requires --baseline');
const options=parseCLI(process.argv.slice(2).filter((arg,index)=>!['--baseline','--disabled','--keys-only','--focus','--control-gd','--format','--format-saved-only','--element-path'].includes(arg)&&index+2!==referenceIndex&&index+2!==referenceIndex+1));
if(process.platform!=='linux')throw Error('Approved Linux engines only');
fs.mkdirSync(options.output,{recursive:true});
const packed=reference?{manifest:JSON.parse(fs.readFileSync(reference,'utf8')),tarball:path.join(path.dirname(reference),'editor-performance-dev.tgz')}:buttonImportsPackage(path.join(options.output,'packed'),'editor-performance');
if(reference&&sha256(packed.tarball)!==packed.manifest.tarball_sha256)throw Error('Reference tarball hash mismatch');
writeJSON(path.join(options.output,'payload-manifest.json'),packed.manifest);
for(const selection of options.engines){
 const box=newSandbox(selection),out=path.join(options.output,selection.label),results:Record<string,any>={};fs.mkdirSync(out,{recursive:true});
 try{
  async function run(name:string,args:string[],marker?:string,env=box.env){
   const logFile=path.join(out,name+'.log');
   const editing=name.startsWith('editor'),expected=elementPath&&editing;
   const result=await runCommand(args,name==='install'?box.project:box.workspace,env,logFile,marker,{timeout:editing?600000:120000,abortOnError:!expected,expectedErrors:expected});
   if(expected){
    let bracket=false,starts=0,count=0;const unexpected:string[]=[];
    for(const line of fs.readFileSync(logFile,'utf8').split(/\r?\n/)){
     if(line==='E247_EXPECTED_PLAY_REJECTION_BEGIN'){bracket=true;starts++;}
     else if(line==='E247_EXPECTED_PLAY_REJECTION_END')bracket=false;
     else if(ERROR.test(line)){
      if(bracket&&line==='ERROR: An EditorPlugin build callback failed.')count++;
      else unexpected.push(line);
     }
    }
    if(bracket||starts!==(name==='editor'?2:0)||count!==starts||unexpected.length){result.status='FAIL';result.reason='Unexpected lifecycle diagnostics '+JSON.stringify({bracket,starts,count,unexpected});}
   }
   results[name]=result;writeJSON(path.join(out,'results.json'),results);process.stdout.write(fs.readFileSync(logFile,'utf8'));
   if(editing&&fs.existsSync(path.join(box.project,'edit-perf.json')))fs.copyFileSync(path.join(box.project,'edit-perf.json'),path.join(out,name==='editor'?'interactions.json':'restart-interactions.json'));
   if(result.status!=='PASS')throw Error(name+' failed '+JSON.stringify(result));
  }
  fs.mkdirSync(box.project,{recursive:true});writeJSON(path.join(box.project,'package.json'),{name:'editor-performance-consumer',private:true,packageManager:'yarn@1.22.22'});
  await run('install',['corepack','yarn@1.22.22','add','--offline','--exact','--ignore-scripts','--non-interactive','--cache-folder',path.join(box.workspace,'cache'),'file:'+packed.tarball],undefined,process.env);
  const addon='node_modules/@papercraftgames/estragon/addons/estragon';
  fs.mkdirSync(path.join(box.project,'tests/editor_performance'),{recursive:true});
  for(const name of ['editor.gd','editor.gd.uid','plugin.cfg'])fs.writeFileSync(path.join(box.project,'tests/editor_performance',name),fs.readFileSync(path.join(ROOT,'tests/editor_performance',name),'utf8').replaceAll('res://addons/estragon','res://'+addon));
  if(focus){
   fs.mkdirSync(path.join(box.project,'tests/editor_refocus'),{recursive:true});
   for(const name of ['editor.gd','editor.gd.uid','plugin.cfg'])fs.writeFileSync(path.join(box.project,'tests/editor_refocus',name),fs.readFileSync(path.join(ROOT,'tests/editor_refocus',name),'utf8').replaceAll('res://addons/estragon','res://'+addon));
  }
  if(formatting){
   fs.mkdirSync(path.join(box.project,'tests/editor_format_performance'),{recursive:true});
   for(const name of ['editor.gd','editor.gd.uid','plugin.cfg'])fs.writeFileSync(path.join(box.project,'tests/editor_format_performance',name),fs.readFileSync(path.join(ROOT,'tests/editor_format_performance',name),'utf8').replaceAll('res://addons/estragon','res://'+addon));
  }
  if(elementPath){
   fs.mkdirSync(path.join(box.project,'tests/element_path'),{recursive:true});
   for(const name of ['editor.gd','editor.gd.uid','plugin.cfg'])fs.writeFileSync(path.join(box.project,'tests/element_path',name),fs.readFileSync(path.join(ROOT,'tests/element_path',name),'utf8').replaceAll('res://addons/estragon','res://'+addon));
  }
  fs.mkdirSync(path.join(box.project,'app'),{recursive:true});
  let counter=fs.readFileSync(path.join(ROOT,'examples/counter/Counter.gogo'),'utf8').replaceAll('../../../addons/estragon','../../'+addon);
  if(elementPath){
   counter=counter.replace('write_proof.call_deferred()','_e247_proof.call_deferred()')+`
func _e247_proof() -> void:
    for frame in range(12): await get_tree().process_frame
    var retained = ui
    var button = ui.get_node("Panel/Actions/Increment")
    var point = button.get_global_transform_with_canvas() * (button.layout_size * 0.5)
    for down in [true,false]:
        var event = InputEventMouseButton.new()
        event.position = point
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = down
        Input.parse_input_event(event)
        for frame in range(4): await get_tree().process_frame
    await RenderingServer.frame_post_draw
    get_viewport().get_texture().get_image().save_png("res://element-path-game.png")
    var file = FileAccess.open("res://.godot/c3-play.json",FileAccess.WRITE)
    file.store_string(JSON.stringify({"count":count,"text":ui.get_node("Panel/Count").text,"native":ui.get_layout_root()==ui,"retained":ui==retained and ui.get_node("Panel/Actions/Increment")==button}))
    file.close()
`;
   fs.mkdirSync(path.join(box.project,'app/generated'),{recursive:true});
   fs.copyFileSync(path.join(ROOT,'examples/counter/generated/Counter.gd.uid'),path.join(box.project,'app/generated/Counter.gd.uid'));
  }
  fs.writeFileSync(path.join(box.project,'app/Counter.gogo'),counter);
  const large='extends Node2D\nconst Element = preload("res://'+addon+'/runtime/composition/element.gd")\nconst Entry = preload("res://'+addon+'/runtime/node/estragon_2d.gd")\nconst Text = preload("res://'+addon+'/runtime/node/text.gd")\n@bindable var count: int = 0\nfunc increment(): count += 1\nfunc helper(value: String) -> String: return value\nfunc build_view() -> Element:\n    return <Entry direction="column">\n'+Array.from({length:elementPath?1:240},(_,i)=>'        <Text name="Row'+i+'" text={str(self.count)} />').join('\n')+'\n    </Entry>\n';
  fs.writeFileSync(path.join(box.project,'app/Large.gogo'),large);
  fs.writeFileSync(path.join(box.project,'app/Dep.gogo'),'extends RefCounted\nvar saved_field: String = "saved"\n');
  if(focus){
   fs.writeFileSync(path.join(box.project,'app/External.gd'),'extends RefCounted\nvar field: int = 1\n');
   fs.writeFileSync(path.join(box.project,'app/data.tres'),'[gd_resource type="Resource" format=3]\n[resource]\nresource_name="first"\n');
   fs.writeFileSync(path.join(box.project,'app/inline.tres'),'[gd_resource type="Resource" format=3]\n[resource]\nresource_name="inline-first"\n');
   fs.writeFileSync(path.join(box.project,'app/Model.gogo'),'extends RefCounted\nconst External=preload("../External.gd")\nconst Data=preload("../data.tres")\nvar external: External = External.new()\nvar value: int = 1\n');
  }
  if(elementPath){
   fs.writeFileSync(path.join(box.project,'app/Base.gogo'),'extends Node2D\nfunc base_view(): return <Node />\n');
   fs.writeFileSync(path.join(box.project,'app/Derived.gogo'),'extends "Base.gd"\nfunc derived_view(): return <Node />\n');
  }
  fs.writeFileSync(path.join(box.project,'app/ordinary.gd'),'extends Node2D\n'+large.split('\n').map(line=>'# '+line).join('\n'));
  fs.writeFileSync(path.join(box.project,'project.godot'),'config_version=5\n[application]\nconfig/name="EDIT-PERF isolated editor"\nconfig/features=PackedStringArray("4.0", "GL Compatibility")\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n');
  writeJSON(path.join(box.project,'gogo.config.json'),{version:1,source_roots:['app']});
  writeJSON(path.join(out,'provenance.json'),{...packed.manifest,engine:box.version,binary_sha256:box.inputHash,command:process.argv,baseline,disabled,focus,formatting,element_path:elementPath,format_saved_only:formatSavedOnly,control_gd:controlGd,driver_source:gitHead(),reference_package:reference??null,fixtures:{counter_sha256:sha256(path.join(box.project,'app/Counter.gogo')),large_sha256:sha256(path.join(box.project,'app/Large.gogo')),large_bytes:Buffer.byteLength(large),large_lines:large.split('\n').length}});
  if(elementPath){
   fs.mkdirSync(path.join(box.project,'tests/native_compiler'),{recursive:true});
   for(const name of ['frontend.gd','frontend.gd.uid'])fs.writeFileSync(path.join(box.project,'tests/native_compiler',name),fs.readFileSync(path.join(ROOT,'tests/native_compiler',name),'utf8').replaceAll('res://addons/estragon','res://'+addon).replaceAll('../../addons/estragon','../../'+addon));
  }
  results.import=await indexProject(box,box.project,path.join(out,'import.log'),['--audio-driver','Dummy']);writeJSON(path.join(out,'results.json'),results);if(results.import.status!=='PASS')throw Error('Import failed');
  if(elementPath)await run('frontend',[box.binary,'--headless','--path',box.project,'--script','res://tests/native_compiler/frontend.gd'],'NATIVE_FRONTEND_OK');
  fs.appendFileSync(path.join(box.project,'project.godot'),'\n[editor_plugins]\nenabled=PackedStringArray('+(disabled?'':'"res://'+addon+'/editor/plugin.cfg", ')+ '"res://tests/'+(elementPath?'element_path':formatting?'editor_format_performance':focus?'editor_refocus':'editor_performance')+'/plugin.cfg")\n');
  if(elementPath){
   box.env.ESTRAGON_C3_PROOF='1';
   fs.mkdirSync(path.join(box.project,'.godot/editor'),{recursive:true});
   fs.writeFileSync(path.join(box.project,'.godot/editor/project_metadata.cfg'),'[game_view]\nembed_on_play=false\nmake_floating_on_play=false\n');
   fs.appendFileSync(path.join(box.project,'project.godot'),'\n[editor]\nrun/main_run_args="--audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3"\n');
  }
  box.env.EDIT_PERF_ASSERT=baseline?'0':'1';box.env.EDIT_PERF_DISABLED=disabled?'1':'0';box.env.EDIT_PERF_KEYS_ONLY=keysOnly?'1':'0';box.env.EDIT_FOCUS_GD_ONLY=controlGd?'1':'0';box.env.EDIT_FORMAT_SAVED_ONLY=formatSavedOnly?'1':'0';
  const abortFocus=new AbortController();
  const controller=focus?driveFocus(box.project,out,abortFocus.signal):null;
  if(controller)void controller.catch(()=>{});
  try{
  await run('editor',[box.binary,'--audio-driver','Dummy','--path',box.project,'--rendering-method','gl_compatibility','--rendering-driver','opengl3','--editor'],'EDIT_PERF_EDITOR_OK');
  if(elementPath)await run('editor-restart',[box.binary,'--audio-driver','Dummy','--path',box.project,'--rendering-method','gl_compatibility','--rendering-driver','opengl3','--editor'],'EDIT_PERF_EDITOR_OK');
  if(controller)await controller;
  }finally{abortFocus.abort();}
  if(!elementPath)fs.copyFileSync(path.join(box.project,'edit-perf.json'),path.join(out,'interactions.json'));
  if(elementPath&&fs.existsSync(path.join(box.project,'element-path-game.png')))fs.copyFileSync(path.join(box.project,'element-path-game.png'),path.join(out,'game.png'));
  if(fs.existsSync(path.join(box.project,'edit-perf-editor.png')))fs.copyFileSync(path.join(box.project,'edit-perf-editor.png'),path.join(out,'editor.png'));
  if(!reference&&(gitHead()!==packed.manifest.sourceHead||gitDirty()))throw Error('Source changed during acceptance');
  for(const [file,hash]of Object.entries(packed.manifest.files))if(sha256(path.join(box.project,'node_modules/@papercraftgames/estragon',file))!==hash)throw Error('Installed byte changed '+file);
  const interactions=JSON.parse(fs.readFileSync(path.join(out,'interactions.json'),'utf8'));const latency:Record<string,unknown>={};
  function summary(samples:number[]){samples.sort((a,b)=>a-b);return {count:samples.length,median_us:samples[Math.floor(samples.length/2)]??0,p95_us:samples[Math.min(samples.length-1,Math.floor(samples.length*.95))]??0,max_us:samples.at(-1)??0};}
  for(const [key,value]of Object.entries(interactions) as [string,any][]){if(!value.profile)continue;latency[key]={interaction:summary(value.interaction_us),...(value.focused_frame_us?{focused_frame:summary(value.focused_frame_us)}:{}),counts:value.profile.counts,timings:Object.fromEntries(Object.entries(value.profile.timings_us).map(([k,v])=>[k,summary(v as number[])]))};}
  writeJSON(path.join(out,'latency.json'),latency);writeJSON(path.join(out,'summary.json'),{status:'PASS',baseline,disabled,scope:elementPath?'native-element-script-lifecycle':formatting?'native-format-and-actual-refocus':focus?'actual-x11-refocus-and-external-changes':keysOnly?'native-keys-only':'full-interactions',source:packed.manifest.sourceHead,checks:results,installed_bytes_unchanged:true,macos:'UNTESTED'});
 }finally{box.dispose();}
}
console.log('EDIT_PERF_ACCEPTANCE_OK');
