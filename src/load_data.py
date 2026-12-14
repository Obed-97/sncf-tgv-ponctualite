"""
Chargement des données de régularité mensuelle TGV (AQST / SNCF) dans SQLite.

Usage :
    python src/load_data.py

Entrée  : data/raw/regularite-mensuelle-tgv-aqst.csv
Sortie  : data/processed/sncf.db  (table `regularite`)
"""

from pathlib import Path
import sqlite3

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
RAW_FILE = ROOT / "data" / "raw" / "regularite-mensuelle-tgv-aqst.csv"
DB_FILE = ROOT / "data" / "processed" / "sncf.db"

# Noms de colonnes courts, sans accents ni espaces : plus simples à écrire en SQL
COLUMNS = {
    "Date": "mois",
    "Service": "service",
    "Gare de départ": "gare_depart",
    "Gare d'arrivée": "gare_arrivee",
    "Durée moyenne du trajet": "duree_moy_min",
    "Nombre de circulations prévues": "nb_prevus",
    "Nombre de trains annulés": "nb_annules",
    "Commentaire annulations": "comm_annulations",
    "Nombre de trains en retard au départ": "nb_retard_depart",
    "Retard moyen des trains en retard au départ": "retard_moy_retardes_depart",
    "Retard moyen de tous les trains au départ": "retard_moy_tous_depart",
    "Commentaire retards au départ": "comm_retards_depart",
    "Nombre de trains en retard à l'arrivée": "nb_retard_arrivee",
    "Retard moyen des trains en retard à l'arrivée": "retard_moy_retardes_arrivee",
    "Retard moyen de tous les trains à l'arrivée": "retard_moy_tous_arrivee",
    "Commentaire retards à l'arrivée": "comm_retards_arrivee",
    "Nombre trains en retard > 15min": "nb_retard_15",
    "Retard moyen trains en retard > 15 (si liaison concurrencée par vol)": "retard_moy_15",
    "Nombre trains en retard > 30min": "nb_retard_30",
    "Nombre trains en retard > 60min": "nb_retard_60",
    "Prct retard pour causes externes": "pct_cause_externe",
    "Prct retard pour cause infrastructure": "pct_cause_infra",
    "Prct retard pour cause gestion trafic": "pct_cause_trafic",
    "Prct retard pour cause matériel roulant": "pct_cause_materiel",
    "Prct retard pour cause gestion en gare et réutilisation de matériel": "pct_cause_gare",
    "Prct retard pour cause prise en compte voyageurs (affluence, gestions PSH, correspondances)": "pct_cause_voyageurs",
}


def load_raw() -> pd.DataFrame:
    # utf-8-sig : retire le BOM en début de fichier ; séparateur « ; »
    df = pd.read_csv(RAW_FILE, sep=";", encoding="utf-8-sig")
    return df.rename(columns=COLUMNS)


def clean(df: pd.DataFrame) -> pd.DataFrame:
    df = df.copy()

    # Colonnes de commentaires : vides ou presque, inutiles pour l'analyse
    df = df.drop(columns=["comm_annulations", "comm_retards_depart", "comm_retards_arrivee"])

    # Dates : '2018-01' -> 2018-01-01, plus des colonnes année et mois pratiques
    df["mois"] = pd.to_datetime(df["mois"], format="%Y-%m")
    df["annee"] = df["mois"].dt.year
    df["num_mois"] = df["mois"].dt.month
    df["liaison"] = df["gare_depart"] + " → " + df["gare_arrivee"]

    # Indicateurs dérivés
    df["nb_circules"] = df["nb_prevus"] - df["nb_annules"]
    df["taux_annulation"] = (df["nb_annules"] / df["nb_prevus"]).where(df["nb_prevus"] > 0)
    df["taux_retard_arrivee"] = (df["nb_retard_arrivee"] / df["nb_circules"]).where(df["nb_circules"] > 0)

    # Contrôle qualité : on signale les lignes suspectes au lieu de les supprimer
    df["anomalie"] = (
        (df["nb_prevus"] <= 0)                      # aucun train prévu (avril-mai 2020 : Covid)
        | (df["nb_annules"] > df["nb_prevus"])     # plus d'annulés que de prévus
        | (df["nb_retard_30"] < 0)                 # compte négatif impossible
        | (df["retard_moy_tous_arrivee"] < -60)    # avance moyenne irréaliste
    ).astype(int)

    # Remettre la date au format texte ISO pour SQLite
    df["mois"] = df["mois"].dt.strftime("%Y-%m-%d")
    return df


def quality_report(df: pd.DataFrame) -> None:
    print(f"Lignes : {len(df):,} | Colonnes : {df.shape[1]}")
    print(f"Période : {df['mois'].min()} → {df['mois'].max()}")
    print(f"Liaisons distinctes : {df['liaison'].nunique()}")
    print(f"Lignes signalées comme anomalies : {df['anomalie'].sum()}")
    doublons = df.duplicated(["mois", "service", "gare_depart", "gare_arrivee"]).sum()
    print(f"Doublons sur (mois, service, départ, arrivée) : {doublons}")


def save_to_sqlite(df: pd.DataFrame) -> None:
    DB_FILE.parent.mkdir(parents=True, exist_ok=True)
    with sqlite3.connect(DB_FILE) as con:
        df.to_sql("regularite", con, if_exists="replace", index=False)
        con.execute("CREATE INDEX IF NOT EXISTS idx_mois ON regularite(mois)")
        con.execute("CREATE INDEX IF NOT EXISTS idx_liaison ON regularite(gare_depart, gare_arrivee)")
    print(f"Base créée : {DB_FILE.relative_to(ROOT)}")


if __name__ == "__main__":
    data = clean(load_raw())
    quality_report(data)
    save_to_sqlite(data)
