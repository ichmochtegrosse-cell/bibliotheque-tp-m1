"""
=============================================================
Interface Web Flask - Système de Gestion de Bibliothèque
TP M1 - Base de Données Relationnelle
=============================================================
"""

import os
from flask import Flask, render_template, request, jsonify, redirect, url_for, flash
import psycopg2
import psycopg2.extras
from datetime import date

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "bibliotheque-tp-m1-secret")

# -----------------------------------------------------------
# Configuration de la connexion PostgreSQL
# Peut être surchargée via variables d'environnement
# -----------------------------------------------------------
DB_CONFIG = {
    "host":     os.environ.get("DB_HOST",     "localhost"),
    "port":     int(os.environ.get("DB_PORT", 5432)),
    "dbname":   os.environ.get("DB_NAME",     "bibliotheque"),
    "user":     os.environ.get("DB_USER",     "postgres"),
    "password": os.environ.get("DB_PASSWORD", "postgres"),
}


def get_db():
    """Retourne une connexion PostgreSQL avec curseur DictCursor."""
    conn = psycopg2.connect(**DB_CONFIG)
    return conn


# ===========================================================
# ROUTES PRINCIPALES
# ===========================================================

@app.route("/")
def index():
    """Tableau de bord avec statistiques globales."""
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)

    stats = {}

    cur.execute("SELECT COUNT(*) AS nb FROM Inscrit")
    stats["inscrits"] = cur.fetchone()["nb"]

    cur.execute("SELECT COUNT(*) AS nb FROM Livre")
    stats["livres"] = cur.fetchone()["nb"]

    cur.execute("SELECT COUNT(*) AS nb FROM Exemplaire")
    stats["exemplaires"] = cur.fetchone()["nb"]

    cur.execute("SELECT COUNT(*) AS nb FROM Emprunt WHERE date_retour IS NULL")
    stats["emprunts_en_cours"] = cur.fetchone()["nb"]

    # Alertes retards > 10 jours
    cur.execute("""
        SELECT COUNT(*) AS nb FROM Emprunt
        WHERE date_retour IS NULL
          AND (date_emprunt + delai_jours) < (CURRENT_DATE - INTERVAL '10 days')
    """)
    stats["retards"] = cur.fetchone()["nb"]

    cur.close()
    conn.close()
    return render_template("index.html", stats=stats)


# -----------------------------------------------------------
# INSCRITS
# -----------------------------------------------------------

@app.route("/inscrits")
def inscrits():
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute("""
        SELECT i.*,
               COUNT(e.id_emprunt) FILTER (WHERE e.date_retour IS NULL) AS emprunts_actifs
        FROM Inscrit i
        LEFT JOIN Emprunt e ON e.id_inscrit = i.id_inscrit
        GROUP BY i.id_inscrit
        ORDER BY i.nom, i.prenom
    """)
    rows = cur.fetchall()
    cur.close()
    conn.close()
    return render_template("inscrits.html", inscrits=rows)


@app.route("/inscrits/nouveau", methods=["GET", "POST"])
def nouvel_inscrit():
    if request.method == "POST":
        nom       = request.form["nom"]
        prenom    = request.form["prenom"]
        email     = request.form["email"]
        telephone = request.form.get("telephone") or None
        try:
            conn = get_db()
            cur = conn.cursor()
            cur.execute(
                "INSERT INTO Inscrit (nom, prenom, email, telephone) VALUES (%s, %s, %s, %s)",
                (nom, prenom, email, telephone)
            )
            conn.commit()
            cur.close()
            conn.close()
            flash("Inscrit ajouté avec succès !", "success")
            return redirect(url_for("inscrits"))
        except psycopg2.Error as e:
            flash(f"Erreur : {e.pgerror or str(e)}", "danger")
    return render_template("form_inscrit.html")


# -----------------------------------------------------------
# LIVRES
# -----------------------------------------------------------

