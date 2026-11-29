/** TEXT-01: native paragraph/form acceptance, immutable direct-Yarn consumer. */
import * as fs from 'node:fs';
import * as path from 'node:path';
import {ROOT,parseCLI,newSandbox,runCommand,writeJSON,sha256,indexProject,ERROR} from './compat-kit.ts';
import {buttonImportsPackage} from './button-imports-package.ts';
const options=parseCLI(process.argv.slice(2),{editor:true});
if(process.platform!=='linux')throw Error('Approved Linux engines only');
if(fs.existsSync(options.output))throw Error('New absolute output directory required');
fs.mkdirSync(options.output,{recursive:true});
const packed=buttonImportsPackage(path.join(options.output,'packed'),'native-text');
for(const selection of options.engines){
 const box=newSandbox(selection),out=path.join(options.output,selection.label),results:Record<string,any>={};
 fs.mkdirSync(out,{recursive:true});
 try{
  async function run(name:string,args:string[],marker?:string,env=box.env){
   const editing=name.startsWith('editor'),logFile=path.join(out,name+'.log');
   const result=await runCommand(args,name==='install'?box.project:box.workspace,env,logFile,marker,{timeout:editing?360000:120000,abortOnError:!editing,expectedErrors:editing});
   const log=fs.readFileSync(logFile,'utf8');
   if(editing){
    const unexpected=log.split(/\r?\n/).filter(line=>ERROR.test(line)&&line!=='ERROR: An EditorPlugin build callback failed.');
    const expected=(log.match(/^ERROR: An EditorPlugin build callback failed\.$/gm)||[]).length;
    if(unexpected.length||expected!==(name==='editor'?4:0)){result.status='FAIL';result.reason=JSON.stringify({unexpected,expected});}
   }
   results[name]=result;writeJSON(path.join(out,'results.json'),results);process.stdout.write(log);
   if(result.status!=='PASS')throw Error('TEXT01 '+name+' failed: '+result.reason);
  }
  writeJSON(path.join(out,'provenance.json'),{...packed.manifest,engine:box.version,binary_sha256:box.inputHash,command:process.argv});
  fs.mkdirSync(box.project,{recursive:true});
  writeJSON(path.join(box.project,'package.json'),{name:'native-text-consumer',private:true,packageManager:'yarn@1.22.22'});
  await run('install',['corepack','yarn@1.22.22','add','--offline','--exact','--ignore-scripts','--non-interactive','--cache-folder',path.join(box.workspace,'yarn-cache'),'file:'+packed.tarball],undefined,process.env);
  const addon='node_modules/@papercraftgames/estragon/addons/estragon',installed=path.join(box.project,'node_modules/@papercraftgames/estragon');
  function copy(file:string){
   const target=path.join(box.project,file);fs.mkdirSync(path.dirname(target),{recursive:true});
   let content=fs.readFileSync(path.join(ROOT,file),'utf8').replaceAll('res://addons/estragon','res://'+addon);
   if(file.endsWith('.gogo'))content=content.replaceAll('../../../addons/estragon','../../../'+addon);
   if(file==='examples/text/TextLayout.gogo')content+='\nfunc _ready() -> void:\n    if OS.get_environment("TEXT01_EDITOR")=="1" and name=="TextLayout": _text_probe.call_deferred()\nfunc _text_probe() -> void:\n    var probe=preload("res://tests/text/game.gd").new()\n    var result=await probe.run(self)\n    var file=FileAccess.open("res://.godot/text01-game.tmp",FileAccess.WRITE)\n    file.store_string(JSON.stringify(result))\n    file.close()\n    DirAccess.rename_absolute("res://.godot/text01-game.tmp","res://.godot/text01-game.json")\n';
   fs.writeFileSync(target,content);
  }
  for(const folder of ['tests/text','examples/text'])for(const entry of fs.readdirSync(path.join(ROOT,folder),{withFileTypes:true}))if(entry.isFile())copy(folder+'/'+entry.name);
  fs.mkdirSync(path.join(box.project,'examples/text/generated'),{recursive:true});
  for(const name of fs.readdirSync(path.join(ROOT,'examples/text/generated')).filter(name=>name.endsWith('.gd.uid')))copy('examples/text/generated/'+name);
  fs.mkdirSync(path.join(box.project,'Assets/Fonts'),{recursive:true});
  for(const name of ['LondonTwo.ttf','LondonTwo.ttf.import'])fs.copyFileSync(path.join(ROOT,'Assets/Fonts',name),path.join(box.project,'Assets/Fonts',name));
  // Deterministic explicit fallback; system fallback is disabled in the fixture.
  const fallback='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';
  fs.copyFileSync(fallback,path.join(box.project,'Assets/Fonts/Fallback.ttf'));
  writeJSON(path.join(out,'font-provenance.json'),{supplied:sha256(path.join(ROOT,'Assets/Fonts/LondonTwo.ttf')),fallback_path:fallback,fallback_sha256:sha256(fallback)});
  writeJSON(path.join(box.project,'gogo.config.json'),{version:1,source_roots:['examples/text']});
  fs.writeFileSync(path.join(box.project,'project.godot'),'config_version=5\n[application]\nconfig/name="TEXT01 native paragraphs"\nrun/main_scene="res://examples/text/TextLayout.tscn"\nconfig/features=PackedStringArray("4.0", "GL Compatibility")\n[display]\nwindow/size/viewport_width=760\nwindow/size/viewport_height=760\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n');
  const args=[box.binary,'--audio-driver','Dummy','--path',box.project],graphics=['--rendering-method','gl_compatibility','--rendering-driver','opengl3'];
  await run('build',[...args,'--headless','--script','res://tests/text/build.gd'],'TEXT01_BUILD_OK');
  await run('frontend',[...args,'--headless','--script','res://tests/text/frontend.gd'],'TEXT01_FRONTEND_OK');
  await run('native',[...args,...graphics,'--script','res://tests/text/runtime.gd'],'TEXT01_NATIVE_OK');
  await run('graphics',[...args,...graphics,'--script','res://tests/text/scene.gd'],'TEXT01_GRAPHICS_OK');
  if(options.editor){
   results.import=await indexProject(box,box.project,path.join(out,'import.log'),['--audio-driver','Dummy']);
   writeJSON(path.join(out,'results.json'),results);
   if(results.import.status!=='PASS')throw Error('TEXT01 clean import failed');
   fs.mkdirSync(path.join(box.project,'.godot/editor'),{recursive:true});
   fs.writeFileSync(path.join(box.project,'.godot/editor/project_metadata.cfg'),'[game_view]\nembed_on_play=false\nmake_floating_on_play=false\n');
   fs.appendFileSync(path.join(box.project,'project.godot'),'\n[editor_plugins]\nenabled=PackedStringArray("res://'+addon+'/editor/plugin.cfg", "res://tests/text/plugin.cfg")\n[editor]\nrun/main_run_args="--audio-driver Dummy --rendering-method gl_compatibility --rendering-driver opengl3"\n');
   box.env.TEXT01_EDITOR='1';
   for(const stage of ['editor','editor-restart'])await run(stage,[...args,...graphics,'--editor'],'TEXT01_EDITOR_OK');
  }
  for(const [file,hash]of Object.entries(packed.manifest.files))if(sha256(path.join(installed,file))!==hash)throw Error('Installed bytes/UID changed: '+file);
  const generated=path.join(box.project,'examples/text/generated/TextLayout.gd'),source=path.join(box.project,'examples/text/TextLayout.gogo');
  const map=JSON.parse(fs.readFileSync(generated+'.map.json','utf8'));
  if(map.sourceContent!==fs.readFileSync(source,'utf8')||map.sourceName!=='examples/text/TextLayout.gogo'||map.generatedHash!==sha256(generated))throw Error('Stale text source map');
  if(sha256(generated+'.uid')!==sha256(path.join(ROOT,'examples/text/generated/TextLayout.gd.uid')))throw Error('Text UID changed');
  writeJSON(path.join(out,'map-audit.json'),{source:sha256(source),generated:sha256(generated),map:sha256(generated+'.map.json'),uid:sha256(generated+'.uid'),verified:true});
  for(const name of fs.readdirSync(box.project).filter(name=>/^text01-.*\.png$/.test(name)))fs.copyFileSync(path.join(box.project,name),path.join(out,name));
  writeJSON(path.join(out,'summary.json'),{status:'PASS',checks:results,installed_bytes_unchanged:true,manual_interactive_smoke:'UNTESTED',os_ime:'UNTESTED',screen_reader:'UNTESTED',physical_dpi:'UNTESTED'});
 }finally{box.dispose();}
}
console.log('TEXT01_ACCEPTANCE_OK');
