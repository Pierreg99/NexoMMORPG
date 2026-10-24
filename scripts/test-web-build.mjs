// Destructive-output guards use real temporary symlinks and an external sentinel.
import assert from 'node:assert/strict';
import {mkdirSync,mkdtempSync,readFileSync,rmSync,symlinkSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {relative,resolve} from 'node:path';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';

const root=fileURLToPath(new URL('../',import.meta.url));
mkdirSync(resolve(root,'build'),{recursive:true});
const fixture=mkdtempSync(resolve(root,'build/web-output-guard-'));
const outside=mkdtempSync(resolve(tmpdir(),'nexo-web-output-sentinel-'));
const site=resolve(outside,'site');mkdirSync(site);
const sentinel=resolve(site,'sentinel.txt'),value='external files must survive every rejected output';
writeFileSync(sentinel,value);
const linkType=process.platform==='win32'?'junction':'dir';
function rejected(args,pattern){
  const result=spawnSync(process.execPath,[resolve(root,'scripts/build-web.mjs'),...args],{cwd:root,encoding:'utf8'});
  assert.notEqual(result.status,0,'Unsafe build unexpectedly succeeded: '+args.join(' '));
  if(pattern)assert.match(result.stderr,pattern);
  assert.equal(readFileSync(sentinel,'utf8'),value,'Rejected build damaged external sentinel');
}
try{
  symlinkSync(outside,resolve(fixture,'escape'),linkType);
  rejected(['--out',relative(root,resolve(fixture,'escape/site'))],/symbolic link/);
  symlinkSync(site,resolve(fixture,'terminal'),linkType);
  rejected(['--out',relative(root,resolve(fixture,'terminal'))],/symbolic link/);
  symlinkSync(resolve(outside,'missing'),resolve(fixture,'dangling'),linkType);
  rejected(['--out',relative(root,resolve(fixture,'dangling/site'))],/symbolic link/);
  const readme=readFileSync(resolve(root,'README.md'));
  rejected(['--out','README.md'],/child directory/);
  assert.deepEqual(readFileSync(resolve(root,'README.md')),readme);
  rejected(['--out','build'],/child directory/);
  rejected(['--profile','unknown'],/Profile must be/);
  console.log('PASS output guards: ancestor/terminal/dangling symlinks, external sentinel, source path, build root and invalid profile');
}finally{
  rmSync(fixture,{recursive:true,force:true});
  rmSync(outside,{recursive:true,force:true});
}