@app.route("/livres")
def livres():
    search = request.args.get("q", "")
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute("""
        SELECT l.id_livre, l.titre, l.isbn, l.annee_pub,
               a.nom || ' ' || a.prenom AS auteur,
               g.libelle AS genre,
               COUNT(ex.id_exemplaire) AS nb_exemplaires,
               COUNT(em.id_emprunt) FILTER (WHERE em.date_retour IS NULL) AS nb_empruntes
        FROM Livre l
        JOIN Auteur a     ON a.id_auteur = l.id_auteur
        JOIN Genre  g     ON g.id_genre  = l.id_genre
        LEFT JOIN Exemplaire ex ON ex.id_livre = l.id_livre
        LEFT JOIN Emprunt em    ON em.id_exemplaire = ex.id_exemplaire
        WHERE l.titre ILIKE %s
        GROUP BY l.id_livre, l.titre, l.isbn, l.annee_pub, a.nom, a.prenom, g.libelle
        ORDER BY l.titre
    """, (f"%{search}%",))
    rows = cur.fetchall()
    cur.close()
    conn.close()
    return render_template("livres.html", livres=rows, search=search)


# -----------------------------------------------------------
# EMPRUNTS
# -----------------------------------------------------------

@app.route("/emprunts")
def emprunts():
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute("""
        SELECT em.id_emprunt,
               i.nom || ' ' || i.prenom           AS inscrit,
               l.titre,
               em.id_exemplaire,
               em.date_emprunt,
               em.delai_jours,
               (em.date_emprunt + em.delai_jours) AS date_echeance,
               em.date_retour,
               CASE
                   WHEN em.date_retour IS NOT NULL THEN 'Rendu'
                   WHEN (em.date_emprunt + em.delai_jours) >= CURRENT_DATE THEN 'En cours'
                   ELSE 'En retard'
               END AS statut
        FROM Emprunt em
        JOIN Inscrit    i  ON i.id_inscrit     = em.id_inscrit
        JOIN Exemplaire ex ON ex.id_exemplaire = em.id_exemplaire
        JOIN Livre      l  ON l.id_livre       = ex.id_livre
        ORDER BY em.date_retour NULLS FIRST, em.date_emprunt DESC
    """)
    rows = cur.fetchall()
    cur.close()
    conn.close()
    return render_template("emprunts.html", emprunts=rows)


@app.route("/emprunts/nouveau", methods=["GET", "POST"])
def nouvel_emprunt():
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)

    if request.method == "POST":
        id_inscrit    = request.form["id_inscrit"]
        id_exemplaire = request.form["id_exemplaire"]
        delai         = request.form.get("delai_jours", 14)
        try:
            cur2 = conn.cursor()
            cur2.execute(
                "INSERT INTO Emprunt (id_inscrit, id_exemplaire, delai_jours) VALUES (%s, %s, %s)",
                (id_inscrit, id_exemplaire, delai)
            )
            conn.commit()
            cur2.close()
            conn.close()
            flash("Emprunt enregistré avec succès !", "success")
            return redirect(url_for("emprunts"))
        except psycopg2.Error as e:
            conn.rollback()
            flash(f"Erreur : {e.pgerror or str(e)}", "danger")

    # Listes pour le formulaire
    cur.execute("SELECT id_inscrit, nom || ' ' || prenom AS label FROM Inscrit ORDER BY nom")
    inscrits = cur.fetchall()

    cur.execute("""
        SELECT ex.id_exemplaire,
               l.titre || ' (ex. #' || ex.id_exemplaire || ')' AS label
        FROM Exemplaire ex
        JOIN Livre l ON l.id_livre = ex.id_livre
        WHERE NOT EXISTS (
            SELECT 1 FROM Emprunt e
            WHERE e.id_exemplaire = ex.id_exemplaire AND e.date_retour IS NULL
        )
        ORDER BY l.titre
    """)
    exemplaires = cur.fetchall()
    cur.close()
    conn.close()
    return render_template("form_emprunt.html", inscrits=inscrits, exemplaires=exemplaires)


@app.route("/emprunts/<int:id_emprunt>/retour", methods=["POST"])
def retour_emprunt(id_emprunt):
    """Enregistrer le retour d'un emprunt (déclenche tg_score_fidelite)."""
    try:
        conn = get_db()
        cur = conn.cursor()
        cur.execute(
            "UPDATE Emprunt SET date_retour = CURRENT_DATE WHERE id_emprunt = %s AND date_retour IS NULL",
            (id_emprunt,)
        )
        conn.commit()
        cur.close()
        conn.close()
        flash("Retour enregistré. Le score de fidélité a été mis à jour.", "success")
    except psycopg2.Error as e:
        flash(f"Erreur : {e.pgerror or str(e)}", "danger")
    return redirect(url_for("emprunts"))


