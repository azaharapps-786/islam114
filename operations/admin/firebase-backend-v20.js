import {initializeApp} from 'https://www.gstatic.com/firebasejs/12.0.0/firebase-app.js';
import {getAuth, onAuthStateChanged, signInWithEmailAndPassword, signOut, setPersistence, browserSessionPersistence} from 'https://www.gstatic.com/firebasejs/12.0.0/firebase-auth.js';
import {collection, doc, getFirestore, limit, onSnapshot, orderBy, query} from 'https://www.gstatic.com/firebasejs/12.0.0/firebase-firestore.js';
import {getFunctions, httpsCallable} from 'https://www.gstatic.com/firebasejs/12.0.0/firebase-functions.js';
import {firebaseConfig} from './config-v20.js';

export async function connect() {
  const app = initializeApp(firebaseConfig);
  const auth = getAuth(app);
  await setPersistence(auth, browserSessionPersistence);
  const db = getFirestore(app);
  const publish = httpsCallable(getFunctions(app, 'asia-south1'), 'publishConfig', {timeout: 35000});
  return {
    login: (email, password) => signInWithEmailAndPassword(auth, email, password),
    logout: () => signOut(auth),
    watchUser: fn => onAuthStateChanged(auth, fn),
    watchRole: (uid, fn, error) => onSnapshot(doc(db, 'admin_users', uid), snap => fn(snap.data()?.role ?? null), error),
    watchConfig: (fn, error) => onSnapshot(doc(db, 'app_config', 'current'), {includeMetadataChanges: true}, snap => fn(snap.data(), !snap.metadata.fromCache && !snap.metadata.hasPendingWrites), error),
    watchHistory: (fn, error) => onSnapshot(query(collection(db, 'admin_config_history'), orderBy('created_at', 'desc'), limit(30)),
      snap => fn(snap.docs.map(event => ({id: event.id, ...event.data(), date: event.data().created_at?.toDate()}))), error),
    publish: (candidate, expectedRevision, expectedSettings, reason, masterKey) => publish({candidate, expectedRevision, expectedSettings, reason, masterKey}),
  };
}
