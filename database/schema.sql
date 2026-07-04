-- ═══════════════════════════════════════════════════════════════
--  EduHaïti — Schéma PostgreSQL complet
--  Multi-tenant | Row-Level Security | RBAC 6 rôles
--  Version 2.0 — Juin 2025
-- ═══════════════════════════════════════════════════════════════

-- Créer la base de données (exécuter en tant que superuser)
-- CREATE DATABASE eduhaiti;
-- CREATE USER eduhaiti_user WITH PASSWORD 'MotDePasseSecurise123!';
-- GRANT ALL PRIVILEGES ON DATABASE eduhaiti TO eduhaiti_user;

\c eduhaiti;

-- Extension UUID
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ═══════════════════════
-- ENUM TYPES
-- ═══════════════════════
CREATE TYPE role_utilisateur AS ENUM (
  'super_admin', 'directeur', 'secretaire', 'enseignant', 'parent', 'eleve'
);

CREATE TYPE statut_eleve AS ENUM (
  'actif', 'inactif', 'suspendu', 'diplome', 'transfere'
);

CREATE TYPE statut_inscription AS ENUM (
  'confirmee', 'en_attente', 'annulee', 'refusee'
);

CREATE TYPE type_evaluation AS ENUM (
  'Devoir', 'Examen', 'Interrogation', 'Projet', 'Oral', 'TP'
);

CREATE TYPE trimestre_type AS ENUM ('T1', 'T2', 'T3', 'Annuel');

-- ═══════════════════════
-- TABLE TENANTS (ÉCOLES)
-- ═══════════════════════
CREATE TABLE tenants (
  id                SERIAL PRIMARY KEY,
  nom               VARCHAR(200) NOT NULL,
  code              VARCHAR(20)  NOT NULL UNIQUE,
  dept              VARCHAR(50)  NOT NULL,
  ville             VARCHAR(100) NOT NULL,
  adresse           TEXT,
  telephone         VARCHAR(20),
  email_officiel    VARCHAR(150) UNIQUE,
  logo_url          VARCHAR(500),
  site_web          VARCHAR(200),
  date_creation     DATE         DEFAULT CURRENT_DATE,
  actif             BOOLEAN      DEFAULT true,
  created_at        TIMESTAMPTZ  DEFAULT NOW(),
  updated_at        TIMESTAMPTZ  DEFAULT NOW()
);

COMMENT ON TABLE tenants IS 'Établissements scolaires inscrits sur la plateforme';

-- ═══════════════════════
-- TABLE UTILISATEURS
-- ═══════════════════════
CREATE TABLE utilisateurs (
  id              SERIAL PRIMARY KEY,
  prenom          VARCHAR(100) NOT NULL,
  nom             VARCHAR(100) NOT NULL,
  email           VARCHAR(150) NOT NULL UNIQUE,
  mot_de_passe    VARCHAR(255) NOT NULL,  -- bcrypt hash
  role            role_utilisateur NOT NULL,
  tenant_id       INTEGER REFERENCES tenants(id) ON DELETE CASCADE,
  telephone       VARCHAR(20),
  photo_url       VARCHAR(500),
  derniere_connexion TIMESTAMPTZ,
  actif           BOOLEAN      DEFAULT true,
  premiere_connexion BOOLEAN   DEFAULT true,  -- Forcer changement mdp à la 1ère connexion
  eleve_id        INTEGER,  -- Lien vers eleves(id) pour les rôles parent/élève (FK ajoutée après)
  created_at      TIMESTAMPTZ  DEFAULT NOW(),
  updated_at      TIMESTAMPTZ  DEFAULT NOW(),
  -- super_admin peut ne pas avoir de tenant
  CONSTRAINT chk_tenant_role CHECK (
    (role = 'super_admin' AND tenant_id IS NULL) OR
    (role != 'super_admin' AND tenant_id IS NOT NULL)
  )
);

COMMENT ON TABLE utilisateurs IS 'Tous les comptes : super_admin, directeur, secrétaire, enseignant, parent, élève';
COMMENT ON COLUMN utilisateurs.mot_de_passe IS 'Hash bcrypt — jamais stocker en clair';

