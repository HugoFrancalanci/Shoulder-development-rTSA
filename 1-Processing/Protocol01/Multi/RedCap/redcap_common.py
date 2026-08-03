"""
Partie commune à tous les scripts d'extraction REDCap.
-----------------------------------------------------------------
Un script d'extraction par table (planning, preop, postop, ...) importe ce
module et ne définit que ce qui lui est propre : ses variables, la mise en
page de son en-tête, et comment construire une ligne à partir d'une ligne
REDCap.

Ce module gère ce qui ne change jamais d'une table à l'autre :
  - lecture du CSV REDCap
  - la liste des patients à extraire (ID_REDCAP), partagée par toutes les
    tables puisque c'est la même cohorte
  - résolution d'un id_redcap vers sa ligne (ou None si vide/introuvable)
  - conversion en nombre pour éviter le warning Excel "stocké en texte"
  - ligne vide avant chaque patient, ligne "R" si aucune donnée, ID affiché
    même quand la ligne est vide/introuvable ("ID Recap not available" si
    id_redcap n'a pas été renseigné)
"""

import datetime
import statistics

import pandas as pd
from openpyxl import Workbook
from openpyxl.styles import PatternFill
from openpyxl.utils import get_column_letter

# -------------------------------------------------------------------------
# CONFIGURATION PARTAGÉE
# -------------------------------------------------------------------------
INPUT_CSV = r"C:\Users\franc\OneDrive - Université de Genève\PhD Hugo\05_Ressources\02_Database\01_E02_Classification_rTSA\RedCap\Export\BASESDEDONNEESEPAULE_DATA_2026-07-08_1945.csv"

