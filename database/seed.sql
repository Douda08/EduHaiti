-- ═══════════════════════════════════════════════════════════════
--  EduHaïti — Données de démonstration (seed.sql)
--  Mots de passe : Edu2026! (bcrypt hash ci-dessous)
-- ═══════════════════════════════════════════════════════════════

\c eduhaiti;

-- Hash bcrypt de "Edu2026!" (cost=12) — généré avec bcryptjs
-- Pour régénérer : node -e "const b=require('bcryptjs');console.log(b.hashSync('Edu2026!',12))"
\set DEMO_PWD '$2b$12$ac1zTgP2fa6O.rpG8ttMsOxxNL/Nx4P3HLpLll3CVeMXgHCdsClAS'

-- ─── TENANTS ───────────────────────────────
INSERT INTO tenants (nom, code, dept, ville, adresse, telephone, email_officiel) VALUES
  ('Notre Dame de Jacmel', 'NDJ', 'Sud-Est', 'Jacmel', 'Rue Commerce, Jacmel', '+509 3700-0100', 'direction@ndj.edu.ht'),
  ('École Nationale de Marigot', 'ENM', 'Sud-Est', 'Marigot', 'Route Nationale 2, Marigot', '+509 3700-0200', 'direction@enm.edu.ht');

-- ─── UTILISATEURS ─────────────────────────
-- IMPORTANT : super_admin n'a pas de tenant_id
-- premiere_connexion = FALSE pour les comptes démo (déjà configurés)
-- eleve_id sera mis à jour après l'insertion des élèves
INSERT INTO utilisateurs (prenom, nom, email, mot_de_passe, role, tenant_id, premiere_connexion) VALUES
  -- Super Admin (accès total, pas de tenant)
  ('Admin', 'Système',     'admin@plateforme.ht',      :'DEMO_PWD', 'super_admin', NULL, FALSE),

  -- NDJ Jacmel (tenant_id = 1)
  ('Pierre',  'Laurent',   'directeur@ndj.edu.ht',     :'DEMO_PWD', 'directeur',   1,    FALSE),
  ('Marie',   'Joseph',    'secretaire@ndj.edu.ht',    :'DEMO_PWD', 'secretaire',  1,    FALSE),
  ('Jacques', 'Cadet',     'jcadet@ndj.edu.ht',        :'DEMO_PWD', 'enseignant',  1,    FALSE),
  ('Sophie',  'Jean',      'sjean@ndj.edu.ht',         :'DEMO_PWD', 'enseignant',  1,    FALSE),
  ('Paul',    'Parent',    'pparent@ndj.edu.ht',       :'DEMO_PWD', 'parent',      1,    FALSE),
  ('Jean',    'Baptiste',  'eleve.jean@ndj.edu.ht',    :'DEMO_PWD', 'eleve',       1,    FALSE),

  -- ENM Marigot (tenant_id = 2)
  ('Dir',     'Marigot',   'dir@enm.edu.ht',           :'DEMO_PWD', 'directeur',   2,    FALSE),
  ('Sec',     'ENM',       'sec@enm.edu.ht',           :'DEMO_PWD', 'secretaire',  2,    FALSE),
  ('Prof',    'ENM',       'prof@enm.edu.ht',          :'DEMO_PWD', 'enseignant',  2,    FALSE);