-- ═══════════════════════
-- TABLE CLASSES
-- ═══════════════════════
CREATE TABLE classes (
  id              SERIAL PRIMARY KEY,
  nom             VARCHAR(100) NOT NULL,
  niveau          VARCHAR(50)  NOT NULL,  -- ex: Primaire, Secondaire
  enseignant_id   INTEGER REFERENCES utilisateurs(id) ON DELETE SET NULL,
  capacite        SMALLINT     DEFAULT 30,
  annee_scolaire  VARCHAR(10)  NOT NULL DEFAULT '2024-2025',
  salle           VARCHAR(50),
  tenant_id       INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ  DEFAULT NOW(),
  updated_at      TIMESTAMPTZ  DEFAULT NOW(),
  UNIQUE(nom, annee_scolaire, tenant_id)
);

COMMENT ON TABLE classes IS 'Classes ou groupes pédagogiques par année scolaire';

-- ═══════════════════════
-- TABLE MATIÈRES
-- ═══════════════════════
CREATE TABLE matieres (
  id             SERIAL PRIMARY KEY,
  nom            VARCHAR(100) NOT NULL,
  code           VARCHAR(20)  NOT NULL,
  coefficient    NUMERIC(3,1) DEFAULT 1,
  note_maximale  INTEGER      DEFAULT 100 CHECK (note_maximale IN (100,200,300,400)),
  -- note_maximale : barème haïtien (100=primaire, 200/300/400=secondaire)
  -- coefficient   : note_maximale / 100 (poids relatif dans la moyenne)
  description    TEXT,
  tenant_id      INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at     TIMESTAMPTZ  DEFAULT NOW(),
  UNIQUE(code, tenant_id)
);

COMMENT ON TABLE matieres IS 'Matières enseignées par établissement';

-- ═══════════════════════
-- TABLE ÉLÈVES
-- ═══════════════════════
CREATE TABLE eleves (
  id              SERIAL PRIMARY KEY,
  matricule       VARCHAR(30) UNIQUE NOT NULL,
  prenom          VARCHAR(100) NOT NULL,
  nom             VARCHAR(100) NOT NULL,
  date_naissance  DATE,
  sexe            CHAR(1) CHECK (sexe IN ('M', 'F')),
  classe_id       INTEGER REFERENCES classes(id) ON DELETE SET NULL,
  adresse         TEXT,
  contact_parent  VARCHAR(50),
  email_parent    VARCHAR(150),
  photo_url       VARCHAR(500),
  statut          statut_eleve DEFAULT 'actif',
  tenant_id       INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ  DEFAULT NOW(),
  updated_at      TIMESTAMPTZ  DEFAULT NOW()
);

COMMENT ON TABLE eleves IS 'Élèves inscrits — multi-tenant, isolés par tenant_id';
CREATE INDEX idx_eleves_tenant ON eleves(tenant_id);
CREATE INDEX idx_eleves_classe ON eleves(classe_id);
CREATE INDEX idx_eleves_nom ON eleves(nom, prenom);

-- FK utilisateurs.eleve_id → eleves(id) — ajoutée après création de eleves
ALTER TABLE utilisateurs ADD CONSTRAINT fk_utilisateurs_eleve
  FOREIGN KEY (eleve_id) REFERENCES eleves(id) ON DELETE SET NULL;
CREATE INDEX idx_utilisateurs_eleve ON utilisateurs(eleve_id);

-- ═══════════════════════
-- TABLE ÉVALUATIONS
-- ═══════════════════════
CREATE TABLE evaluations (
  id          SERIAL PRIMARY KEY,
  nom         VARCHAR(200) NOT NULL,
  matiere_id  INTEGER NOT NULL REFERENCES matieres(id) ON DELETE CASCADE,
  classe_id   INTEGER NOT NULL REFERENCES classes(id) ON DELETE CASCADE,
  date        DATE NOT NULL,
  coefficient NUMERIC(3,1) DEFAULT 1 CHECK (coefficient > 0 AND coefficient <= 5),
  type        type_evaluation DEFAULT 'Devoir',
  trimestre   trimestre_type DEFAULT 'T1',
  note_max    NUMERIC(4,1) DEFAULT 20,
  description TEXT,
  tenant_id   INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ  DEFAULT NOW(),
  updated_at  TIMESTAMPTZ  DEFAULT NOW()
);

