-- =============================================================
-- JEU DE DONNÉES DE TEST
-- Système de Gestion de Bibliothèque
-- Couvre tous les cas testés dans le TP
-- =============================================================

-- -------------------------------------------------------------
-- GENRES
-- -------------------------------------------------------------
INSERT INTO Genre (libelle) VALUES
    ('Science Fiction'),
    ('Policier'),
    ('Roman Historique'),
    ('Philosophie'),
    ('Informatique'),
    ('Biographie');

-- -------------------------------------------------------------
-- AUTEURS
-- -------------------------------------------------------------
INSERT INTO Auteur (nom, prenom, nationalite) VALUES
    ('Asimov',      'Isaac',       'Américain'),   -- id 1 : auteur SF prolifique
    ('Dick',        'Philip K.',   'Américain'),   -- id 2 : auteur SF prolifique
    ('Herbert',     'Frank',       'Américain'),   -- id 3 : auteur SF
    ('Christie',    'Agatha',      'Britannique'), -- id 4 : policier
    ('Kant',        'Emmanuel',    'Allemand'),    -- id 5 : philosophie
    ('Knuth',       'Donald',      'Américain'),   -- id 6 : informatique
    ('Leblanc',     'Maurice',     'Français');    -- id 7 : policier

-- -------------------------------------------------------------
-- LIVRES (plusieurs par auteur SF pour tester la requête 1)
-- -------------------------------------------------------------
INSERT INTO Livre (titre, isbn, annee_pub, id_auteur, id_genre) VALUES
    -- Asimov SF (5 livres → doit apparaître dans requête 1)
    ('Fondation',                    '978-0-553-29335-7', 1951, 1, 1),
    ('Fondation et Empire',          '978-0-553-29337-1', 1952, 1, 1),
    ('Seconde Fondation',            '978-0-553-29336-4', 1953, 1, 1),
    ('Les Robots',                   '978-0-553-29438-5', 1950, 1, 1),
    ('Le Cycle des Robots',          '978-0-553-29382-1', 1982, 1, 1),
    -- Philip K. Dick SF (4 livres → doit apparaître dans requête 1)
    ('Blade Runner',                 '978-0-345-35182-3', 1968, 2, 1),
    ('Le Maître du Haut Château',    '978-0-679-74067-8', 1962, 2, 1),
    ('Ubik',                         '978-0-547-57239-8', 1969, 2, 1),
    ('VALIS',                        '978-0-679-73446-2', 1981, 2, 1),
    -- Herbert SF (3 livres → NE doit PAS apparaître, seuil > 3)
    ('Dune',                         '978-0-441-17271-9', 1965, 3, 1),
    ('Le Messie de Dune',            '978-0-441-56986-8', 1969, 3, 1),
    ('Les Enfants de Dune',          '978-0-441-10402-6', 1976, 3, 1),
    -- Agatha Christie Policier
    ('Dix Petits Nègres',            '978-0-007-13665-9', 1939, 4, 2),
    ('Le Meurtre de Roger Ackroyd',  '978-0-006-75497-5', 1926, 4, 2),
    -- Knuth Informatique
    ('The Art of Computer Programming', '978-0-201-03801-4', 1968, 6, 5);

-- -------------------------------------------------------------
-- INSCRITS (avec et sans téléphone pour tester la robustesse)
-- -------------------------------------------------------------
INSERT INTO Inscrit (nom, prenom, email, telephone, date_inscription, score_fidelite) VALUES
    ('Koné',      'Aminata',  'aminata.kone@email.ci',    '+225 07 01 02 03', '2023-09-01', 5),
    ('Traoré',    'Moussa',   'moussa.traore@gmail.com',  '+225 05 55 66 77', '2023-10-15', 2),
    ('Diabaté',   'Fatoumata','fatoumata.d@yahoo.fr',     NULL,               '2024-01-10', 0),  -- sans téléphone
    ('Coulibaly', 'Ibrahim',  'ibrahim.c@univ-fhb.edu.ci','+225 01 23 45 67', '2024-02-20', 8),
    ('Bamba',     'Mariam',   'mariam.bamba@outlook.com', '+225 07 77 88 99', '2024-03-05', 1);