-- ─── CLASSES ──────────────────────────────
-- Curriculum officiel MENFP (Haiti) : 1AF→6AF (Fondamental) + 7ème→9ème + NS1→NS4 (Secondaire)
-- Chaque niveau a deux sections : A et B (28 classes NDJ + 2 classes ENM = 30 total)
-- ID  1=1AF-A   2=1AF-B   3=2AF-A   4=2AF-B   5=3AF-A   6=3AF-B
-- ID  7=4AF-A   8=4AF-B   9=5AF-A  10=5AF-B  11=6AF-A  12=6AF-B
-- ID 13=7ème-A 14=7ème-B 15=8ème-A 16=8ème-B 17=9ème-A 18=9ème-B
-- ID 19=NS1-A  20=NS1-B  21=NS2-A  22=NS2-B  23=NS3-A  24=NS3-B
-- ID 25=NS4-A  26=NS4-B
INSERT INTO classes (nom, niveau, enseignant_id, capacite, annee_scolaire, tenant_id) VALUES
  -- ── Fondamental 1er Cycle ──
  ('1ère Année Fondamentale A (1AF-A)', 'Fondamental – 1er Cycle',  4, 35, '2025-2026', 1),  -- id=1
  ('1ère Année Fondamentale B (1AF-B)', 'Fondamental – 1er Cycle',  5, 35, '2025-2026', 1),  -- id=2
  ('2ème Année Fondamentale A (2AF-A)', 'Fondamental – 1er Cycle',  4, 33, '2025-2026', 1),  -- id=3
  ('2ème Année Fondamentale B (2AF-B)', 'Fondamental – 1er Cycle',  5, 33, '2025-2026', 1),  -- id=4
  -- ── Fondamental 2ème Cycle ──
  ('3ème Année Fondamentale A (3AF-A)', 'Fondamental – 2ème Cycle', 4, 32, '2025-2026', 1),  -- id=5
  ('3ème Année Fondamentale B (3AF-B)', 'Fondamental – 2ème Cycle', 5, 32, '2025-2026', 1),  -- id=6
  ('4ème Année Fondamentale A (4AF-A)', 'Fondamental – 2ème Cycle', 4, 30, '2025-2026', 1),  -- id=7
  ('4ème Année Fondamentale B (4AF-B)', 'Fondamental – 2ème Cycle', 5, 30, '2025-2026', 1),  -- id=8
  -- ── Fondamental 3ème Cycle ──
  ('5ème Année Fondamentale A (5AF-A)', 'Fondamental – 3ème Cycle', 4, 32, '2025-2026', 1),  -- id=9
  ('5ème Année Fondamentale B (5AF-B)', 'Fondamental – 3ème Cycle', 5, 32, '2025-2026', 1),  -- id=10
  ('6ème Année Fondamentale A (6AF-A)', 'Fondamental – 3ème Cycle', 4, 30, '2025-2026', 1),  -- id=11
  ('6ème Année Fondamentale B (6AF-B)', 'Fondamental – 3ème Cycle', 5, 30, '2025-2026', 1),  -- id=12
  -- ── Secondaire 1er Cycle ──
  ('7ème Année Secondaire A',           'Secondaire – 1er Cycle',   4, 30, '2025-2026', 1),  -- id=13
  ('7ème Année Secondaire B',           'Secondaire – 1er Cycle',   5, 30, '2025-2026', 1),  -- id=14
  ('8ème Année Secondaire A',           'Secondaire – 1er Cycle',   4, 28, '2025-2026', 1),  -- id=15
  ('8ème Année Secondaire B',           'Secondaire – 1er Cycle',   5, 28, '2025-2026', 1),  -- id=16
  ('9ème Année Secondaire A',           'Secondaire – 1er Cycle',   4, 28, '2025-2026', 1),  -- id=17
  ('9ème Année Secondaire B',           'Secondaire – 1er Cycle',   5, 28, '2025-2026', 1),  -- id=18
  -- ── Secondaire 2ème Cycle (Lycée / Nouvelle Secondaire) ──
  ('Nouvelle Secondaire I A (NS1-A)',   'Secondaire – 2ème Cycle',  4, 30, '2025-2026', 1),  -- id=19
  ('Nouvelle Secondaire I B (NS1-B)',   'Secondaire – 2ème Cycle',  5, 30, '2025-2026', 1),  -- id=20
  ('Nouvelle Secondaire II A (NS2-A)',  'Secondaire – 2ème Cycle',  4, 28, '2025-2026', 1),  -- id=21
  ('Nouvelle Secondaire II B (NS2-B)',  'Secondaire – 2ème Cycle',  5, 28, '2025-2026', 1),  -- id=22
  ('Nouvelle Secondaire III A (NS3-A)', 'Secondaire – 2ème Cycle',  4, 27, '2025-2026', 1),  -- id=23
  ('Nouvelle Secondaire III B (NS3-B)', 'Secondaire – 2ème Cycle',  5, 27, '2025-2026', 1),  -- id=24
  ('Nouvelle Secondaire IV A (NS4-A)',  'Secondaire – 2ème Cycle',  4, 26, '2025-2026', 1),  -- id=25
  ('Nouvelle Secondaire IV B (NS4-B)',  'Secondaire – 2ème Cycle',  5, 26, '2025-2026', 1);  -- id=26