COMMENT ON TABLE evaluations IS 'Devoirs, examens et évaluations';
CREATE INDEX idx_eval_classe ON evaluations(classe_id);
CREATE INDEX idx_eval_tenant ON evaluations(tenant_id);
CREATE INDEX idx_eval_trimestre ON evaluations(trimestre);

-- ═══════════════════════
-- TABLE NOTES
-- ═══════════════════════
CREATE TABLE notes (
  id              SERIAL PRIMARY KEY,
  eleve_id        INTEGER NOT NULL REFERENCES eleves(id) ON DELETE CASCADE,
  evaluation_id   INTEGER NOT NULL REFERENCES evaluations(id) ON DELETE CASCADE,
  note            NUMERIC(4,1) NOT NULL CHECK (note >= 0 AND note <= 20),
  commentaire     TEXT,
  saisie_par      INTEGER REFERENCES utilisateurs(id) ON DELETE SET NULL,
  tenant_id       INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ  DEFAULT NOW(),
  updated_at      TIMESTAMPTZ  DEFAULT NOW(),
  UNIQUE(eleve_id, evaluation_id)   -- une note par élève par évaluation
);

COMMENT ON TABLE notes IS 'Notes des élèves — UNIQUE par élève/évaluation, upsert possible';
CREATE INDEX idx_notes_eleve ON notes(eleve_id);
CREATE INDEX idx_notes_eval ON notes(evaluation_id);
CREATE INDEX idx_notes_tenant ON notes(tenant_id);

-- ═══════════════════════
-- TABLE INSCRIPTIONS
-- ═══════════════════════
CREATE TABLE inscriptions (
  id              SERIAL PRIMARY KEY,
  eleve_id        INTEGER NOT NULL REFERENCES eleves(id) ON DELETE CASCADE,
  classe_id       INTEGER NOT NULL REFERENCES classes(id) ON DELETE CASCADE,
  annee_scolaire  VARCHAR(10) NOT NULL,
  date_inscription DATE DEFAULT CURRENT_DATE,
  statut          statut_inscription DEFAULT 'confirmee',
  notes_admin     TEXT,
  tenant_id       INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ  DEFAULT NOW(),
  updated_at      TIMESTAMPTZ  DEFAULT NOW(),
  UNIQUE(eleve_id, classe_id, annee_scolaire)
);

COMMENT ON TABLE inscriptions IS 'Inscriptions annuelles des élèves dans les classes';
CREATE INDEX idx_insc_eleve ON inscriptions(eleve_id);
CREATE INDEX idx_insc_tenant ON inscriptions(tenant_id);

-- ═══════════════════════
-- TABLE EMPLOIS DU TEMPS (optionnel)
-- ═══════════════════════
CREATE TABLE emplois_du_temps (
  id              SERIAL PRIMARY KEY,
  classe_id       INTEGER NOT NULL REFERENCES classes(id) ON DELETE CASCADE,
  matiere_id      INTEGER NOT NULL REFERENCES matieres(id) ON DELETE CASCADE,
  enseignant_id   INTEGER REFERENCES utilisateurs(id) ON DELETE SET NULL,
  jour            SMALLINT CHECK (jour BETWEEN 1 AND 6),  -- 1=Lun, 6=Sam
  heure_debut     TIME NOT NULL,
  heure_fin       TIME NOT NULL,
  salle           VARCHAR(50),
  tenant_id       INTEGER NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ  DEFAULT NOW()
);