# ID REDCap des patients à extraire (même cohorte pour toutes les tables)
ID_REDCAP = [
    '00000000_000000_93',   # 1
    '00000000_000000_17',
    '00000000_000000_25',
    '00000000_000000_80',
    '00000000_000000_79',
    '00000000_000000_03',
    '00000000_000000_98',
    '00000000_000000_85',
    '00000000_000000_48',
    '00000000_000000_71',
    '00000000_000000_05',
    '00000000_000000_09',
    '00000000_000000_59',
    '00000000_000000_50',
    '00000000_000000_73',
    '00000000_000000_77',
    '00000000_000000_34',
    '00000000_000000_40',
    '00000000_000000_50',
    '00000000_000000_10',
    '00000000_000000_76',
    '00000000_000000_66',
    '00000000_000000_82',
    '00000000_000000_29',
    '00000000_000000_13',
    '',                     # 26 (vide)
    '00000000_000000_14',
    '00000000_000000_98',
    '00000000_000000_30',
    '00000000_000000_51',
    '00000000_000000_38',
    '00000000_000000_60',
    '00000000_000000_20',
    '00000000_000000_41',
    '00000000_000000_59',
    '00000000_000000_23',
    '00000000_000000_04',
    '00000000_000000_59',
    '00000000_000000_86',
    '00000000_000000_50',
    '00000000_000000_08',
    '00000000_000000_97',
    '00000000_000000_14',
    '00000000_000000_29',
    '00000000_000000_29',
    '00000000_000000_17',
    '00000000_000000_11',
    '00000000_000000_98',
    '00000000_000000_68',
    '00000000_000000_93',
    '00000000_000000_56',
    '00000000_000000_89',
    '00000000_000000_08',
    '00000000_000000_48',
    '00000000_000000_87',
    '00000000_000000_49',
    '00000000_000000_01',
    '00000000_000000_25',
    '00000000_000000_91',
    '00000000_000000_67',
    '00000000_000000_49',
    '00000000_000000_78',
    '00000000_000000_37',
    '00000000_000000_30',
    '00000000_000000_39',
    '00000000_000000_70',
    '00000000_000000_68',
    '00000000_000000_13',
    '00000000_000000_85',
    '00000000_000000_23',
    '00000000_000000_84',
    '00000000_000000_36',
    '00000000_000000_73',
    '00000000_000000_96',
    '00000000_000000_04',
    '00000000_000000_74',
    '00000000_000000_94',
    '00000000_000000_56',
    '00000000_000000_94',
    '00000000_000000_39',
    '',                     # 81 (vide)
    '00000000_000000_22',
    '',                     # 83 (vide)
    '00000000_000000_47',
    '00000000_000000_58',
    '00000000_000000_35',
    '00000000_000000_87',
    '00000000_000000_64',
    '00000000_000000_15',
    '00000000_000000_09',
    '00000000_000000_53',
    '00000000_000000_32',
    '00000000_000000_38',
    '00000000_000000_07',
    '00000000_000000_42',
    '00000000_000000_28',
    '00000000_000000_80',
    '00000000_000000_13',
    '00000000_000000_47',
    '00000000_000000_09',
    '00000000_000000_97',
    '00000000_000000_97',
    '00000000_000000_00',
    '00000000_000000_73',
    '00000000_000000_39',
    '00000000_000000_39',
    '00000000_000000_29',
    '00000000_000000_59',
    '00000000_000000_01',
    '00000000_000000_96',
    '00000000_000000_13',
    '00000000_000000_84',
    '00000000_000000_04',
    '00000000_000000_77',
    '00000000_000000_61',
    '00000000_000000_57',
    '00000000_000000_59',
    '00000000_000000_03',
    '00000000_000000_69',
    '00000000_000000_29',
    '00000000_000000_36',
    '00000000_000000_23',
    '00000000_000000_73',
    '00000000_000000_72',
    '00000000_000000_17',
    '00000000_000000_90',
    '00000000_000000_58',
    '00000000_000000_84',
    '00000000_000000_47',
    '00000000_000000_04',
    '00000000_000000_56',
    '00000000_000000_96',
    '00000000_000000_63',
    '00000000_000000_18',
    '',                     # 135 (vide)
    '00000000_000000_50',
    '00000000_000000_24',
    '00000000_000000_52',
    '00000000_000000_04',
    '00000000_000000_35',
    '00000000_000000_00',
    '00000000_000000_60',
    '00000000_000000_26',
    '00000000_000000_48',
    '00000000_000000_71',
    '00000000_000000_64',
    '00000000_000000_75',
    '00000000_000000_85',
    '00000000_000000_69',
    '00000000_000000_23',
    '00000000_000000_23',
    '00000000_000000_47',
    '00000000_000000_15',
    '00000000_000000_27',
    '00000000_000000_32',
    '00000000_000000_11',
    '00000000_000000_53',
    '00000000_000000_30',
    '00000000_000000_27',
    '00000000_000000_18',
    '00000000_000000_40',
    '00000000_000000_46',
    '00000000_000000_08',
    '00000000_000000_01',
    '00000000_000000_10',
    '00000000_000000_80',
    '00000000_000000_83',
    '00000000_000000_22',
    '00000000_000000_11',
    '00000000_000000_66',
    '00000000_000000_79',
    '00000000_000000_81',
    '00000000_000000_25',
    '00000000_000000_71',
    '00000000_000000_89',
    '00000000_000000_31',
    '00000000_000000_54',
    '00000000_000000_09',
    '00000000_000000_56',
    '00000000_000000_43',
    '00000000_000000_27',
    '00000000_000000_83',
    '00000000_000000_44',
]


# -------------------------------------------------------------------------
# LECTURE / RÉSOLUTION
# -------------------------------------------------------------------------
def load_csv(input_csv=INPUT_CSV):
    return pd.read_csv(input_csv, dtype=str)


def check_columns(df, fields):
    missing = [c for c in fields if c not in df.columns]
    if missing:
        raise ValueError(f"Colonnes introuvables dans le CSV : {missing}")


def get_patient_row(df, rid):
    """Lignes REDCap (DataFrame) pour un id_redcap, ou None si vide/absent.

    Un même id_redcap peut correspondre à PLUSIEURS lignes du CSV (events ou
    instruments répétés REDCap) : chaque ligne ne porte souvent qu'une
    partie des champs, le reste étant vide sur cette ligne-là. On renvoie
    donc toutes les lignes ; val() se charge d'aller chercher la bonne."""
    if rid == "":
        return None
    match = df[df["id_redcap"] == rid]
    if match.empty:
        print(f"ATTENTION - id_redcap introuvable dans le CSV : {rid}")
        return None
    return match


def val(rows, field):
    """Première valeur non vide de `field`, cherchée parmi toutes les
    lignes (events/instruments) d'un patient - le champ voulu peut être
    renseigné sur une ligne différente de celle des autres champs."""
    if rows is None:
        return ""
    for v in rows[field]:
        if not pd.isna(v) and str(v).strip() != "":
            return v
    return ""