-- ─── MATIÈRES ─────────────────────────────
-- Barème MENFP : note_maximale = points accordés à la matière (100, 200, 300 ou 400)
--                coefficient   = note_maximale / 100 (poids relatif pour la moyenne)
-- Règle : 1AF-6AF → toutes /100 | 7ème-9ème → /200 ou /300 | NSI-NSIV → /100 à /400
INSERT INTO matieres (nom, code, coefficient, note_maximale, tenant_id) VALUES
  -- ── Matières communes – Fondamental (toutes /100, coefficient=1) ──
  ('Créole',                        'CR',    1.0, 100, 1),
  ('Français',                      'FR',    1.0, 100, 1),
  ('Mathématiques',                 'MATH',  1.0, 100, 1),
  ('Sciences Expérimentales',       'SE',    1.0, 100, 1),
  ('Sciences Sociales',             'SS',    1.0, 100, 1),
  ('Éducation à la Citoyenneté',    'ECA',   1.0, 100, 1),
  ('EEA',                           'EEA',   1.0, 100, 1),
  ('EPS',                           'EPS',   1.0, 100, 1),
  ('ETAP',                          'ETAP',  1.0, 100, 1),  -- 3AF à 6AF uniquement
  -- ── Matières Secondaire 1er Cycle (7ème-9ème) – coefficients /200 ou /300 ──
  ('Anglais',                       'EN',    2.0, 200, 1),
  ('Espagnol',                      'ES',    2.0, 200, 1),
  ('Histoire et Géographie',        'HG',    2.0, 200, 1),
  -- ── Matières Secondaire 2ème Cycle (NSI-NSIV) ──
  ('Économie',                      'ECO',   1.0, 100, 1),
  ('Physique',                      'PHY',   2.0, 200, 1),
  ('Chimie Minérale',               'CM',    2.0, 200, 1),
  ('Chimie',                        'CHI',   2.0, 200, 1),
  ('SVT',                           'SVT',   2.0, 200, 1),
  ('Géologie',                      'GEO',   1.0, 100, 1),
  ('Arts et Musique',               'ART',   1.0, 100, 1),
  ('Informatique',                  'INFO',  1.0, 100, 1),
  ('ECM',                           'ECM',   1.0, 100, 1),
  ('Philosophie',                   'PHILO', 2.0, 200, 1),
  -- ── ENM Marigot (tenant 2) ──
  ('Créole',                        'CR',    2.0, 200, 2),
  ('Français',                      'FR',    3.0, 300, 2),
  ('Mathématiques',                 'MATH',  3.0, 300, 2),
  ('Sciences Expérimentales',       'SE',    2.0, 200, 2),
  ('Anglais',                       'EN',    2.0, 200, 2);

-- NOTE : Le coefficient par classe est précisé ci-dessous (barème MENFP officiel)
-- Les évaluations stockent note_max par évaluation (champ evaluations.note_max)
-- ─────────────────────────────────────────────────────────────────────────────
-- RÉSUMÉ BARÈME PAR CLASSE (source : MENFP / bac haïtien)
-- 1AF/2AF  : CR/100 FR/100 MATH/100 SE/100 SS/100 ECA/100 EEA/100 EPS/100
-- 3AF/4AF  : idem + ETAP/100
-- 5AF/6AF  : idem (9 matières toutes /100)
-- 7è/8è/9è : CR/200 FR/300 EN/200 ES/200 HG/200 SE/200 MATH/300
-- NSI      : CR/300 FR/300 EN/200 ES/200 HG/300 ECO/100 ECA/100 PHY/200 CM/200 MATH/300 GEO/100 ART/100 INFO/100 EPS/100
-- NSII     : CR/200 FR/200 EN/200 ES/200 HG/200 ECO/200 ECM/100 PHY/400 CHI/200 SVT/200 MATH/400 EPS/100 INFO/200
-- NSIII    : CR/200 FR/200 EN/200 ES/200 HG/200 ECO/200 ECA/100 PHY/400 CHI/200 SVT/200 MATH/400 EPS/100 INFO/200
-- NSIV     : CR/200 PHILO/200 HG/200 PHY/300 CHI/200 SVT/200 MATH/400
-- ─────────────────────────────────────────────────────────────────────────────