-- ═══════════════════════
-- TABLE AUDIT LOG
-- ═══════════════════════
CREATE TABLE audit_log (
  id              BIGSERIAL PRIMARY KEY,
  utilisateur_id  INTEGER REFERENCES utilisateurs(id) ON DELETE SET NULL,
  action          VARCHAR(50) NOT NULL,  -- 'CREATE','UPDATE','DELETE'
  table_cible     VARCHAR(50) NOT NULL,
  enregistrement_id INTEGER,
  donnees_avant   JSONB,
  donnees_apres   JSONB,
  ip_adresse      INET,
  tenant_id       INTEGER,
  created_at      TIMESTAMPTZ  DEFAULT NOW()
);

COMMENT ON TABLE audit_log IS 'Traçabilité de toutes les modifications importantes';
CREATE INDEX idx_audit_user ON audit_log(utilisateur_id);
CREATE INDEX idx_audit_table ON audit_log(table_cible);
CREATE INDEX idx_audit_date ON audit_log(created_at);

-- ═══════════════════════════════════════
-- ROW-LEVEL SECURITY (RLS)
-- ═══════════════════════════════════════
-- Active RLS sur toutes les tables multi-tenant
ALTER TABLE utilisateurs    ENABLE ROW LEVEL SECURITY;
ALTER TABLE classes         ENABLE ROW LEVEL SECURITY;
ALTER TABLE matieres        ENABLE ROW LEVEL SECURITY;
ALTER TABLE eleves          ENABLE ROW LEVEL SECURITY;
ALTER TABLE evaluations     ENABLE ROW LEVEL SECURITY;
ALTER TABLE notes           ENABLE ROW LEVEL SECURITY;
ALTER TABLE inscriptions    ENABLE ROW LEVEL SECURITY;

-- Paramètre de session pour le tenant courant
-- (défini par le backend via: SET app.tenant_id = X)

-- Policies RLS — isolation par tenant
CREATE POLICY tenant_isolation_utilisateurs ON utilisateurs
  USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::integer
         OR current_setting('app.role', true) = 'super_admin');

CREATE POLICY tenant_isolation_classes ON classes
  USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::integer
         OR current_setting('app.role', true) = 'super_admin');

CREATE POLICY tenant_isolation_eleves ON eleves
  USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::integer
         OR current_setting('app.role', true) = 'super_admin');

CREATE POLICY tenant_isolation_notes ON notes
  USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::integer
         OR current_setting('app.role', true) = 'super_admin');

CREATE POLICY tenant_isolation_evaluations ON evaluations
  USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::integer
         OR current_setting('app.role', true) = 'super_admin');

CREATE POLICY tenant_isolation_inscriptions ON inscriptions
  USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::integer
         OR current_setting('app.role', true) = 'super_admin');

CREATE POLICY tenant_isolation_matieres ON matieres
  USING (tenant_id = NULLIF(current_setting('app.tenant_id', true), '')::integer
         OR current_setting('app.role', true) = 'super_admin');

-- ═══════════════════════════════════════
-- FONCTIONS UTILITAIRES
-- ═══════════════════════════════════════

-- Fonction : calculer la moyenne d'un élève pour un trimestre
CREATE OR REPLACE FUNCTION moyenne_eleve(p_eleve_id INT, p_trimestre TEXT DEFAULT NULL)
RETURNS NUMERIC AS $$
DECLARE
  v_total   NUMERIC := 0;
  v_coef    NUMERIC := 0;
  v_moyenne NUMERIC;
BEGIN
  SELECT
    SUM(n.note * ev.coefficient),
    SUM(ev.coefficient)
  INTO v_total, v_coef
  FROM notes n
  JOIN evaluations ev ON n.evaluation_id = ev.id
  WHERE n.eleve_id = p_eleve_id
    AND (p_trimestre IS NULL OR ev.trimestre = p_trimestre::trimestre_type);

  IF v_coef IS NULL OR v_coef = 0 THEN RETURN NULL; END IF;
  RETURN ROUND(v_total / v_coef, 2);
END;
$$ LANGUAGE plpgsql STABLE;

