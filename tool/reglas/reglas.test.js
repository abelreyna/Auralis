// Ataques a la base de datos: cada uno debe ser rechazado por firestore.rules.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  collectionGroup,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
} from 'firebase/firestore';

let env;
before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-auralis',
    firestore: {
      rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'),
      host: '127.0.0.1',
      port: 8085,
    },
  });
});
after(() => env.cleanup());
beforeEach(() => env.clearFirestore());

const EMAIL = 'ana@example.com';
const as = (uid = 'ana', token = {}) =>
  env
    .authenticatedContext(uid, { email: EMAIL, email_verified: true, ...token })
    .firestore();
const profile = (changes = {}) => ({
  firstName: 'Ana',
  lastName: 'Quispe',
  customPhoto: null,
  email: EMAIL,
  googlePhotoUrl: 'https://lh3.googleusercontent.com/a/x=s256-c',
  updatedAt: serverTimestamp(),
  ...changes,
});
const library = (changes = {}) => ({
  data: '{"playlists":[],"favorites":[]}',
  schema: 1,
  updatedAt: serverTimestamp(),
  ...changes,
});
const save = (db, data, path = 'users/ana') => setDoc(doc(db, path), data, { merge: true });
const LIBRARY = 'users/ana/library/main';

test('la app 2.0.1 y la nueva pueden guardar y borrar lo suyo', async () => {
  const db = as();
  await assertSucceeds(save(db, profile()));
  await assertSucceeds(save(db, profile({ age: 28 })));
  // La 2.0.1 no conoce la edad y guarda encima.
  await assertSucceeds(save(db, profile({ firstName: 'Anita' })));
  await assertSucceeds(save(db, profile({ customPhoto: 'x'.repeat(300000) })));
  await assertSucceeds(setDoc(doc(db, LIBRARY), library()));
  await assertSucceeds(setDoc(doc(db, LIBRARY), library({ data: 'x'.repeat(900 * 1024) })));
  await assertSucceeds(getDoc(doc(db, LIBRARY)));
  await assertSucceeds(deleteDoc(doc(db, LIBRARY)));
  await assertSucceeds(deleteDoc(doc(db, 'users/ana')));
});

test('nadie lee ni toca los datos de otro', async () => {
  await assertSucceeds(save(as(), profile()));
  for (const db of [as('intruso'), env.unauthenticatedContext().firestore()]) {
    await assertFails(getDoc(doc(db, 'users/ana')));
    await assertFails(getDoc(doc(db, LIBRARY)));
    await assertFails(save(db, profile()));
    await assertFails(setDoc(doc(db, LIBRARY), library()));
    await assertFails(deleteDoc(doc(db, 'users/ana')));
    await assertFails(getDocs(collection(db, 'users')));
    await assertFails(getDocs(collectionGroup(db, 'library')));
  }
  await assertFails(getDocs(collection(as(), 'users')));
});

test('no se puede usar la base como almacén propio', async () => {
  const db = as();
  await assertFails(setDoc(doc(db, 'users/ana/library/otra'), library()));
  await assertFails(setDoc(doc(db, 'users/ana/archivos/1'), library()));
  await assertFails(setDoc(doc(db, 'users/ana/library/main/x/y'), library()));
  await assertFails(setDoc(doc(db, 'cualquiera/1'), { a: 1 }));
  await assertFails(save(db, profile({ esAdmin: true })));
  await assertFails(save(db, profile({ premium: true })));
  await assertFails(setDoc(doc(db, LIBRARY), library({ extra: 'x' })));
  await assertFails(setDoc(doc(db, LIBRARY), library({ data: 'x'.repeat(960000) })));
  await assertFails(save(db, profile({ customPhoto: 'x'.repeat(400001) })));
});

test('el perfil solo acepta datos de su tipo', async () => {
  const db = as();
  for (const bad of [
    { firstName: 5 },
    { firstName: 'x'.repeat(101) },
    { lastName: null },
    { lastName: ['a'] },
    { age: 12 },
    { age: 121 },
    { age: 28.5 },
    { age: '28' },
    { age: null },
    { email: 'otra@example.com' },
    { customPhoto: 7 },
    { googlePhotoUrl: 'javascript:alert(1)' },
    { updatedAt: new Date(2020, 1, 1) },
  ]) {
    await assertFails(save(db, profile(bad)));
  }
  const { email, ...withoutEmail } = profile();
  await assertFails(save(db, withoutEmail));
});

test('la biblioteca solo acepta su forma', async () => {
  const db = as();
  for (const bad of [{ data: { a: 1 } }, { data: null }, { schema: 2 }, { updatedAt: 1 }]) {
    await assertFails(setDoc(doc(db, LIBRARY), library(bad)));
  }
});

test('sin confirmar el correo solo se guarda el perfil', async () => {
  const db = as('ana', { email_verified: false });
  await assertSucceeds(save(db, profile({ googlePhotoUrl: null, age: 28 })));
  await assertFails(setDoc(doc(db, LIBRARY), library()));
});

test('una cuenta anónima no guarda nada', async () => {
  const db = env.authenticatedContext('ana').firestore();
  await assertFails(save(db, profile()));
  await assertFails(setDoc(doc(db, LIBRARY), library()));
});