def val_for_event(rows, field, event_name):
    """Comme val(), mais restreint aux lignes d'un événement REDCap donné
    (redcap_event_name). Utile pour les champs répétés à chaque visite
    (ex: cms_total, présent à la fois sur l'event "pre_operative_arm_1"
    et sur un event de suivi comme "fuy1_arm_1") où val() ne suffit pas
    puisqu'elle renverrait toujours la première valeur trouvée, peu
    importe l'événement."""
    if rows is None:
        return ""
    subset = rows[rows["redcap_event_name"] == event_name]
    for v in subset[field]:
        if not pd.isna(v) and str(v).strip() != "":
            return v
    return ""


def to_number(v):
    """Convertit en int/float si la valeur est numérique, sinon la laisse
    telle quelle (texte) - évite le warning Excel 'nombre stocké en texte'."""
    if not isinstance(v, str) or v.strip() == "":
        return v
    try:
        f = float(v.strip())
        return int(f) if f.is_integer() else f
    except ValueError:
        return v


# -------------------------------------------------------------------------
# ÉCRITURE DU TABLEAU
# -------------------------------------------------------------------------
GREEN_FILL = PatternFill(start_color="C6EFCE", end_color="C6EFCE", fill_type="solid")
RED_FILL = PatternFill(start_color="FFC7CE", end_color="FFC7CE", fill_type="solid")


def compute_reference_ranges(rows, n_reference=30, n_sd=2):
    """Calibre, colonne par colonne (index 0-based dans data_cols, PAS le
    tableau final avec ID), une plage [moyenne - n_sd*écart-type,
    moyenne + n_sd*écart-type] à partir des `n_reference` premiers patients
    AYANT DES DONNÉES (has_data=True), considérés fiables.

    rows : liste de (has_data, data_cols) dans l'ordre de ID_REDCAP.
    Une colonne n'est calibrée que si au moins 2 valeurs numériques sont
    trouvées parmi les patients de référence pour cette colonne (les
    colonnes texte/codes/labels ne sont jamais calibrées). Si l'écart-type
    est nul (valeur identique chez tous les patients de référence), cette
    valeur devient la seule acceptée (plage réduite à un point) plutôt que
    de ne rien calibrer.
    Retourne {col_idx: (low, high)}.
    """
    ref_rows = [dc for has_data, dc in rows if has_data][:n_reference]
    ranges = {}
    if not ref_rows:
        return ranges
    n_data_cols = len(ref_rows[0])
    for col_idx in range(n_data_cols):
        vals = [r[col_idx] for r in ref_rows if isinstance(r[col_idx], (int, float))]
        if len(vals) < 2:
            continue
        m, s = statistics.mean(vals), statistics.stdev(vals)
        ranges[col_idx] = (m, m) if s == 0 else (m - n_sd * s, m + n_sd * s)
    return ranges


def compute_reference_categories(rows, n_reference=30):
    """Équivalent catégoriel de compute_reference_ranges pour les colonnes
    texte (codes/labels traduits, marques, etc.) : calibre l'ensemble des
    valeurs distinctes vues parmi les n_reference premiers patients fiables
    (has_data=True). Une colonne où au moins une valeur numérique apparaît
    chez les patients de référence est ignorée ici (déjà couverte par
    compute_reference_ranges). "" et "R" (donnée manquante) ne comptent
    jamais comme une valeur - une donnée manquante n'est pas une anomalie.

    Limite : avec seulement n_reference patients, une catégorie légitime
    mais rare peut ne jamais apparaître dans le vocabulaire de référence et
    sera donc flaggée à tort - contrairement au cas numérique où une valeur
    proche de la moyenne reste "dans la plage" même si elle n'a jamais été
    vue exactement.

    Retourne {col_idx: set(valeurs connues)}.
    """
    ref_rows = [dc for has_data, dc in rows if has_data][:n_reference]
    categories = {}
    if not ref_rows:
        return categories
    n_data_cols = len(ref_rows[0])
    for col_idx in range(n_data_cols):
        if any(isinstance(r[col_idx], (int, float)) for r in ref_rows):
            continue  # colonne numérique, gérée par compute_reference_ranges
        vals = {r[col_idx] for r in ref_rows if isinstance(r[col_idx], str) and r[col_idx] not in ("", "R")}
        if vals:
            categories[col_idx] = vals
    return categories


