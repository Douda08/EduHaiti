/*!
 * ╔══════════════════════════════════════════════════════════════╗
 * ║           © 2026 Jameson Dominique — Tous droits réservés          ║
 * ║  EduHaïti — Plateforme de Gestion Scolaire                 ║
 * ║  Propriétaire exclusif : Jameson Dominique                     ║
 * ║  Contact : jddominique0899@gmail.com                          ║
 * ╠══════════════════════════════════════════════════════════════╣
 * ║  AVERTISSEMENT LÉGAL — PROPRIÉTÉ INTELLECTUELLE              ║
 * ║  Ce code source, son design, son architecture et sa logique  ║
 * ║  sont la propriété exclusive de Jameson Dominique.            ║
 * ║  Toute reproduction, copie, distribution ou utilisation      ║
 * ║  sans autorisation écrite préalable est strictement interdite║
 * ║  et constitue une violation de la loi sur le droit d'auteur. ║
 * ╚══════════════════════════════════════════════════════════════╝
 */
import { initializeApp } from ('https://www.gstatic.com/firebasejs/'+"12."+"15.0"+'/firebase-app.js'); import { getAnalytics } from ('https://www.gstatic.com/firebasejs/'+"12."+"15.0"+'/firebase-analytics.js'); import { getAuth, signInWithEmailAndPassword, signOut, onAuthStateChanged } from ('https://www.gstatic.com/firebasejs/'+"12."+"15.0"+'/firebase-auth.js'); import { getFirestore, collection, doc, getDoc, getDocs, addDoc, setDoc, updateDoc, deleteDoc, query, where, orderBy, serverTimestamp } from ('https://www.gstatic.com/firebasejs/'+"12."+"15.0"+'/firebase-firestore.js'); 
if (!window.FIREBASE_CONFIG) { console.error('EduHaïti : window.FIREBASE_CONFIG manquant — chargez js/firebase-config.js avant ce module.'); } const firebaseConfig = window.FIREBASE_CONFIG; 
const app = initializeApp(firebaseConfig); const auth = getAuth(app); const db = getFirestore(app); try { getAnalytics(app); } catch (_) { } 
window.FB = { app, auth, db, ready: true, 
 signInWithEmailAndPassword: (email, pwd) => signInWithEmailAndPassword(auth, email, pwd), signOut: () => signOut(auth), onAuthStateChanged:(cb) => onAuthStateChanged(auth, cb), 
 collection: (name) => collection(db, name), doc: (path, id) => doc(db, path, id), getDoc: (ref) => getDoc(ref), getDocs: (q) => getDocs(q), query: (...args) => query(...args), where: (...args) => where(...args), orderBy: (...args) => orderBy(...args), 
 addDoc: (ref, data) => addDoc(ref, data), setDoc: (ref, data) => setDoc(ref, data), updateDoc: (ref, data) => updateDoc(ref, data), deleteDoc: (ref) => deleteDoc(ref), timestamp: () => serverTimestamp() }; 
onAuthStateChanged(auth, function(user) { window._fbCurrentUser = user || null; window.dispatchEvent(new CustomEvent('fbAuthChange', { detail: user })); if (user) { console.log('%c🔐 EduHaïti Firebase — connecté :', 'color:#00209F;font-weight:bold', user.email); } }); 
window.dispatchEvent(new CustomEvent('firebaseReady')); console.log('%c🏫 EduHaïti Firebase — initialisé', 'color:#00209F;font-weight:bold;font-size:13px');