-- =============================================================
-- 00 - Contrôle qualité des données
-- Base : data/processed/sncf.db   Table : regularite
-- =============================================================

-- 1. Volume et période couverte
SELECT COUNT(*)                    AS nb_lignes,
       MIN(mois)                   AS premier_mois,
       MAX(mois)                   AS dernier_mois,
       COUNT(DISTINCT liaison)     AS nb_liaisons
FROM regularite;

-- 2. Répartition National / International
SELECT service, COUNT(*) AS nb_lignes
FROM regularite
GROUP BY service;

-- 3. Une même liaison peut apparaître deux fois le même mois
--    (une ligne National + une ligne International) : la clé inclut donc le service
SELECT mois, liaison, COUNT(*) AS nb
FROM regularite
GROUP BY mois, liaison
HAVING COUNT(*) > 1
ORDER BY mois
LIMIT 10;

-- 4. Anomalies signalées, par mois
SELECT mois, COUNT(*) AS nb_anomalies
FROM regularite
WHERE anomalie = 1
GROUP BY mois
ORDER BY nb_anomalies DESC
LIMIT 10;
