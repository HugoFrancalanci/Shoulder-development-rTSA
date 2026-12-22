<p align="center">
  <img src="docs/logo_blab.png" alt="B-Lab, Biomechanics and Translational Research In Surgery" width="340">
</p>

<h1 align="center">Shoulder Development rTSA</h1>

<p align="center">
  Une toolbox MATLAB pour analyser les facteurs liés à la fonction de l’épaule<br>
  avant et après une arthroplastie inversée.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Traitement-MATLAB-b3124f" alt="MATLAB">
  <img src="https://img.shields.io/badge/Entrée-C3D-b3124f" alt="C3D">
  <img src="https://img.shields.io/badge/Statut-recherche_active-b3124f" alt="Statut : recherche active">
  <img src="https://img.shields.io/badge/Données_patients-non_incluses-2b1459" alt="Données patients non incluses">
</p>

<p align="center"><a href="README.md">English</a> | <b>Français</b></p>

![Les deux bras levés sur le côté, l’omoplate qui suit le mouvement, et la rotation de l’omoplate selon l’élévation du bras pour de nombreuses épaules](docs/apercu_fr.png)

<p align="center"><sub>Figure tracée à partir de vrais enregistrements, sans aucune information identifiante.</sub></p>

## Pourquoi

Cette toolbox fait partie d’un projet de thèse au B-Lab (Biomechanics and Translational Research in Surgery Group, Université de Genève). Le projet étudie les facteurs liés à la fonction de l’épaule avant et après une arthroplastie inversée.

Elle calcule les données de mouvement qui servent à étudier ces facteurs, d’une seule session à une cohorte entière. Certaines parties sont stables et validées, d’autres encore expérimentales.

## Cinq facteurs

1. Paramètres chirurgicaux
2. Évaluation pré-opératoire
3. Caractéristiques du patient
4. Évaluation post-opératoire
5. Évaluation du rythme scapulo-huméral (SHR)

## Ce qui est calculé

| Domaine | Contenu |
|---|---|
| **Cinématique articulaire** | Angles d’Euler selon les recommandations de l’ISB, complétés par les quaternions |
| **Centre articulaire** | Centre de rotation gléno-huméral par la méthode SCoRE, comparé à la régression de Rab et au scanner |
| **Posture du thorax** | Inclinaison et contribution du thorax au mouvement du bras |
| **Rythme scapulo-huméral** | Plusieurs formules, comparées sur les mêmes données |
| **Qualité** | Contrôles des courbes, du centre articulaire et des données disponibles |

## Fonctionnement

```mermaid
flowchart LR
    A[Fichiers C3D et<br>fiche de session] --> B[Solo<br>une session, contrôle visuel]
    A --> C[Multi<br>toute la cohorte, en parallèle]
    B -. même calcul .- C
    C --> D[Valeurs<br>et courbes]
    D --> E[Registre]
    D --> F[Analyses des études]
```

| Mode | Usage |
|---|---|
| **Solo** | Traiter une session, regarder les figures, lancer les tests de validation |
| **Multi** | Appliquer le même calcul à chaque épaule et ne recalculer que ce qui a changé |

Le registre est un projet à part : [Registry-shoulder-rTSA](https://github.com/HugoFrancalanci/Registry-shoulder-rTSA).

## Principes de développement

- **Traçabilité** : chaque méthode repose sur une référence scientifique et une étape de validation.
- **Compatibilité** : les sessions déjà traitées ne doivent jamais changer sans avertissement.
- **Sorties lisibles** : les rapports et les contrôles affichés font partie du code.

## Démarrage

Il faut Windows et MATLAB, avec la Parallel Computing Toolbox pour le mode cohorte. Le lecteur de fichiers C3D (BTK) est inclus.

**Une session**

1. Indiquer `MainFolder` en haut de `Solo/MAIN_Protocol_01.m`.
2. Lancer le script et choisir le dossier de la session.

**Une cohorte**

1. Régler le dossier des données et les options dans `Multi/userCommands_Multi.m`.
2. Démarrer le registre, qui fournit la liste des épaules. Sans lui, écrire la liste dans `Multi/PatientSelection_local.m`, ignoré par Git :

   ```matlab
   % {numéro du patient, côté, session PRE, session POST}
   PatientSelection = { ...
       '00000000', 'R', '2023', '2024'; ...
       };
   ```

3. Lancer `Multi/MAIN_MULTI.m`.

Les détails sont dans le [guide du pipeline de cohorte](1-Processing/Protocol01/Multi/README.md).

## Organisation du dépôt

```
1-Processing/
  Protocol01/
    Core/              cinématique, centre articulaire, thorax, rythme
    Init/, IO/         structures de données, import et export
    Solo/              une session : traitement, figures, tests
    Multi/             pipeline de cohorte
      Valeurs/         valeurs calculées pour chaque épaule
      Registre/        export vers le registre
      Analyses/        analyses de chaque étude
    userCommands.txt   réglages du traitement
  dependencies/        fonctions tierces
docs/                  images de cette page
```

## Confidentialité

Ce dépôt est réservé au code. Les enregistrements, les fiches de session, les résultats par patient et les listes locales (`*_local.m`) restent en dehors et sont ignorés par Git.

## Licence

[CC BY-NC 4.0](LICENSE.md) : réutilisation possible en citant les auteurs, sans usage commercial. Les fonctions tierces de `1-Processing/dependencies/` gardent leur propre licence.
