import {JSDOM} from 'jsdom';
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import * as state from '../admin/state-v20.js';
import {fileURLToPath} from 'node:url';
const base = fileURLToPath(new URL('../admin/', import.meta.url));
const dom=new JSDOM(readFileSync(base+'index.html','utf8'),{url:'https://test.invalid/',runScripts:'outside-only',pretendToBeVisual:true});
const w=dom.window;
w.HTMLDialogElement.prototype.showModal=function(){this.open=true};
w.HTMLDialogElement.prototype.close=function(){this.open=false;this.dispatchEvent(new w.Event('close'))};
w.confirm=()=>true;
w.structuredClone=structuredClone;
Object.assign(w,state);
w.firebaseConfig={apiKey:'test',appId:'test'};
let authFn, configFn;
let live={...state.managed(),admin_revision:0};
let role='owner';
let publications=[];
w.fixtureBackend={
 login:async()=>authFn({uid:'test-owner'}),logout:async()=>authFn(null),
 watchUser:fn=>{authFn=fn;fn(null)},
 watchRole:(uid,fn)=>{fn(role);return ()=>{}},
 watchConfig:fn=>{configFn=fn;fn(live,true);return ()=>{}},
 watchHistory:fn=>{fn([]);return ()=>{}},
 publish:async(candidate,revision,baseline,reason,key)=>{
  publications.push({candidate,keyUsed:!!key});
  if(candidate.maintenance_mode && key!=='TEST-ONLY-MASTER-KEY')throw new Error('Master key was not accepted.');
  live={...candidate,admin_revision:live.admin_revision+1};configFn(live,true);
 }
};
let script=readFileSync(base+'app-v20.js','utf8').replace(/^import .*;\n/gm,'');
script=script.replace("import('./firebase-backend-v20.js')","Promise.resolve({connect: async () => window.fixtureBackend})");
w.eval(script);
const $=id=>w.document.getElementById(id);
const flush=()=>new Promise(resolve=>setTimeout(resolve,10));
const submit=id=>$(id).dispatchEvent(new w.Event('submit',{bubbles:true,cancelable:true}));
const input=(selector,value)=>{
 const e=w.document.querySelector(selector);
 if(e.type==='checkbox')e.checked=value;else e.value=value;
 e.dispatchEvent(new w.Event('input',{bubbles:true}));
};
await flush();
assert.equal($('demo'),null);
assert.equal($('login').textContent,'Sign in');
input('#email','test@example.invalid');input('#password','Test-only-password');submit('login-form');await flush();
assert.equal($('desk').hidden,false);
assert.equal($('password').value,'');
assert.equal($('publish').disabled,true);
input('[data-field=maintenance_mode]',true);
input('#maintenance-message','Deploying the latest version');
input('#maintenance-end',new Date(Date.now()+600000-new Date().getTimezoneOffset()*60000).toISOString().slice(0,19));
assert.equal($('maintenance-panel').classList.contains('danger-active'),true);
$('publish').click();
assert.equal($('review').open,true);
assert.equal($('confirmation').hidden,false);
assert.equal($('master-key').required,true);
input('#publish-reason','Timed maintenance smoke test');input('#confirm-text','PUBLISH');input('#master-key','TEST-ONLY-MASTER-KEY');
submit('publish-form');await flush();
assert.equal(publications.length,1);
assert.equal($('review').open,false);
assert.equal($('master-key').value,'');
$('reopen').click();$('publish').click();
assert.equal($('confirmation').hidden,true);
input('#publish-reason','Restore app access');submit('publish-form');await flush();
assert.equal(publications.length,2);
assert.equal(publications[1].keyUsed,false);
$('exit').click();await flush();role='admin';
input('#password','Test-only-password');submit('login-form');await flush();
w.document.querySelector('[data-feature=qibla] [role=switch]').click();
assert.match($('status').textContent,/Only the owner/);
assert.equal($('publish').disabled,true);
console.log('Admin DOM smoke passed: password login, no demo, red warning state, required master key, publication, no-key reopening, role restriction, cleared credentials. Mock backend only; no visual/browser rendering claimed.');
w.close();
