// Emulator-only security contract. Never runs against a production endpoint.
import assert from 'node:assert/strict';
const host = process.env.FIRESTORE_EMULATOR_HOST;
if (!host || !/^(127\.0\.0\.1|localhost):\d+$/.test(host)) throw new Error('A local Firestore emulator is required.');
const project = 'demo-islam114';
const base = `http://${host}/v1/projects/${project}/databases/(default)/documents/`;
function token(uid) {
  const encode = value => Buffer.from(JSON.stringify(value)).toString('base64url');
  const now = Math.floor(Date.now() / 1000);
  return encode({alg:'none',typ:'JWT'})+'.'+encode({sub:uid,user_id:uid,aud:project,
    iss:`https://securetoken.google.com/${project}`,iat:now,exp:now+3600,
    firebase:{sign_in_provider:'password'}})+'.';
}
function fields(value) {
  return Object.fromEntries(Object.entries(value).map(([key,value]) => [key,
    typeof value === 'boolean' ? {booleanValue:value} : {stringValue:String(value)}]));
}
async function call(method, path, auth, value) {
  return fetch(base+path, {method, headers:{...(auth ? {Authorization:`Bearer ${auth}`} : {}), 'Content-Type':'application/json'},
    body: value === undefined ? undefined : JSON.stringify({fields:fields(value)})});
}
async function expect(method,path,auth,value,status) {
  const result=await call(method,path,auth,value);
  assert.equal(result.status,status,`${method} ${path}: ${await result.text()}`);
}
// 'owner' is an emulator-only privileged token, used solely to seed test data.
await expect('PATCH','admin_users/test-owner','owner',{role:'owner'},200);
await expect('PATCH','admin_users/test-admin','owner',{role:'admin'},200);
await expect('PATCH','app_config/current','owner',{maintenance_mode:false},200);
await expect('PATCH','admin_config_history/test','owner',{reason:'Test'},200);
await expect('GET','app_config/current',null,undefined,200);
await expect('GET','admin_users/test-owner',token('test-owner'),undefined,200);
await expect('GET','admin_users/test-owner',token('unapproved'),undefined,403);
await expect('GET','admin_config_history/test',token('test-owner'),undefined,200);
await expect('GET','admin_config_history/test',token('test-admin'),undefined,200);
await expect('GET','admin_config_history/test',null,undefined,403);
for (const auth of [null,token('test-owner'),token('test-admin'),token('unapproved')]) {
  await expect('PATCH','app_config/current',auth,{maintenance_mode:true},403);
  await expect('PATCH','admin_config_history/new-event',auth,{reason:'Bypass'},403);
  await expect('PATCH','admin_users/test-admin',auth,{role:'owner'},403);
  await expect('PATCH','admin_rate_limits/test',auth,{count:'0'},403);
}
console.log('Firestore security contract passed: public config reads, approved history reads and no client-side write/role/rate-limit bypass.');
