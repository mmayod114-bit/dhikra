import {build} from 'esbuild';import fs from 'fs';
const r=await build({entryPoints:['src/main.js'],bundle:true,minify:true,format:'iife',write:false});
const js=r.outputFiles[0].text.replace(/<\/script>/g,'<\\/script>');
const html=fs.readFileSync('src/index.html','utf8').replace('<!--JS-->',()=>'<script>'+js+'</script>');
fs.mkdirSync('dist',{recursive:true});fs.writeFileSync('dist/play.html',html);console.log('built',html.length);