-- Fonction : rang dans la classe
CREATE OR REPLACE FUNCTION rang_eleve_dans_classe(p_eleve_id INT, p_trimestre TEXT DEFAULT NULL)
RETURNS INT AS $$
DECLARE
  v_classe_id INT;
  v_rang      INT;
  v_moy       NUMERIC;
BEGIN
  SELECT classe_id INTO v_classe_id FROM eleves WHERE id = p_eleve_id;
  IF v_classe_id IS NULL THEN RETURN NULL; END IF;

  v_moy := moyenne_eleve(p_eleve_id, p_trimestre);
  IF v_moy IS NULL THEN RETURN NULL; END IF;

  SELECT COUNT(*) + 1 INTO v_rang
  FROM eleves e2
  WHERE e2.classe_id = v_classe_id
    AND e2.id <> p_eleve_id
    AND moyenne_eleve(e2.id, p_trimestre) > v_moy;

  RETURN v_rang;
END;
$$ LANGUAGE plpgsql STABLE;

-- Trigger : updated_at automatique
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Appliquer le trigger sur toutes les tables
CREATE TRIGGER trg_tenants_updated      BEFORE UPDATE ON tenants      FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_utilisateurs_updated BEFORE UPDATE ON utilisateurs FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_classes_updated      BEFORE UPDATE ON classes      FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_eleves_updated       BEFORE UPDATE ON eleves       FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_evaluations_updated  BEFORE UPDATE ON evaluations  FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_notes_updated        BEFORE UPDATE ON notes        FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_inscriptions_updated BEFORE UPDATE ON inscriptions FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ═══════════════════════════════════════
-- VUE : bulletin complet par élève
-- ═══════════════════════════════════════
CREATE OR REPLACE VIEW v_bulletins AS
SELECT
  e.id             AS eleve_id,
  e.matricule,
  e.prenom         AS eleve_prenom,
  e.nom            AS eleve_nom,
  c.nom            AS classe_nom,
  c.niveau,
  c.annee_scolaire,
  m.nom            AS matiere_nom,
  ev.nom           AS eval_nom,
  ev.type          AS eval_type,
  ev.trimestre,
  ev.coefficient,
  n.note,
  n.commentaire,
  CASE
    WHEN n.note >= 16 THEN 'Très bien'
    WHEN n.note >= 12 THEN 'Bien'
    WHEN n.note >= 10 THEN 'Assez bien'
    WHEN n.note IS NOT NULL THEN 'Insuffisant'
    ELSE '—'
  END AS appreciation,
  e.tenant_id
FROM eleves e
LEFT JOIN classes c    ON e.classe_id = c.id
LEFT JOIN evaluations ev ON ev.classe_id = c.id
LEFT JOIN matieres m   ON ev.matiere_id = m.id
LEFT JOIN notes n      ON n.eleve_id = e.id AND n.evaluation_id = ev.id;

-- ═══════════════════════════════════════
-- INDEX SUPPLÉMENTAIRES
-- ═══════════════════════════════════════
CREATE INDEX idx_utilisateurs_email  ON utilisateurs(email);
CREATE INDEX idx_utilisateurs_role   ON utilisateurs(role);
CREATE INDEX idx_utilisateurs_tenant ON utilisateurs(tenant_id);
CREATE INDEX idx_classes_tenant      ON classes(tenant_id);
CREATE INDEX idx_matieres_tenant     ON matieres(tenant_id);

-- ─── RESET TOKENS (mot de passe oublié) ──────────────────────
CREATE TABLE IF NOT EXISTS reset_tokens (
  id              SERIAL PRIMARY KEY,
  utilisateur_id  INT NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  token           VARCHAR(128) NOT NULL UNIQUE,
  expires_at      TIMESTAMPTZ NOT NULL,
  used            BOOLEAN DEFAULT FALSE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_reset_tokens_token   ON reset_tokens(token);
CREATE INDEX idx_reset_tokens_user    ON reset_tokens(utilisateur_id);

-- ─── RÉUNIONS PARENTALES ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS reunions_parentales (
  id              SERIAL PRIMARY KEY,
  titre           VARCHAR(200) NOT NULL,
  description     TEXT,
  date_heure      TIMESTAMPTZ NOT NULL,
  lieu            VARCHAR(200),
  classe_id       INT REFERENCES classes(id) ON DELETE SET NULL,
  organisateur_id INT NOT NULL REFERENCES utilisateurs(id),
  tenant_id       INT NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_reunions_tenant  ON reunions_parentales(tenant_id);
CREATE INDEX idx_reunions_date    ON reunions_parentales(date_heure);
CREATE INDEX idx_reunions_classe  ON reunions_parentales(classe_id);

-- RLS
ALTER TABLE reunions_parentales ENABLE ROW LEVEL SECURITY;
CREATE POLICY rls_reunions ON reunions_parentales
  USING (
    tenant_id = NULLIF(current_setting('app.tenant_id', TRUE), '')::INT
    OR current_setting('app.role', TRUE) = 'super_admin'
  );

-- ─── DEVOIRS ──────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS devoirs (
  id              SERIAL PRIMARY KEY,
  titre           VARCHAR(200) NOT NULL,
  description     TEXT,
  matiere_id      INT NOT NULL REFERENCES matieres(id) ON DELETE CASCADE,
  classe_id       INT NOT NULL REFERENCES classes(id) ON DELETE CASCADE,
  enseignant_id   INT NOT NULL REFERENCES utilisateurs(id),
  date_remise     DATE NOT NULL,
  tenant_id       INT NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_devoirs_tenant   ON devoirs(tenant_id);
CREATE INDEX idx_devoirs_classe   ON devoirs(classe_id);
CREATE INDEX idx_devoirs_matiere  ON devoirs(matiere_id);
CREATE INDEX idx_devoirs_remise   ON devoirs(date_remise);

ALTER TABLE devoirs ENABLE ROW LEVEL SECURITY;
CREATE POLICY rls_devoirs ON devoirs
  USING (
    tenant_id = NULLIF(current_setting('app.tenant_id', TRUE), '')::INT
    OR current_setting('app.role', TRUE) = 'super_admin'
  );

-- ─── DEVOIRS RENDUS (suivi par élève) ────────────────────────
CREATE TABLE IF NOT EXISTS devoirs_rendus (
  id          SERIAL PRIMARY KEY,
  devoir_id   INT NOT NULL REFERENCES devoirs(id) ON DELETE CASCADE,
  eleve_id    INT NOT NULL REFERENCES eleves(id) ON DELETE CASCADE,
  rendu       BOOLEAN DEFAULT FALSE,
  note        NUMERIC(5,2),
  commentaire TEXT,
  tenant_id   INT NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (devoir_id, eleve_id)
);
CREATE INDEX idx_devoirs_rendus_devoir ON devoirs_rendus(devoir_id);
CREATE INDEX idx_devoirs_rendus_eleve  ON devoirs_rendus(eleve_id);

-- ─── MESSAGERIE INTERNE ───────────────────────────────────────
CREATE TABLE IF NOT EXISTS messages_internes (
  id              SERIAL PRIMARY KEY,
  expediteur_id   INT NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  destinataire_id INT NOT NULL REFERENCES utilisateurs(id) ON DELETE CASCADE,
  sujet           VARCHAR(200) DEFAULT '(Sans objet)',
  corps           TEXT NOT NULL,
  lu              BOOLEAN DEFAULT FALSE,
  tenant_id       INT NOT NULL REFERENCES tenants(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_messages_dest   ON messages_internes(destinataire_id);
CREATE INDEX idx_messages_exped  ON messages_internes(expediteur_id);
CREATE INDEX idx_messages_tenant ON messages_internes(tenant_id);

-- ─── TRIGGER updated_at pour devoirs ──────────────────────────
CREATE TRIGGER trg_devoirs_updated_at
  BEFORE UPDATE ON devoirs
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Droits pour l'utilisateur applicatif
GRANT CONNECT ON DATABASE eduhaiti TO eduhaiti_user;
GRANT USAGE ON SCHEMA public TO eduhaiti_user;
GRAN