// Uji firestore.rules dengan Firebase Emulator.
// Jalankan: npm test  (di folder firestore-tests/)
import { readFileSync } from 'node:fs';
import { afterAll, beforeAll, beforeEach, describe, test } from 'vitest';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, Timestamp, deleteDoc, updateDoc } from 'firebase/firestore';

let env;

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-akarsaku',
    firestore: { rules: readFileSync('../firestore.rules', 'utf8') },
  });
});
afterAll(async () => env?.cleanup());
beforeEach(async () => env.clearFirestore());

const alice = () => env.authenticatedContext('alice').firestore();
const bob = () => env.authenticatedContext('bob').firestore();
const anon = () => env.unauthenticatedContext().firestore();

const tx = (o = {}) => ({
  accountId: 'bca', type: 'expense', amount: 72000, currency: 'IDR',
  categoryId: 'food', title: 'GoFood', date: Timestamp.now(), isVerifiedByPdf: false, ...o,
});
const account = (o = {}) => ({
  name: 'BCA Tahapan', type: 'bank', currency: 'IDR', balance: 8450000, order: 0, ...o,
});

describe('isolasi per uid', () => {
  test('pemilik bisa tulis & baca transaksi sendiri', async () => {
    const ref = doc(alice(), 'users/alice/transactions/t1');
    await assertSucceeds(setDoc(ref, tx()));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(deleteDoc(ref));
  });

  test('user lain tidak bisa baca/tulis', async () => {
    await env.withSecurityRulesDisabled(async (ctx) =>
      setDoc(doc(ctx.firestore(), 'users/alice/transactions/t1'), tx()));
    await assertFails(getDoc(doc(bob(), 'users/alice/transactions/t1')));
    await assertFails(setDoc(doc(bob(), 'users/alice/transactions/t2'), tx()));
    await assertFails(deleteDoc(doc(bob(), 'users/alice/transactions/t1')));
  });

  test('tanpa login ditolak', async () => {
    await assertFails(getDoc(doc(anon(), 'users/alice')));
    await assertFails(setDoc(doc(anon(), 'users/alice/accounts/a'), account()));
  });

  test('path lain ditolak default', async () => {
    await assertFails(setDoc(doc(alice(), 'public/x'), { a: 1 }));
    await assertFails(getDoc(doc(alice(), 'public/x')));
    await assertFails(setDoc(doc(alice(), 'users/alice/unknown/x'), { a: 1 }));
  });
});

describe('validasi tipe data', () => {
  test('amount wajib int > 0', async () => {
    const ref = doc(alice(), 'users/alice/transactions/t');
    await assertFails(setDoc(ref, tx({ amount: 72000.5 })));
    await assertFails(setDoc(ref, tx({ amount: '72000' })));
    await assertFails(setDoc(ref, tx({ amount: 0 })));
    await assertFails(setDoc(ref, tx({ amount: -5 })));
    await assertSucceeds(setDoc(ref, tx({ amount: 1 })));
  });

  test('type transaksi wajib enum', async () => {
    const ref = doc(alice(), 'users/alice/transactions/t');
    await assertFails(setDoc(ref, tx({ type: 'refund' })));
    for (const t of ['expense', 'income', 'transfer']) {
      await assertSucceeds(setDoc(ref, tx({ type: t })));
    }
  });

  test('field asing & tanggal non-timestamp ditolak', async () => {
    const ref = doc(alice(), 'users/alice/transactions/t');
    await assertFails(setDoc(ref, tx({ hacked: true })));
    await assertFails(setDoc(ref, tx({ date: '2026-12-05' })));
    await assertFails(setDoc(ref, tx({ currency: 'rupiah' })));
  });

  test('balance akun wajib int (boleh negatif untuk CC)', async () => {
    const ref = doc(alice(), 'users/alice/accounts/a');
    await assertSucceeds(setDoc(ref, account({ type: 'credit_card', balance: -1850000,
      ccMeta: { billingDate: 17, dueDate: 2, rewardCapMonthly: 150000 } })));
    await assertFails(setDoc(ref, account({ balance: 10.5 })));
    await assertFails(setDoc(ref, account({ type: 'crypto' })));
    await assertFails(setDoc(ref, account({ expiry: '13/29' })));
    await assertFails(setDoc(ref, account({ type: 'credit_card', ccMeta: { billingDate: 40, dueDate: 2 } })));
  });

  test('update parsial tetap tervalidasi', async () => {
    const ref = doc(alice(), 'users/alice/transactions/t');
    await assertSucceeds(setDoc(ref, tx()));
    await assertSucceeds(updateDoc(ref, { isVerifiedByPdf: true }));
    await assertFails(updateDoc(ref, { amount: 1.5 }));
  });

  test('profil, komitmen, budget, goal, kategori, ringkasan', async () => {
    const db = alice();
    await assertSucceeds(setDoc(doc(db, 'users/alice'), { displayName: 'A', incomeType: 'fixed', paydayDate: 25 }));
    await assertFails(setDoc(doc(db, 'users/alice'), { paydayDate: 32 }));
    await assertSucceeds(setDoc(doc(db, 'users/alice/commitments/c'), {
      title: 'Internet', type: 'bill', amount: 425000, frequency: 'monthly',
      nextDueDate: Timestamp.now(), isPaidThisCycle: false }));
    await assertFails(setDoc(doc(db, 'users/alice/commitments/c'), {
      title: 'Internet', type: 'bill', amount: 425000, frequency: 'hourly',
      nextDueDate: Timestamp.now(), isPaidThisCycle: false }));
    await assertSucceeds(setDoc(doc(db, 'users/alice/budgets/b'), {
      categoryId: 'food', limitAmount: 2000000, period: 'monthly', alert80Sent: false, alert100Sent: false }));
    await assertFails(setDoc(doc(db, 'users/alice/budgets/b'), {
      categoryId: 'food', limitAmount: 2000000.1, period: 'monthly', alert80Sent: false, alert100Sent: false }));
    await assertSucceeds(setDoc(doc(db, 'users/alice/goals/g'), {
      title: 'Dana Darurat', targetAmount: 45000000, currentAmount: 0, monthlyContribution: 1500000, isEmergencyFund: true }));
    await assertSucceeds(setDoc(doc(db, 'users/alice/categories/food'), { name: 'Makan', group: 'needs' }));
    await assertSucceeds(setDoc(doc(db, 'users/alice/monthly_summaries/2026-12'), { income: 1, expense: 2 }));
    await assertFails(setDoc(doc(db, 'users/alice/monthly_summaries/desember'), { income: 1 }));
  });
});

describe('settings sinkronisasi', () => {
  const settings = (o = {}) => ({
    customization: '{"accent":"violet"}', themeMode: 'dark', ambientPreset: 'aurora',
    updatedAt: Timestamp.now(), ...o,
  });

  test('pemilik bisa tulis settings/app, user lain tidak', async () => {
    await assertSucceeds(setDoc(doc(alice(), 'users/alice/settings/app'), settings()));
    await assertFails(setDoc(doc(bob(), 'users/alice/settings/app'), settings()));
  });

  test('field asing, tipe salah, dan id selain app ditolak', async () => {
    await assertFails(setDoc(doc(alice(), 'users/alice/settings/app'), settings({ extra: 1 })));
    await assertFails(setDoc(doc(alice(), 'users/alice/settings/app'), settings({ themeMode: 1 })));
    await assertFails(setDoc(doc(alice(), 'users/alice/settings/other'), settings()));
  });
});
