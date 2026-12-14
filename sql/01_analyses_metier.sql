-- =============================================================
-- 01 - Analyses métier : la ponctualité des TGV
-- Base : data/processed/sncf.db   Table : regularite
--
-- Règles appliquées dans toutes les requêtes :
--   * on exclut les lignes suspectes : WHERE anomalie = 0
--   * un taux se calcule avec SUM(...) / SUM(...), jamais avec AVG(taux) :
--     une liaison de 3 000 trains doit peser plus qu'une liaison de 50 trains
--   * 1.0 * ... force une division décimale (en SQLite, 7 / 10 = 0)
--   * les taux sont calculés sur l'ensemble des liaisons : ce n'est pas
--     la régularité officielle globale TGV publiée par la SNCF
-- =============================================================


-- -------------------------------------------------------------
-- Q1. Comment la ponctualité et les annulations évoluent-elles depuis 2018 ?
--     (exemple corrigé)
-- -------------------------------------------------------------
SELECT annee,
       SUM(nb_prevus)                                                     AS trains_prevus,
       ROUND(100.0 * SUM(nb_annules) / SUM(nb_prevus), 2)                 AS pct_annules,
       ROUND(100.0 * (1 - 1.0 * SUM(nb_retard_arrivee) / SUM(nb_circules)), 1) AS pct_a_l_heure
FROM regularite
WHERE anomalie = 0
GROUP BY annee
ORDER BY annee;


-- -------------------------------------------------------------
-- Q2. Quelles liaisons ont été les plus en retard en 2025 ?
--     (exemple corrigé)
--     HAVING écarte les petites liaisons, dont le taux n'est pas fiable
-- -------------------------------------------------------------
SELECT liaison,
       SUM(nb_circules)                                            AS trains_circules,
       ROUND(100.0 * SUM(nb_retard_arrivee) / SUM(nb_circules), 1) AS pct_en_retard
FROM regularite
WHERE anomalie = 0
  AND annee = 2025
GROUP BY liaison
HAVING SUM(nb_circules) >= 1000
ORDER BY pct_en_retard DESC
LIMIT 10;


-- -------------------------------------------------------------
-- Q3. Quelles sont les 10 liaisons les PLUS ponctuelles en 2025 ?
--     Même requête que Q2, tri inversé (ASC au lieu de DESC)
-- -------------------------------------------------------------
SELECT liaison,
       SUM(nb_circules)                                            AS trains_circules,
       ROUND(100.0 * SUM(nb_retard_arrivee) / SUM(nb_circules), 1) AS pct_en_retard
FROM regularite
WHERE anomalie = 0
  AND annee = 2025
GROUP BY liaison
HAVING SUM(nb_circules) >= 1000
ORDER BY pct_en_retard ASC
LIMIT 10;


-- -------------------------------------------------------------
-- Q4. Quel est le mois de l'année le plus difficile ? (2022-2025)
--     On prend 4 années complètes, hors Covid, pour lisser les effets ponctuels
-- -------------------------------------------------------------
SELECT num_mois,
       SUM(nb_circules)                                            AS trains_circules,
       ROUND(100.0 * SUM(nb_retard_arrivee) / SUM(nb_circules), 1) AS pct_en_retard
FROM regularite
WHERE anomalie = 0
  AND annee BETWEEN 2022 AND 2025
GROUP BY num_mois
ORDER BY pct_en_retard DESC;


-- -------------------------------------------------------------
-- Q5. National ou International : quel service est le plus en retard ?
--     On affiche la période couverte pour vérifier que la comparaison est équitable
-- -------------------------------------------------------------
SELECT service,
       MIN(mois)                                                   AS premier_mois,
       MAX(mois)                                                   AS dernier_mois,
       SUM(nb_circules)                                            AS trains_circules,
       ROUND(100.0 * SUM(nb_annules) / SUM(nb_prevus), 2)          AS pct_annules,
       ROUND(100.0 * SUM(nb_retard_arrivee) / SUM(nb_circules), 1) AS pct_en_retard,
       ROUND(100.0 * SUM(nb_retard_60) / SUM(nb_circules), 2)      AS pct_retard_60min
FROM regularite
WHERE anomalie = 0
GROUP BY service;


