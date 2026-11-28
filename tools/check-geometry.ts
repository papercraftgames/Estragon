/** LAYOUT-02A local acceptance: one immutable development Yarn payload, two Linux engines. */
import * as fs from 'node:fs';
import * as path from 'node:path';
import {ROOT,parseCLI,newSandbox,runCommand,writeJSON,sha256,indexProject,ERROR,gitHead,gitDirty} from './compat-kit.ts';
import {buttonImportsPackage} from './button-imports-package.ts';
const focused=process.argv.includes('--focused');
const options=parseCLI(process.argv.slice(2).filter(arg=>arg!=='--focused'),{editor:true});
if(process.platform!=='linux')throw Error('Approved Linux engines only');
fs.mkdirSync(options.output,{recursive:true});
const packed=buttonImportsPackage(path.join(options.output,'packed'),'geometry-layout');
for(const selection of options.engines){
 const box=newSandbox(selection),out=path.join(options.output,selection.label),results:Record<string,unknown>={};
 fs.mkdirSync(out,{recursive:true});
 try{
  async function run(name:string,args:string[],marker?:string,env=box.env){
   const editing=name.startsWith('editor');
   const authored=/^ERROR: (?:examples\/geometry\/Geometry|tests\/geometry\/(?:Dynamic|Scope))\.gogo:\d+:\d+(?: \(spread key '[^']+'\))?: attribute '(?:absolute|x|y|column|position|top_level|grow|stretch|width)': .+$/;
   const expected: [RegExp,number][] = name==='native'?[[/^ERROR: Estragon geometry: mixed application X\/local Y has no unique affine solution; previous native placement retained$/,1],[/^ERROR: Estragon geometry: authored layout coordinates require an immediate 2D participant parent in an Entry$/,2]]:name==='transactions'?[[authored,14]]:editing?[[/^ERROR: An EditorPlugin build callback failed\.$/,name==='editor'?4:0],[authored,0]]:[];
   const logFile=path.join(out,name+'.log');
   const result=await runCommand(args,name==='install'?box.project:box.workspace,env,logFile,marker,{timeout:editing?360000:120000,abortOnError:!expected.length,expectedErrors:!!expected.length});
   const log=fs.readFileSync(logFile,'utf8'),counts=expected.map(()=>0),unexpected:string[]=[];
   for(const line of log.split(/\r?\n/))if(ERROR.test(line)){
    const index=expected.findIndex(([pattern])=>pattern.test(line));
    if(index<0)unexpected.push(line);else counts[index]=(counts[index]??0)+1;
   }
   if(unexpected.length||expected.some(([,count],index)=>counts[index]!==count)){result.status='FAIL';result.reason=JSON.stringify({unexpected,counts,expected:expected.map(([,count])=>count)});}
   results[name]=result;writeJSON(path.join(out,'results.json'),results);process.stdout.write(log);
   if(result.status!=='PASS')throw Error('LAYOUT02A '+name+' failed: '+result.reason);
  }
  writeJSON(path.join(out,'provenance.json'),{...packed.manifest,engine:box.version,binary_sha256:box.inputHash,command:process.argv});
  fs.mkdirSync(box.project,{recursive:true});
  writeJSON(path.join(box.project,'package.json'),{name:'geometry-layout-consumer',private:true,packageManager:'yarn@1.22.22'});
  await run('install',['corepack','yarn@1.22.22','add','--offline','--exact','--ignore-scripts','--non-interactive','--cache-folder',path.join(box.workspace,'yarn-cache'),'file:'+packed.tarball],undefined,process.env);
  const addon='node_modules/@papercraftgames/estragon/addons/estragon',installed=path.join(box.project,'node_modules/@papercraftgames/estragon');
  function copy(folder:string){
   fs.mkdirSync(path.join(box.project,folder),{recursive:true});
   for(const entry of fs.readdirSync(path.join(ROOT,folder),{withFileTypes:true})){
    const file=path.join(folder,entry.name);
    const fixtures:Record<string,string[]>={alignment:["runtime"],value:["game","select_game","numeric_game","scene","wheel","geometry"],radio:["game","scene"],input:["game","scene"],checkbox:["game","scene"],scrollbars:["placement_runtime","placement_game","game"],lengths:["proportions","proportion_runtime","proportion_game"],responsive:["math","constraints"],focus:["runtime"]};
    const selected=folder.startsWith("tests/")?fixtures[folder.slice(6)]:undefined;
    if(selected&&!selected.some(name=>entry.name===name+".gd"||entry.name===name+".gd.uid"))continue;
    if(entry.isDirectory()){if(entry.name==='generated'){
     fs.mkdirSync(path.join(box.project,file),{recursive:true});
     for(const uid of fs.readdirSync(path.join(ROOT,file)).filter(name=>name.endsWith('.gd.uid')))fs.copyFileSync(path.join(ROOT,file,uid),path.join(box.project,file,uid));
    }continue;}
    let text=fs.readFileSync(path.join(ROOT,file),'utf8').replaceAll('res://addons/estragon','res://'+addon).replaceAll('../../../addons/estragon','../../../'+addon);
    if(folder==='examples/geometry'&&entry.name==='Geometry.gogo')text+='\nfunc _ready() -> void:\n    if OS.get_environment("LAYOUT02A_EDITOR")=="1": _geometry_probe.call_deferred()\nfunc _geometry_probe() -> void:\n    var probe=preload("res://tests/geometry/game.gd").new()\n    var result=await probe.run(self)\n    var file=FileAccess.open("res://.godot/layout02a-game.json",FileAccess.WRITE)\n    file.store_string(JSON.stringify(result))\n    file.close()\n';
    if(folder==='tests/alignment')text=text.replaceAll('app/','examples/alignment/');
    if(folder==='tests/scrollbars')text=text.replaceAll('app/','examples/scrollbars/');
    if(folder==='tests/lengths')text=text.replaceAll('app/','examples/proportions/');
    if(folder==='tests/input')text=text.replaceAll('app/','examples/input/');
    if(folder==='tests/radio')text=text.replaceAll('app/','examples/radio/');
    if(folder==='tests/checkbox')text=text.replaceAll('app/','examples/checkbox/');
    fs.writeFileSync(path.join(box.project,file),text);
   }
  }
  const examples=focused?['geometry']:['geometry','alignment','values','radio','input','checkbox','scrollbars','proportions','data'];
  for(const suite of examples)copy('examples/'+suite);
  for(const suite of focused?['geometry']:['geometry','alignment','value','radio','input','checkbox','scrollbars','lengths','responsive','focus'])copy('tests/'+suite);
  for(const file of ['examples/godot_button.gd','examples/godot_button.gd.uid'])fs.copyFileSync(path.join(ROOT,file),path.join(box.project,file));
  writeJSON(path.join(box.project,'gogo.config.json'),{version:1,source_roots:examples.map(name=>'examples/'+name)});
  fs.writeFileSync(path.join(box.project,'project.godot'),'config_version=5\n[application]\nconfig/name="LAYOUT02A independent geometry"\nrun/main_scene="res://examples/geometry/Geometry.tscn"\nconfig/features=PackedStringArray("4.0", "GL Compatibility")\n[display]\nwindow/size/viewport_width=840\nwindow/size/viewport_height=1000\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n');
  const args=[box.binary,'--audio-driver','Dummy','--path',box.project],graphics=['--rendering-method','gl_compatibility','--rendering-driver','opengl3'];
  await run('build',[...args,'--headless','--script','res://tests/geometry/build.gd'],'LAYOUT02A_BUILD_OK');
  for(const [name,script,marker]of [
   ['math','tests/geometry/math.gd','LAYOUT02A_MATH_OK'],['frontend','tests/geometry/frontend.gd','LAYOUT02A_FRONTEND_OK'],
   ['layout-math','tests/responsive/math.gd','L0910_MATH_OK'],['l12-math','tests/lengths/proportions.gd','L12_PERCENT_OK'],
  ].filter(entry=>!focused||entry[1]!.startsWith('tests/geometry/')))await run(name!,[...args,'--headless','--script','res://'+script],marker);
  for(const [name,script,marker]of [
   ['native','tests/geometry/native.gd','LAYOUT02A_NATIVE_OK'],['game','tests/geometry/scene.gd','LAYOUT02A_GAME_OK'],['transactions','tests/geometry/transactions.gd','LAYOUT02A_TRANSACTIONS_OK'],
   ['alignment-native','tests/alignment/runtime.gd','L08_RUNTIME_OK'],['layout-native','tests/responsive/constraints.gd','LAYOUT01_NATIVE_OK'],['l12-native','tests/lengths/proportion_runtime.gd','L12_NATIVE_OK'],
   ['scroll-native','tests/scrollbars/placement_runtime.gd','U04_NATIVE_OK'],['values-native','tests/value/scene.gd','UI05_GRAPHICS_OK'],['values-wheel','tests/value/wheel.gd','UI05_WHEEL_OK'],['values-geometry','tests/value/geometry.gd','UI05_GEOMETRY_OK'],
   ['radio-native','tests/radio/scene.gd','UI04_GRAPHICS_OK'],['input-native','tests/input/scene.gd','UI03_SCENE_OK'],['checkbox-native','tests/checkbox/scene.gd','UI02_SCENE_OK'],['focus-native','tests/focus/runtime.gd','UI01_RUNTIME_OK'],
  ].filter(entry=>!focused||entry[1]!.startsWith('tests/geometry/')))await run(name!,[...args,...graphics,'--script','res://'+script],marker);
  if(options.editor){
   writeJSON(path.join(box.project,'gogo.config.json'),{version:1,source_roots:['examples/geometry']});
   results.import=await indexProject(box,box.project,path.join(out,'import.log'),['--audio-driver','Dummy']);
   if((results.import as {status:string}).status!=='PASS')throw Error('LAYOUT02A clean import failed');
   fs.mkdirSync(path.join(box.project,'.godot/editor'),{recursive:true});
   fs.writeFileSync(path.join(box.project,'.godot/editor/project_metadata.cfg'),'[game_view]\nembed_on_play=false\nmake_floating_on_play=false\n');
   fs.appendFileSync(path.join(box.project,'project.godot'),'\n[editor_plugins]\nenabled=PackedStringArray("res://'+addon+'/editor/plugin.cfg", "res://tests/geometry/plugin.cfg")\n[editor]\nrun/main_run_args="--audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3"\n');
   box.env.LAYOUT02A_EDITOR='1';
   for(const stage of ['editor','editor-restart'])await run(stage,[...args,...graphics,'--editor'],'LAYOUT02A_EDITOR_OK');
  }
  if(gitHead()!==packed.manifest.sourceHead||gitDirty())throw Error("Source or fixtures changed during acceptance; discard this run");
  for(const [file,hash]of Object.entries(packed.manifest.files))if(sha256(path.join(installed,file))!==hash)throw Error('Installed bytes/UID changed: '+file);
  for(const name of ['Geometry','Badge']){
   const generated=path.join(box.project,'examples/geometry/generated',name+'.gd'),source=path.join(box.project,'examples/geometry',name+'.gogo'),map=JSON.parse(fs.readFileSync(generated+'.map.json','utf8'));
   if(map.sourceContent!==fs.readFileSync(source,'utf8')||map.generatedHash!==sha256(generated)||map.sourceName!=='examples/geometry/'+name+'.gogo'||sha256(generated+'.uid')!==sha256(path.join(ROOT,'examples/geometry/generated',name+'.gd.uid')))throw Error('Stale map or changed UID '+name);
   writeJSON(path.join(out,name+'-map.json'),{source:sha256(source),generated:sha256(generated),map:sha256(generated+'.map.json'),uid:sha256(generated+'.uid'),verified:true});
  }
  for(const name of fs.readdirSync(box.project).filter(name=>name.startsWith('geometry-')&&name.endsWith('.png')))fs.copyFileSync(path.join(box.project,name),path.join(out,name));
  writeJSON(path.join(out,'summary.json'),{status:'PASS',scope:focused?'feature-only':'full',checks:results,tarball_sha256:packed.manifest.tarball_sha256,canonical_uids:packed.manifest.canonical_uids,installed_bytes_unchanged:true,manual_interactive_smoke:'UNTESTED',other_platforms:'UNTESTED'});
 }finally{box.dispose();}
}
console.log('LAYOUT02A_ACCEPTANCE_OK');