# -----------------------------------------------------------
# REQUÊTES ANALYTIQUES
# -----------------------------------------------------------

@app.route("/rapports")
def rapports():
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)

    # Requête 1 : Auteurs prolifiques SF
    cur.execute("""
        SELECT a.nom, a.prenom, COUNT(l.id_livre) AS nb_livres_sf
        FROM Auteur a
        JOIN Livre l ON l.id_auteur = a.id_auteur
        JOIN Genre g ON g.id_genre  = l.id_genre
        WHERE g.libelle = 'Science Fiction'
        GROUP BY a.id_auteur, a.nom, a.prenom
        HAVING COUNT(l.id_livre) > 3
        ORDER BY nb_livres_sf DESC
    """)
    auteurs_sf = cur.fetchall()

    # Requête 2 : Taux d'occupation
    cur.execute("""
        SELECT l.titre,
               COUNT(ex.id_exemplaire) AS stock_total,
               COUNT(em.id_emprunt)    AS nb_empruntes,
               ROUND(COUNT(em.id_emprunt) * 100.0 / NULLIF(COUNT(ex.id_exemplaire), 0), 2) AS taux
        FROM Livre l
        JOIN Exemplaire ex  ON ex.id_livre = l.id_livre
        LEFT JOIN Emprunt em ON em.id_exemplaire = ex.id_exemplaire AND em.date_retour IS NULL
        GROUP BY l.id_livre, l.titre
        ORDER BY taux DESC NULLS LAST
    """)
    occupation = cur.fetchall()

    # Requête 3 : Alertes retards
    cur.execute("""
        SELECT i.nom, i.prenom,
               COALESCE(i.telephone, 'Non renseigné') AS telephone,
               l.titre,
               em.date_emprunt,
               (em.date_emprunt + em.delai_jours)      AS date_echeance,
               (CURRENT_DATE - (em.date_emprunt + em.delai_jours)) AS jours_retard
        FROM Emprunt em
        JOIN Inscrit    i  ON i.id_inscrit     = em.id_inscrit
        JOIN Exemplaire ex ON ex.id_exemplaire = em.id_exemplaire
        JOIN Livre      l  ON l.id_livre       = ex.id_livre
        WHERE em.date_retour IS NULL
          AND (em.date_emprunt + em.delai_jours) < (CURRENT_DATE - INTERVAL '10 days')
        ORDER BY jours_retard DESC
    """)
    retards = cur.fetchall()

    cur.close()
    conn.close()
    return render_template("rapports.html",
                           auteurs_sf=auteurs_sf,
                           occupation=occupation,
                           retards=retards)


# -----------------------------------------------------------
# API JSON (pour tests automatisés)
# -----------------------------------------------------------

@app.route("/api/stats_auteur/<int:id_auteur>")
def api_stats_auteur(id_auteur):
    """Endpoint JSON équivalent à sp_stats_auteur."""
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)

    cur.execute("SELECT nom, prenom FROM Auteur WHERE id_auteur = %s", (id_auteur,))
    auteur = cur.fetchone()
    if not auteur:
        return jsonify({"error": f"Auteur #{id_auteur} introuvable"}), 404

    cur.execute("SELECT COUNT(*) AS nb FROM Livre WHERE id_auteur = %s", (id_auteur,))
    nb_ouvrages = cur.fetchone()["nb"]

    cur.execute("""
        SELECT COUNT(em.id_emprunt) AS nb
        FROM Emprunt em
        JOIN Exemplaire ex ON ex.id_exemplaire = em.id_exemplaire
        JOIN Livre l       ON l.id_livre       = ex.id_livre
        WHERE l.id_auteur = %s
    """, (id_auteur,))
    nb_emprunts = cur.fetchone()["nb"]

    cur.execute("""
        SELECT g.libelle
        FROM Livre l JOIN Genre g ON g.id_genre = l.id_genre
        WHERE l.id_auteur = %s
        GROUP BY g.libelle ORDER BY COUNT(*) DESC LIMIT 1
    """, (id_auteur,))
    row = cur.fetchone()
    genre_top = row["libelle"] if row else None

    cur.close()
    conn.close()
    return jsonify({
        "auteur": f"{auteur['prenom']} {auteur['nom']}",
        "nb_ouvrages": nb_ouvrages,
        "nb_emprunts": nb_emprunts,
        "genre_predominant": genre_top,
    })


if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0", port=5000)