def export_table(output_xlsx, sheet_title, header1, header2, merges, build_row,
                  id_redcap=ID_REDCAP, input_csv=INPUT_CSV, text_cols=None,
                  n_reference=30, n_sd=2):
    """
    header1, header2 : lignes d'en-tête (listes), même longueur.
    merges            : liste de (start_col, end_col) 1-based à fusionner sur header1.
    build_row(df, rid): doit retourner (has_data: bool, data_cols: list | None).
                        data_cols exclut la colonne ID (longueur = len(header2) - 1).
    text_cols         : liste de colonnes (1-based) à forcer en format Texte -
                        utile pour des codes/grades qui ressemblent à des
                        nombres ("0","1","2"...) mais n'en sont pas
                        (évite le warning Excel "nombre stocké en texte").
    n_reference/n_sd  : détection de valeurs hors plage/hors vocabulaire.
                        Calibré sur les n_reference premiers patients
                        fiables (has_data=True) : colonnes numériques ->
                        plage moyenne +/- n_sd écart-types (compute_reference_
                        ranges) ; colonnes texte/codes/labels -> ensemble des
                        valeurs déjà vues (compute_reference_categories).
                        Chaque cellule de TOUS les patients est ensuite
                        coloriée en vert (dans la plage/vocabulaire connu)
                        ou rouge (hors plage/jamais vue chez les patients de
                        référence). "R"/vide jamais colorié (donnée
                        manquante != anomalie).
    """
    df = load_csv(input_csv)

    n_cols = len(header2)
    blank_row = [""] * n_cols

    # Construit toutes les lignes en mémoire d'abord : la calibration des
    # plages/vocabulaires de référence a besoin des n_reference premiers
    # patients avant de savoir comment colorier n'importe quelle ligne (y
    # compris la 1re).
    built = [(rid, *build_row(df, rid)) for rid in id_redcap]
    ref_rows = [(hd, dc) for _, hd, dc in built]
    ranges = compute_reference_ranges(ref_rows, n_reference, n_sd)
    categories = compute_reference_categories(ref_rows, n_reference)

    wb = Workbook()
    ws = wb.active
    ws.title = sheet_title
    ws.append(header1)
    ws.append(header2)
    for start_col, end_col in merges:
        ws.merge_cells(start_row=1, start_column=start_col, end_row=1, end_column=end_col)

    for rid, has_data, data_cols in built:
        ws.append(blank_row)

        if not has_data:
            id_display = rid if rid != "" else "ID RedCap not available"
            ws.append([id_display] + ["R"] * (n_cols - 1))
        else:
            ws.append([rid] + data_cols)
            row_idx = ws.max_row
            for col_idx, (low, high) in ranges.items():
                v = data_cols[col_idx]
                if not isinstance(v, (int, float)):
                    continue
                cell = ws.cell(row=row_idx, column=col_idx + 2)  # +1 colonne ID, +1 (1-based)
                cell.fill = GREEN_FILL if low <= v <= high else RED_FILL
            for col_idx, known_vals in categories.items():
                v = data_cols[col_idx]
                if not isinstance(v, str) or v in ("", "R"):
                    continue
                cell = ws.cell(row=row_idx, column=col_idx + 2)
                cell.fill = GREEN_FILL if v in known_vals else RED_FILL

        # Format Excel des dates (sinon Excel affiche "####" ou un format US)
        for cell in ws[ws.max_row]:
            if isinstance(cell.value, datetime.date):
                cell.number_format = "DD.MM.YYYY"

    # Colonnes forcées en Texte (codes/grades ressemblant à des nombres)
    if text_cols:
        for col_idx in text_cols:
            for cell in ws[get_column_letter(col_idx)][2:]:  # sous les 2 lignes d'en-tête
                cell.number_format = "@"

    # Largeur de colonne auto (évite les "####" sur dates/nombres, colonnes
    # trop étroites pour le contenu)
    for col_idx in range(1, n_cols + 1):
        max_len = max(
            (len(str(cell.value)) for cell in ws[get_column_letter(col_idx)] if cell.value is not None),
            default=0,
        )
        ws.column_dimensions[get_column_letter(col_idx)].width = max(10, min(max_len + 2, 40))

    wb.save(output_xlsx)
    print(f"{len(id_redcap)} ligne(s) écrite(s) -> {output_xlsx}")