-- ─── ÉLÈVES ────────────────────────────────
INSERT INTO eleves (matricule, prenom, nom, date_naissance, sexe, classe_id, adresse, contact_parent, statut, tenant_id) VALUES
  ('NDJ-2026-001', 'Jean',    'Baptiste',  '2012-03-15', 'M', 1, 'Jacmel',         '+509 3700-1001', 'actif', 1),
  ('NDJ-2026-002', 'Marie',   'Claire',    '2012-07-22', 'F', 1, 'Jacmel',         '+509 3700-1002', 'actif', 1),
  ('NDJ-2026-003', 'Pierre',  'Louis',     '2013-01-10', 'M', 1, 'Cayes-Jacmel',   '+509 3700-1003', 'actif', 1),
  ('NDJ-2026-004', 'Henri',   'Toussaint', '2012-12-25', 'M', 1, 'Cayes-Jacmel',   '+509 3700-1004', 'actif', 1),
  ('NDJ-2026-005', 'Sophie',  'Michel',    '2012-11-05', 'F', 3, 'Jacmel',         '+509 3700-1005', 'actif', 1),  -- 2AF-A (id=3)
  ('NDJ-2026-006', 'Paul',    'Jean',      '2013-05-18', 'M', 3, 'Jacmel',         '+509 3700-1006', 'actif', 1),  -- 2AF-A (id=3)
  ('NDJ-2026-007', 'Anne',    'Dupont',    '2013-09-30', 'F', 3, 'Marigot',        '+509 3700-1007', 'actif', 1),  -- 2AF-A (id=3)
  ('NDJ-2026-008', 'Lucie',   'Alexis',    '2013-04-03', 'F', 3, 'Jacmel',         '+509 3700-1008', 'actif', 1),  -- 2AF-A (id=3)
  ('NDJ-2026-009', 'Marc',    'Pierre',    '2014-02-14', 'M', 5, 'Jacmel',         '+509 3700-1009', 'actif', 1),  -- 3AF-A (id=5)
  ('NDJ-2026-010', 'Rose',    'Luc',       '2014-06-08', 'F', 5, 'Jacmel',         '+509 3700-1010', 'actif', 1);  -- 3AF-A (id=5)

-- ─── ÉVALUATIONS ──────────────────────────
-- matiere_id : 1=CR 2=FR 3=MATH 4=SE 5=SS 6=ECA 7=EEA 8=EPS 9=ETAP
--              10=EN 11=ES 12=HG 13=ECO 14=PHY ...
-- classe_id  : 1=1AF-A 2=1AF-B 3=2AF-A 4=2AF-B 5=3AF-A ... 13=7ème-A 19=NS1-A 25=NS4-A
INSERT INTO evaluations (nom, matiere_id, classe_id, date, coefficient, type, trimestre, tenant_id) VALUES
  ('Devoir Maths N°1',       3,  1, '2026-10-15', 1, 'Devoir',  'T1', 1),  -- MATH, 1AF-A
  ('Contrôle Français',      2,  1, '2026-10-20', 1, 'Devoir',  'T1', 1),  -- FR,   1AF-A
  ('Examen Sciences T1',     4,  1, '2026-11-10', 1, 'Examen',  'T1', 1),  -- SE,   1AF-A
  ('Devoir Créole N°1',      1,  1, '2026-11-05', 1, 'Devoir',  'T1', 1),  -- CR,   1AF-A
  ('Devoir Maths N°1',       3,  3, '2026-10-16', 1, 'Devoir',  'T1', 1),  -- MATH, 2AF-A
  ('Contrôle Français',      2,  3, '2026-10-21', 1, 'Devoir',  'T1', 1),  -- FR,   2AF-A
  ('Examen Sciences T1',     4,  3, '2026-11-12', 1, 'Examen',  'T1', 1),  -- SE,   2AF-A
  ('Devoir Maths T2 N°1',   3,  1, '2026-01-20', 1, 'Devoir',  'T2', 1),  -- MATH, 1AF-A T2
  ('Examen Français T2',     2,  1, '2026-02-10', 1, 'Examen',  'T2', 1);  -- FR,   1AF-A T2

-- ─── NOTES ─────────────────────