-- -------------------------------------------------------------
-- EXEMPLAIRES (plusieurs exemplaires par livre populaire)
-- -------------------------------------------------------------
INSERT INTO Exemplaire (id_livre, etat) VALUES
    -- Fondation : 3 exemplaires
    (1, 'Bon'),   -- id 1
    (1, 'Neuf'),  -- id 2
    (1, 'Usé'),   -- id 3
    -- Blade Runner : 2 exemplaires
    (6, 'Bon'),   -- id 4
    (6, 'Bon'),   -- id 5
    -- Dune : 2 exemplaires
    (10, 'Neuf'), -- id 6
    (10, 'Bon'),  -- id 7
    -- Dix Petits Nègres : 1 exemplaire
    (13, 'Bon'),  -- id 8
    -- Ubik : 2 exemplaires
    (8, 'Bon'),   -- id 9
    (8, 'Usé');   -- id 10

-- -------------------------------------------------------------
-- EMPRUNTS — Cas de test variés
-- -------------------------------------------------------------

-- Emprunt en cours, dans les délais (inscrit 1, Fondation ex.1)
INSERT INTO Emprunt (id_inscrit, id_exemplaire, date_emprunt, delai_jours, date_retour)
VALUES (1, 1, CURRENT_DATE - 5, 14, NULL);

-- Emprunt terminé, rendu à temps → score +1 (inscrit 2, Blade Runner ex.4)
INSERT INTO Emprunt (id_inscrit, id_exemplaire, date_emprunt, delai_jours, date_retour)
VALUES (2, 4, CURRENT_DATE - 20, 14, CURRENT_DATE - 8);

-- Emprunt en RETARD > 10 jours → alerte requête 3 (inscrit 3, Dune ex.6)
INSERT INTO Emprunt (id_inscrit, id_exemplaire, date_emprunt, delai_jours, date_retour)
VALUES (3, 6, CURRENT_DATE - 40, 14, NULL);

-- Emprunt en RETARD > 10 jours → alerte requête 3 (inscrit 2, Ubik ex.9)
INSERT INTO Emprunt (id_inscrit, id_exemplaire, date_emprunt, delai_jours, date_retour)
VALUES (2, 9, CURRENT_DATE - 35, 14, NULL);

-- Emprunt en cours, légèrement en retard mais < 10j (ne doit PAS apparaître en alerte)
INSERT INTO Emprunt (id_inscrit, id_exemplaire, date_emprunt, delai_jours, date_retour)
VALUES (4, 7, CURRENT_DATE - 22, 14, NULL);

-- Emprunt rendu en retard → score -2 (inscrit 5, Dix Petits Nègres ex.8)
INSERT INTO Emprunt (id_inscrit, id_exemplaire, date_emprunt, delai_jours, date_retour)
VALUES (5, 8, CURRENT_DATE - 30, 14, CURRENT_DATE - 5);

-- =============================================================
-- MISE À JOUR MANUELLE des scores (simulation du trigger tg_score_fidelite)
-- À utiliser pour tester si les triggers ne sont pas encore actifs
-- UPDATE Inscrit SET score_fidelite = score_fidelite + 1 WHERE id_inscrit = 2; -- retour à temps
-- UPDATE Inscrit SET score_fidelite = GREATEST(score_fidelite - 2, 0) WHERE id_inscrit = 5; -- retard
-- =============================================================


-- =============================================================
-- TESTS DE VALIDATION
-- =============================================================

-- TEST 1 : Tentative d'emprunt d'un exemplaire déjà emprunté → doit lever une erreur
-- INSERT INTO Emprunt (id_inscrit, id_exemplaire, date_emprunt, delai_jours)
-- VALUES (4, 1, CURRENT_DATE, 7);
-- ATTENDU : ERREUR "exemplaire #1 est déjà en cours d'emprunt"

-- TEST 2 : Email invalide → doit être rejeté par la contrainte CHECK
-- INSERT INTO Inscrit (nom, prenom, email, telephone)
-- VALUES ('Test', 'User', 'email_invalide', NULL);
-- ATTENDU : ERREUR violation de contrainte ck_inscrit_email_format

-- TEST 3 : Délai > 30 jours → doit être rejeté
-- INSERT INTO Emprunt (id_inscrit, id_exemplaire, date_emprunt, delai_jours)
-- VALUES (1, 2, CURRENT_DATE, 45);
-- ATTENDU : ERREUR violation de contrainte ck_emprunt_delai