-- -------------------------------------------------------------
-- Q6. Quelles gares de départ cumulent le plus de trains annulés ?
-- -------------------------------------------------------------
SELECT gare_depart,
       SUM(nb_prevus)                                     AS trains_prevus,
       SUM(nb_annules)                                    AS trains_annules,
       ROUND(100.0 * SUM(nb_annules) / SUM(nb_prevus), 2) AS pct_annules
FROM regularite
WHERE anomalie = 0
GROUP BY gare_depart
ORDER BY trains_annules DESC
LIMIT 10;


-- -------------------------------------------------------------
-- Q7. Quelle est la part des gros retards (> 60 min) chaque année ?
-- -------------------------------------------------------------
SELECT annee,
       SUM(nb_circules)                                       AS trains_circules,
       SUM(nb_retard_60)                                      AS retards_60min,
       ROUND(100.0 * SUM(nb_retard_60) / SUM(nb_circules), 2) AS pct_retard_60min
FROM regularite
WHERE anomalie = 0
GROUP BY annee
ORDER BY annee;


-- -------------------------------------------------------------
-- Q8. Les liaisons de Lille : lesquelles sont les plus en retard ?
--     (toutes années confondues)
-- -------------------------------------------------------------
SELECT liaison,
       SUM(nb_circules)                                            AS trains_circules,
       ROUND(AVG(duree_moy_min))                                   AS duree_moy_min,
       ROUND(100.0 * SUM(nb_retard_arrivee) / SUM(nb_circules), 1) AS pct_en_retard
FROM regularite
WHERE anomalie = 0
  AND liaison LIKE '%LILLE%'
GROUP BY liaison
ORDER BY pct_en_retard DESC;


-- -------------------------------------------------------------
-- Q9. Bonus : quelles sont les principales causes de retard ?
--     Les colonnes pct_cause_* sont des pourcentages par ligne :
--     on les pondère par le nombre de trains en retard
-- -------------------------------------------------------------
SELECT ROUND(SUM(pct_cause_externe   * nb_retard_arrivee) / SUM(nb_retard_arrivee), 1) AS causes_externes,
       ROUND(SUM(pct_cause_infra     * nb_retard_arrivee) / SUM(nb_retard_arrivee), 1) AS infrastructure,
       ROUND(SUM(pct_cause_trafic    * nb_retard_arrivee) / SUM(nb_retard_arrivee), 1) AS gestion_trafic,
       ROUND(SUM(pct_cause_materiel  * nb_retard_arrivee) / SUM(nb_retard_arrivee), 1) AS materiel_roulant,
       ROUND(SUM(pct_cause_gare      * nb_retard_arrivee) / SUM(nb_retard_arrivee), 1) AS gestion_gare,
       ROUND(SUM(pct_cause_voyageurs * nb_retard_arrivee) / SUM(nb_retard_arrivee), 1) AS voyageurs
FROM regularite
WHERE anomalie = 0;


-- -------------------------------------------------------------
-- Q10. Bonus : la ponctualité de chaque liaison s'améliore-t-elle ?
--      Comparaison 2019 / 2025 avec un CASE WHEN
--      (« pivot » de lignes en colonnes, très demandé en entretien)
-- -------------------------------------------------------------
SELECT liaison,
       ROUND(100.0 * SUM(CASE WHEN annee = 2019 THEN nb_retard_arrivee END)
                   / SUM(CASE WHEN annee = 2019 THEN nb_circules END), 1) AS pct_retard_2019,
       ROUND(100.0 * SUM(CASE WHEN annee = 2025 THEN nb_retard_arrivee END)
                   / SUM(CASE WHEN annee = 2025 THEN nb_circules END), 1) AS pct_retard_2025,
       ROUND(100.0 * SUM(CASE WHEN annee = 2025 THEN nb_retard_arrivee END)
                   / SUM(CASE WHEN annee = 2025 THEN nb_circules END)
           - 100.0 * SUM(CASE WHEN annee = 2019 THEN nb_retard_arrivee END)
                   / SUM(CASE WHEN annee = 2019 THEN nb_circules END), 1) AS evolution_points
FROM regularite
WHERE anomalie = 0
  AND annee IN (2019, 2025)
GROUP BY liaison
HAVING SUM(CASE WHEN annee = 2019 THEN nb_circules END) >= 500
   AND SUM(CASE WHEN annee = 2025 THEN nb_circules END) >= 500
ORDER BY evolution_points DESC
LIMIT 10;
