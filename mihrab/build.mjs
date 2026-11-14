import {build} from 'esbuild';import fs from 'fs';
const r=await build({entryPoints:['src/main.js'],bundle:true,minify:true,format:'iife',loader:{'.jpg':'dataurl','.hdr':'dataurl'},write:false,target:'es2019'});
const js=r.outputFiles[0].text.replace(/<\/script>/g,'<\\/script>');
fs.mkdirSync('dist',{recursive:true});fs.writeFileSync('dist/mihrab.html',fs.readFileSync('src/index.html','utf8').replace('<!--JS-->',()=>'<script>'+js+'</script>'));console.log('built',fs.statSync('dist/mihrab.html').size);
