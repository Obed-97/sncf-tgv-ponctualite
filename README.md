# 🚄 Ponctualité des TGV en France (2018-2026)

Analyse de la régularité mensuelle de **130 liaisons TGV** entre janvier 2018 et septembre 2026, à partir des données ouvertes de la SNCF.
Le projet couvre toute la chaîne : **nettoyage des données en Python, base SQLite, analyse en SQL, visualisation et restitution des résultats.**

**Outils** : Python (pandas, matplotlib) · SQL (SQLite) · Jupyter · Git

---

## 🎯 Les questions posées

1. La ponctualité des TGV s'améliore-t-elle depuis 2018 ?
2. Y a-t-il des périodes de l'année plus difficiles que d'autres ?
3. Quelles liaisons sont les plus et les moins ponctuelles ?
4. Quelles sont les principales causes des retards ?

---

## 📌 Résultats clés

| Constat | Chiffre |
|---|---|
| Trains à l'heure en 2025 | **84,9 %** |
| Pire mois de l'année (2022-2025) | **Juillet** : 18,7 % de trains en retard |
| Meilleur mois | **Février** : 11,0 % de trains en retard |
| Trains annulés | **7,6 %** en 2018 → **0,75 %** en 2025 |
| Retards de plus d'une heure | **1,8 %** en 2024 → **3,0 %** en 2025 |
| Liaison la plus en retard en 2025 | **Paris Est → Stuttgart** : 56,5 % |

### 1. Une ponctualité stable, autour de 85 %

![Ponctualité annuelle](figures/01_ponctualite_annuelle.png)

Après un point bas en 2018, année marquée par un taux d'annulation élevé (7,6 %, probablement lié au mouvement social du printemps), la ponctualité progresse jusqu'en 2021. Les années 2020-2021 sont à lire avec prudence : le nombre de trains a fortement baissé pendant la crise sanitaire. Depuis 2022, le taux reste stable entre 85 et 86 %.

### 2. L'été est la période critique

![Saisonnalité](figures/02_saisonnalite.png)

Juin et juillet concentrent le plus de retards (forte affluence, chaleur, travaux d'été). Novembre ressort aussi. Février est le mois le plus ponctuel.

### 3. Moins d'annulations, mais plus de très gros retards

![Gros retards](figures/03_gros_retards.png)

C'est le constat le plus marquant : alors que la ponctualité globale et les annulations s'améliorent, **la part des trains arrivés avec plus d'une heure de retard a presque doublé en 2025**. Ce signal mériterait une analyse plus fine, par liaison et par cause.

### 4. Des causes très partagées

![Causes des retards](figures/04_causes_retards.png)

Quatre causes pèsent chacune environ 20 % : causes externes (météo, obstacles sur la voie…), gestion du trafic, infrastructure et matériel roulant. Réduire les retards demande donc d'agir sur plusieurs leviers à la fois.

### 5. Les liaisons les plus en retard en 2025

![Top liaisons en retard](figures/05_top_liaisons_retard.png)

Les liaisons internationales vers l'Allemagne (Stuttgart, Francfort) et plusieurs liaisons au départ ou à destination de Lyon sont les plus touchées. Paris Est → Stuttgart passe de 16 % de trains en retard en 2019 à 56,5 % en 2025.

---

## 🧹 Qualité des données

Le contrôle qualité (`sql/00_controle_qualite.sql`) a mis en évidence plusieurs points, traités dans `src/load_data.py` :

- **Faux doublons** : depuis juillet 2025, certaines liaisons apparaissent deux fois le même mois (une ligne *National*, une ligne *International*). La clé d'une ligne est donc `mois + service + gare de départ + gare d'arrivée`.
- **Avril-mai 2020** : des lignes avec 0 train prévu mais des trains annulés (crise sanitaire).
- **Valeurs impossibles** : des nombres de retards négatifs et des avances moyennes de plus d'une heure.
- **Colonnes de commentaires** presque vides, supprimées.

Les 125 lignes suspectes **ne sont pas supprimées** : elles sont signalées par une colonne `anomalie = 1` et exclues des calculs. Les choix de nettoyage restent ainsi traçables et réversibles.

**Méthode de calcul** : les taux sont calculés en `SUM(retards) / SUM(trains)` et non en moyenne des taux, pour que chaque liaison pèse selon son nombre de trains.

> ⚠️ **Limite** : un même TGV peut compter dans plusieurs liaisons. Les taux calculés ici portent sur l'ensemble des liaisons et ne correspondent pas à la régularité globale officielle publiée par la SNCF.

---

## 🗂️ Structure du projet

```
sncf-tgv-ponctualite/
├── data/
│   ├── raw/                      # Données brutes (CSV SNCF)
│   └── processed/                # Base SQLite générée (non versionnée)
├── src/
│   └── load_data.py              # Nettoyage et chargement dans SQLite
├── sql/
│   ├── 00_controle_qualite.sql   # Contrôles de qualité des données
│   └── 01_analyses_metier.sql    # 10 requêtes d'analyse métier
├── notebooks/
│   └── 02_visualisations.ipynb   # Graphiques et conclusions
├── figures/                      # Graphiques exportés
├── requirements.txt
└── README.md
```

---

## ▶️ Reproduire l'analyse

```bash
git clone https://github.com/<votre-compte>/sncf-tgv-ponctualite.git
cd sncf-tgv-ponctualite

python3 -m venv .venv
source .venv/bin/activate            # Windows : .venv\Scripts\activate
pip install -r requirements.txt

python src/load_data.py                                        # crée la base SQLite
sqlite3 -header -column data/processed/sncf.db < sql/01_analyses_metier.sql
jupyter nbconvert --to notebook --execute --inplace notebooks/02_visualisations.ipynb
```

---

## 🧠 Compétences mises en œuvre

- **Python / pandas** : import d'un CSV mal formé (BOM, séparateur `;`, retours à la ligne dans les champs), renommage, création d'indicateurs, contrôle qualité
- **SQL** : agrégations, `GROUP BY` / `HAVING`, taux pondérés, pivot avec `CASE WHEN`, filtres `LIKE`, index
- **Data visualisation** : graphiques sobres, titres qui énoncent la conclusion, mise en avant d'un seul élément par graphique
- **Esprit critique sur les données** : détection d'anomalies, documentation des limites

---

## 📚 Source des données

[Régularité mensuelle TGV par liaisons](https://www.data.gouv.fr/datasets/regularite-mensuelle-tgv-par-liaisons), SNCF Voyageurs / AQST, sur data.gouv.fr. Licence ODbL.

---

## 👤 Auteur

**Obède De-djekounyom**, Data Analyst
<!-- Ajoute ici ton lien LinkedIn : [LinkedIn](https://www.linkedin.com/in/...) -->
