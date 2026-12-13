// Run locally by the project owner. Does not create or change app-config data.
import {initializeApp, cert} from 'firebase-admin/app';
import {getAuth} from 'firebase-admin/auth';
import {readFileSync} from 'node:fs';
import {createInterface} from 'node:readline';
import {Writable} from 'node:stream';

if (!process.stdin.isTTY || !process.env.GOOGLE_APPLICATION_CREDENTIALS || !process.argv[2]) {
  throw new Error('Use an interactive terminal, provide the existing Firebase UID, and set GOOGLE_APPLICATION_CREDENTIALS to an owner-controlled service-account file outside the repository.');
}
const credentials = JSON.parse(readFileSync(process.env.GOOGLE_APPLICATION_CREDENTIALS, 'utf8'));
if (credentials.project_id !== 'islam114-7ba9c') throw new Error('Wrong Firebase project.');
initializeApp({credential: cert(credentials)});
let muted = false;
const output = new Writable({write(chunk, encoding, callback) { if (!muted) process.stdout.write(chunk, encoding); callback(); }});
const rl = createInterface({input: process.stdin, output, terminal: true});
function question(prompt) {
  process.stdout.write(prompt);
  muted = true;
  return new Promise(resolve => rl.question('', answer => { muted = false; process.stdout.write('\n'); resolve(answer); }));
}
try {
  const password = await question('New administrator password (hidden): ');
  const confirmation = await question('Confirm password (hidden): ');
  if (password !== confirmation || password.length < 16 || password.length > 128) throw new Error('Passwords must match and contain 16–128 characters.');
  const uid = process.argv[2];
  await getAuth().updateUser(uid, {password});
  await getAuth().revokeRefreshTokens(uid);
  console.log('Password set for the existing UID. Existing role document was retained.');
} finally {rl.close();}
