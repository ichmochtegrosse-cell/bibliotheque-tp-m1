# 📚 Système de Gestion de Bibliothèque — TP M1 BD Relationnelle

> Projet de Base de Données Relationnelle — Master 1  
> Technologies : **PostgreSQL · Python · Flask · Bootstrap 5**

---

## 🗂️ Structure du projet

```
bibliotheque/
├── sql/
│   ├── 01_schema.sql              # DDL : création des tables et contraintes
│   ├── 02_requetes.sql            # Requêtes analytiques (parties 2a, 2b, 2c)
│   ├── 03_triggers_procedures.sql # Triggers et procédures stockées (partie 3)
│   └── 04_donnees_test.sql        # Jeu de données de test
├── app/
│   ├── app.py                     # Application Flask
│   ├── requirements.txt           # Dépendances Python
│   └── templates/                 # Interface HTML (Bootstrap 5)
│       ├── base.html
│       ├── index.html             # Tableau de bord
│       ├── inscrits.html
│       ├── livres.html
│       ├── emprunts.html
│       ├── rapports.html          # Affichage des 3 requêtes SQL
│       ├── form_inscrit.html
│       └── form_emprunt.html
└── README.md
```

---

## 🏗️ Schéma de la base de données

### Modèle Logique des Données (MLD)

```
Genre        (id_genre PK, libelle)
Auteur       (id_auteur PK, nom, prenom, nationalite)
Livre        (id_livre PK, titre, isbn, annee_pub, id_auteur FK→Auteur, id_genre FK→Genre)
Exemplaire   (id_exemplaire PK, id_livre FK→Livre, etat)
Inscrit      (id_inscrit PK, nom, prenom, email UNIQUE, telephone, date_inscription, score_fidelite)
Emprunt      (id_emprunt PK, id_inscrit FK→Inscrit, id_exemplaire FK→Exemplaire,
              date_emprunt, delai_jours CHECK(1..30), date_retour)
```

### Contraintes notables
| Contrainte | Description |
|-----------|-------------|
| `ck_emprunt_delai` | Délai d'emprunt limité à **30 jours max** |
| `ck_inscrit_email_format` | Email validé par expression régulière |
| `uq_inscrit_email` | Email **unique** par inscrit |
| `ON DELETE CASCADE` | Livre supprimé → exemplaires supprimés |
| `ON DELETE RESTRICT` | Genre utilisé → suppression bloquée |

---

## 🚀 Installation et lancement

### Prérequis
- PostgreSQL ≥ 14
- Python ≥ 3.10
- VS Code (recommandé)

### 1. Cloner le projet

```bash
git clone https://github.com/<votre-username>/bibliotheque-tp-m1.git
cd bibliotheque-tp-m1
```

### 2. Créer la base de données PostgreSQL

```bash
psql -U postgres
```

```sql
CREATE DATABASE bibliotheque;
\c bibliotheque
\i sql/01_schema.sql
\i sql/03_triggers_procedures.sql
\i sql/04_donnees_test.sql
```

### 3. Lancer l'application Flask

```bash
cd app
pip install -r requirements.txt

# Configurer la connexion (optionnel, valeurs par défaut : localhost/postgres/postgres)
export DB_NAME=bibliotheque
export DB_USER=postgres
export DB_PASSWORD=votre_mot_de_passe

python app.py
```

Ouvrir dans le navigateur : **http://localhost:5000**

---

## 📋 Fonctionnalités implémentées

### Partie 1 — Structure DDL
- [x] Création de toutes les tables avec types appropriés
- [x] Contraintes d'intégrité référentielle (`ON DELETE CASCADE / RESTRICT`)
- [x] Contrainte de domaine : délai d'emprunt ≤ 30 jours
- [x] Email unique avec validation par regex
- [x] Index sur `Livre.titre` et `Inscrit.nom`

### Partie 2 — Requêtes SQL
- [x] **Auteurs prolifiques SF** : auteurs avec > 3 livres de genre Science Fiction
- [x] **Taux d'occupation** : % d'exemplaires empruntés / stock total par livre
- [x] **Alertes retards** : inscrits avec retard > 10 jours (gestion `NULL` téléphone)

### Partie 3 — Programmation Avancée
- [x] **Trigger `tg_verif_dispo`** : bloque l'emprunt d'un exemplaire déjà sorti
- [x] **Procédure `sp_stats_auteur`** : statistiques complètes par auteur
- [x] **Trigger `tg_score_fidelite`** : +1 si retour à temps, -2 si retard

### Interface Web (bonus)
- [x] Tableau de bord avec statistiques temps réel
- [x] CRUD Inscrits / Emprunts
- [x] Enregistrement des retours (déclenche le trigger score fidélité)
- [x] Page Rapports affichant les 3 requêtes analytiques

---

## 🧪 Tests

Des cas de test sont inclus dans `sql/04_donnees_test.sql` :

| Test | Comportement attendu |
|------|---------------------|
| Emprunt d'un exemplaire déjà sorti | ❌ Erreur trigger `tg_verif_dispo` |
| Email invalide | ❌ Erreur contrainte `CHECK` |
| Délai > 30 jours | ❌ Erreur contrainte `CHECK` |
| Retour à temps | ✅ Score fidélité +1 |
| Retour en retard | ✅ Score fidélité -2 |

Pour exécuter les requêtes analytiques directement :

```bash
psql -U postgres -d bibliotheque -f sql/02_requetes.sql
```

Pour tester la procédure stockée :

```sql
\c bibliotheque
CALL sp_stats_auteur(1);  -- Statistiques pour l'auteur id=1 (Asimov)
```

---

## 👥 Équipe

| Membre | Rôle |
|--------|------|
| [Nom 1] | DDL, Triggers, Procédures |
| [Nom 2] | Requêtes SQL, Interface Flask |

---

## 📄 Licence

Projet académique — Master 1 Informatique · 2025
