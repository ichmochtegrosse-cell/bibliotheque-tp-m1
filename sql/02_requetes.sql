-- =============================================================
-- PARTIE 2 : REQUÊTES SQL
-- Système de Gestion de Bibliothèque
-- =============================================================


-- -------------------------------------------------------------
-- REQUÊTE 1 : Auteurs prolifiques en Science Fiction
-- Lister les auteurs ayant rédigé plus de 3 livres de type
-- "Science Fiction", classés par nombre de livres décroissant
-- -------------------------------------------------------------
SELECT
    a.nom,
    a.prenom,
    COUNT(l.id_livre) AS nb_livres_sf
FROM Auteur a
JOIN Livre l    ON l.id_auteur = a.id_auteur
JOIN Genre g    ON g.id_genre  = l.id_genre
WHERE g.libelle = 'Science Fiction'
GROUP BY a.id_auteur, a.nom, a.prenom
HAVING COUNT(l.id_livre) > 3
ORDER BY nb_livres_sf DESC;


-- -------------------------------------------------------------
-- REQUÊTE 2 : Taux d'occupation des exemplaires
-- Pour chaque livre, calculer le % d'exemplaires actuellement
-- empruntés (date_retour IS NULL) par rapport au stock total
-- -------------------------------------------------------------
SELECT
    l.titre,
    COUNT(ex.id_exemplaire)                          AS stock_total,
    COUNT(em.id_emprunt)                             AS nb_empruntes,
    ROUND(
        COUNT(em.id_emprunt) * 100.0
        / NULLIF(COUNT(ex.id_exemplaire), 0),
        2
    )                                                AS taux_occupation_pct
FROM Livre l
JOIN Exemplaire ex  ON ex.id_livre     = l.id_livre
LEFT JOIN Emprunt em ON em.id_exemplaire = ex.id_exemplaire
                     AND em.date_retour IS NULL   -- uniquement les emprunts en cours
GROUP BY l.id_livre, l.titre
ORDER BY taux_occupation_pct DESC NULLS LAST;


-- -------------------------------------------------------------
-- REQUÊTE 3 : Alerte Retards
-- Inscrits (Nom, Prénom, Tél) ayant des emprunts non rendus
-- dont l'échéance est dépassée de plus de 10 jours
-- -------------------------------------------------------------
SELECT
    i.nom,
    i.prenom,
    COALESCE(i.telephone, 'Non renseigné') AS telephone,  -- Robustesse : inscrit sans téléphone
    l.titre,
    em.date_emprunt,
    (em.date_emprunt + em.delai_jours)     AS date_echeance,
    (CURRENT_DATE - (em.date_emprunt + em.delai_jours)) AS jours_retard
FROM Emprunt em
JOIN Inscrit    i  ON i.id_inscrit    = em.id_inscrit
JOIN Exemplaire ex ON ex.id_exemplaire = em.id_exemplaire
JOIN Livre      l  ON l.id_livre      = ex.id_livre
WHERE em.date_retour IS NULL
  AND (em.date_emprunt + em.delai_jours) < (CURRENT_DATE - INTERVAL '10 days')
ORDER BY jours_retard DESC;
