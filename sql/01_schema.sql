-- =============================================================
-- PROJET TP M1 - BASE DE DONNÉES RELATIONNELLE
-- Système de Gestion de Bibliothèque
-- Base : PostgreSQL
-- Groupe : 2 personnes
-- =============================================================

-- Suppression des tables dans l'ordre inverse des dépendances
DROP TABLE IF EXISTS Emprunt CASCADE;
DROP TABLE IF EXISTS Exemplaire CASCADE;
DROP TABLE IF EXISTS Livre CASCADE;
DROP TABLE IF EXISTS Auteur CASCADE;
DROP TABLE IF EXISTS Inscrit CASCADE;
DROP TABLE IF EXISTS Genre CASCADE;

-- =============================================================
-- TABLE : Genre
-- Référentiel des types/genres de livres
-- =============================================================
CREATE TABLE Genre (
    id_genre    SERIAL PRIMARY KEY,
    libelle     VARCHAR(50) NOT NULL UNIQUE
);

-- =============================================================
-- TABLE : Auteur
-- Informations sur les auteurs des livres
-- =============================================================
CREATE TABLE Auteur (
    id_auteur   SERIAL PRIMARY KEY,
    nom         VARCHAR(100) NOT NULL,
    prenom      VARCHAR(100) NOT NULL,
    nationalite VARCHAR(50)
);

-- =============================================================
-- TABLE : Livre
-- Catalogue des ouvrages disponibles en bibliothèque
-- =============================================================
CREATE TABLE Livre (
    id_livre    SERIAL PRIMARY KEY,
    titre       VARCHAR(200) NOT NULL,
    isbn        VARCHAR(20)  UNIQUE,
    annee_pub   INTEGER,
    id_auteur   INTEGER NOT NULL,
    id_genre    INTEGER NOT NULL,

    -- Clé étrangère : si un auteur est supprimé, ses livres le sont aussi
    CONSTRAINT fk_livre_auteur
        FOREIGN KEY (id_auteur) REFERENCES Auteur(id_auteur)
        ON DELETE CASCADE,

    -- Clé étrangère : on interdit la suppression d'un genre tant qu'il existe des livres
    CONSTRAINT fk_livre_genre
        FOREIGN KEY (id_genre) REFERENCES Genre(id_genre)
        ON DELETE RESTRICT
);

-- Index pour accélérer les recherches par titre (exigence d'optimisation)
CREATE INDEX idx_livre_titre ON Livre(titre);

-- =============================================================
-- TABLE : Exemplaire
-- Chaque exemplaire physique d'un livre
-- =============================================================
CREATE TABLE Exemplaire (
    id_exemplaire   SERIAL PRIMARY KEY,
    id_livre        INTEGER NOT NULL,
    etat            VARCHAR(20) NOT NULL DEFAULT 'Bon'
                        CHECK (etat IN ('Neuf', 'Bon', 'Usé', 'Hors service')),

    CONSTRAINT fk_exemplaire_livre
        FOREIGN KEY (id_livre) REFERENCES Livre(id_livre)
        ON DELETE CASCADE
);

-- =============================================================
-- TABLE : Inscrit
-- Membres inscrits à la bibliothèque
-- =============================================================
CREATE TABLE Inscrit (
    id_inscrit      SERIAL PRIMARY KEY,
    nom             VARCHAR(100) NOT NULL,
    prenom          VARCHAR(100) NOT NULL,
    email           VARCHAR(150) NOT NULL,
    telephone       VARCHAR(20),          -- Peut être NULL (robustesse : inscrit sans téléphone)
    date_inscription DATE NOT NULL DEFAULT CURRENT_DATE,
    score_fidelite  INTEGER NOT NULL DEFAULT 0,  -- Utilisé par le trigger de fidélité (Partie 3c)

    -- L'email doit être unique
    CONSTRAINT uq_inscrit_email UNIQUE (email),

    -- Validation du format email via expression régulière
    CONSTRAINT ck_inscrit_email_format
        CHECK (email ~* '^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$')
);

-- Index pour accélérer les recherches par nom (exigence d'optimisation)
CREATE INDEX idx_inscrit_nom ON Inscrit(nom);

-- =============================================================
-- TABLE : Emprunt
-- Historique et suivi des emprunts d'exemplaires
-- =============================================================
CREATE TABLE Emprunt (
    id_emprunt      SERIAL PRIMARY KEY,
    id_inscrit      INTEGER NOT NULL,
    id_exemplaire   INTEGER NOT NULL,
    date_emprunt    DATE NOT NULL DEFAULT CURRENT_DATE,
    delai_jours     INTEGER NOT NULL DEFAULT 14,   -- Durée accordée en jours
    date_retour     DATE,                           -- NULL = non encore rendu

    -- Contrainte de domaine : le délai ne peut pas dépasser 30 jours
    CONSTRAINT ck_emprunt_delai
        CHECK (delai_jours BETWEEN 1 AND 30),

    -- Cohérence temporelle : la date de retour ne peut pas précéder l'emprunt
    CONSTRAINT ck_emprunt_dates
        CHECK (date_retour IS NULL OR date_retour >= date_emprunt),

    CONSTRAINT fk_emprunt_inscrit
        FOREIGN KEY (id_inscrit) REFERENCES Inscrit(id_inscrit)
        ON DELETE RESTRICT,   -- On garde l'historique si l'inscrit est supprimé

    CONSTRAINT fk_emprunt_exemplaire
        FOREIGN KEY (id_exemplaire) REFERENCES Exemplaire(id_exemplaire)
        ON DELETE RESTRICT    -- On garde l'historique si l'exemplaire est retiré
);
