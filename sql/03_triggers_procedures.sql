-- =============================================================
-- PARTIE 3 : PROGRAMMATION AVANCÉE
-- Triggers et Procédures Stockées
-- =============================================================


-- =============================================================
-- 3a. TRIGGER : tg_verif_dispo
-- Avant chaque insertion dans Emprunt, vérifier que l'exemplaire
-- n'est pas déjà emprunté (non rendu). Si c'est le cas, bloquer
-- l'insertion avec un message d'erreur explicite.
-- =============================================================

-- Fonction déclenchée par le trigger
CREATE OR REPLACE FUNCTION fn_verif_dispo()
RETURNS TRIGGER AS $$
DECLARE
    v_titre     VARCHAR(200);
    v_inscrit   VARCHAR(200);
BEGIN
    -- Vérifier si l'exemplaire est actuellement emprunté (non rendu)
    IF EXISTS (
        SELECT 1
        FROM Emprunt
        WHERE id_exemplaire = NEW.id_exemplaire
          AND date_retour IS NULL
    ) THEN
        -- Récupérer le titre pour un message d'erreur explicite
        SELECT l.titre
        INTO v_titre
        FROM Exemplaire ex
        JOIN Livre l ON l.id_livre = ex.id_livre
        WHERE ex.id_exemplaire = NEW.id_exemplaire;

        RAISE EXCEPTION
            'EMPRUNT REFUSÉ : L''exemplaire #% (%) est déjà en cours d''emprunt et n''a pas encore été rendu.',
            NEW.id_exemplaire,
            COALESCE(v_titre, 'Titre inconnu');
    END IF;

    RETURN NEW;  -- Autoriser l'insertion si l'exemplaire est disponible
END;
$$ LANGUAGE plpgsql;

-- Création du trigger (BEFORE INSERT sur la table Emprunt)
DROP TRIGGER IF EXISTS tg_verif_dispo ON Emprunt;
CREATE TRIGGER tg_verif_dispo
    BEFORE INSERT ON Emprunt
    FOR EACH ROW
    EXECUTE FUNCTION fn_verif_dispo();


-- =============================================================
-- 3b. PROCÉDURE STOCKÉE : sp_stats_auteur
-- Prend en paramètre un id_auteur et affiche :
--   - Le nombre total d'ouvrages écrits
--   - Le nombre total d'emprunts générés par ses ouvrages
--   - Le genre le plus fréquent pour cet auteur
-- =============================================================

CREATE OR REPLACE PROCEDURE sp_stats_auteur(p_id_auteur INTEGER)
LANGUAGE plpgsql AS $$
DECLARE
    v_nom_auteur    VARCHAR(200);
    v_nb_ouvrages   INTEGER;
    v_nb_emprunts   INTEGER;
    v_genre_top     VARCHAR(50);
BEGIN
    -- Vérifier que l'auteur existe
    SELECT nom || ' ' || prenom
    INTO v_nom_auteur
    FROM Auteur
    WHERE id_auteur = p_id_auteur;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Auteur avec id=% introuvable.', p_id_auteur;
    END IF;

    -- 1) Nombre total d'ouvrages écrits
    SELECT COUNT(*)
    INTO v_nb_ouvrages
    FROM Livre
    WHERE id_auteur = p_id_auteur;

    -- 2) Nombre total d'emprunts générés par ses ouvrages
    SELECT COUNT(em.id_emprunt)
    INTO v_nb_emprunts
    FROM Emprunt em
    JOIN Exemplaire ex ON ex.id_exemplaire = em.id_exemplaire
    JOIN Livre      l  ON l.id_livre       = ex.id_livre
    WHERE l.id_auteur = p_id_auteur;

    -- 3) Genre le plus fréquent (en cas d'égalité, prendre le premier alphabétiquement)
    SELECT g.libelle
    INTO v_genre_top
    FROM Livre l
    JOIN Genre g ON g.id_genre = l.id_genre
    WHERE l.id_auteur = p_id_auteur
    GROUP BY g.libelle
    ORDER BY COUNT(*) DESC, g.libelle ASC
    LIMIT 1;

    -- Affichage des résultats
    RAISE NOTICE '========================================';
    RAISE NOTICE 'STATISTIQUES AUTEUR : %', v_nom_auteur;
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Nombre total d''ouvrages  : %', v_nb_ouvrages;
    RAISE NOTICE 'Nombre total d''emprunts  : %', v_nb_emprunts;
    RAISE NOTICE 'Genre le plus fréquent   : %', COALESCE(v_genre_top, 'Aucun genre associé');
    RAISE NOTICE '========================================';
END;
$$;

-- Exemple d'appel :
-- CALL sp_stats_auteur(1);


-- =============================================================
-- 3c. GESTION DES "GROS LECTEURS" — Score de Fidélité
-- La colonne score_fidelite est déjà définie dans le schéma (01_schema.sql).
-- Ce trigger s'exécute à chaque UPDATE sur Emprunt (retour d'un exemplaire).
--   +1 point si rendu à temps (date_retour <= date_emprunt + delai_jours)
--   -2 points si rendu en retard
-- =============================================================

CREATE OR REPLACE FUNCTION fn_score_fidelite()
RETURNS TRIGGER AS $$
BEGIN
    -- Le trigger se déclenche quand date_retour passe de NULL à une date (= retour)
    IF OLD.date_retour IS NULL AND NEW.date_retour IS NOT NULL THEN

        IF NEW.date_retour <= (NEW.date_emprunt + NEW.delai_jours) THEN
            -- Rendu à temps : +1 point
            UPDATE Inscrit
            SET score_fidelite = score_fidelite + 1
            WHERE id_inscrit = NEW.id_inscrit;

            RAISE NOTICE 'Score fidélité inscrit #% : +1 (retour à temps)', NEW.id_inscrit;
        ELSE
            -- Rendu en retard : -2 points (le score ne descend pas sous 0)
            UPDATE Inscrit
            SET score_fidelite = GREATEST(score_fidelite - 2, 0)
            WHERE id_inscrit = NEW.id_inscrit;

            RAISE NOTICE 'Score fidélité inscrit #% : -2 (retard de % jours)',
                NEW.id_inscrit,
                (NEW.date_retour - (NEW.date_emprunt + NEW.delai_jours));
        END IF;

    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Création du trigger (AFTER UPDATE sur la table Emprunt)
DROP TRIGGER IF EXISTS tg_score_fidelite ON Emprunt;
CREATE TRIGGER tg_score_fidelite
    AFTER UPDATE ON Emprunt
    FOR EACH ROW
    EXECUTE FUNCTION fn_score_fidelite();
