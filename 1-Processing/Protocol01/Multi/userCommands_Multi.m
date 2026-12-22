% Author     :   H. Francalanci
%                Biomechanics and Translational Research in Surgery Group
%                University of Geneva
%                https://www.unige.ch/medecine/chiru/en/research-groups/nicolas-holzer-et-florent-moissenet
% License    :   Creative Commons Attribution-NonCommercial 4.0 International License 
%                https://creativecommons.org/licenses/by-nc/4.0/legalcode
% Source code:   To be defined
% Reference  :   To be defined
% Date       :   August 2026
% -------------------------------------------------------------------------
% Configuration lue par MAIN_MULTI.m avant de lancer le
% traitement. Modifier ce fichier pour choisir les patients et le côté à
% traiter, sans toucher au script principal.
% -------------------------------------------------------------------------

% DataFolder : dossier racine contenant un sous-dossier par patient.
% Choisi automatiquement selon l'ordinateur
switch getenv('COMPUTERNAME')
    case 'FRANCALANCIPHD'
        DataFolder = 'C:\Users\franc\OneDrive - Université de Genève\PhD Hugo\05_Ressources\01_Data\01_Etudes\E02_Classification_rTSA\Clinique\Données\KLAB-UPPERLIMB-PROTOCOL01\Data';
    case 'CD-8K18T74'
        DataFolder = 'C:\Users\francala\OneDrive - Université de Genève\PhD Hugo\05_Ressources\01_Data\01_Etudes\E02_Classification_rTSA\Clinique\Données\KLAB-UPPERLIMB-PROTOCOL01\Data';
    otherwise
        DataFolder = ''; % machine inconnue : demandé via fenêtre au lancement
end

% RegistreURL : adresse du registre local (Registre_Epaule, python serve.py).
% Il fournit la cohorte (PatientSelection ci-dessous lue sur le site) et
% reçoit les résultats en fin de run (ExportRegistre). '' pour s'en passer ;
% s'il ne répond pas (fermé, autre machine), la liste écrite ci-dessous sert.
RegistreURL = 'http://127.0.0.1:8765';
% EPAULE_SANS_REGISTRE (variable d'environnement) : essai sans le registre,
% liste écrite ci-dessous (numéros de la cohorte complète), même pour un
% projet d'essai (EPAULE_PROJET)
if ~isempty(getenv('EPAULE_SANS_REGISTRE')), RegistreURL = ''; end

% ProjectCode : code du projet du registre (page Projets). Le registre donne
% les épaules retenues par ce projet (critères et exclusions) avec leur
% numéro ; le run est rangé dans ProjectsRoot\<ProjectCode> (plus bas).
% 'COHORTE' = toutes les épaules du registre (run de référence lu par le
% site). EPAULE_PROJET (variable d'environnement) le remplace pour un essai.
ProjectCode = 'COHORTE';
if ~isempty(getenv('EPAULE_PROJET')), ProjectCode = getenv('EPAULE_PROJET'); end

% PatientSelection : {ID patient, côté à traiter, date PRE, date POST}
%   ID patient : identifiant retrouvé comme sous-chaîne du nom du dossier
%                patient 
%   Côté       : 1 = Gauche (L), 0 = Droit (R)
%   Date PRE/POST : date complète 'YYYYMMDD' (ex: '20231003') ou juste
%                l'année 'YYYY' (ex: '2023'). Le script prend le dossier 
%                de session dont le nom commence par cette valeur.
% Liste écrite dans PatientSelection_local.m (même dossier, ignoré par Git :
% numéros de dossier des patients), avec AsymptomaticSelection. Sans ce
% fichier, le registre est nécessaire.
PatientSelection      = cell(0, 4);
AsymptomaticSelection = cell(0, 4);
if isfile(fullfile(fileparts(mfilename('fullpath')), 'PatientSelection_local.m'))
    run(fullfile(fileparts(mfilename('fullpath')), 'PatientSelection_local.m'));
end

% PatientNumbers : numéro du registre de chaque ligne de PatientSelection
% (dossiers Patients\<n°>_<ID>_<côté> et colonne Numero des résultats). La
% liste ci-dessus est la cohorte complète dans l'ordre des numéros.
PatientNumbers = (1:size(PatientSelection, 1))';

% Épaules du projet lues sur le registre (nouvelles épaules comprises). Si le
% registre ne répond pas, la liste ci-dessus sert, pour COHORTE seulement :
% un autre projet a besoin du registre pour connaître ses épaules.
if ~isempty(RegistreURL)
    try
        Reg = webread([RegistreURL, '/api/matlab/patient_selection'], 'projet', ProjectCode, weboptions('Timeout', 3));
        ok = isstruct(Reg) && all(isfield(Reg, {'numero', 'id', 'cote', 'pre', 'post'}));
    catch ME
        Reg = struct('erreur', ['registre injoignable (', ME.message, ')']); ok = false;
    end
    if ok
        PatientSelection = [{Reg.id}', {Reg.cote}', {Reg.pre}', {Reg.post}'];
        PatientNumbers   = [Reg.numero]';
        fprintf('Projet %s : %d épaules lues sur le registre\n', ProjectCode, size(PatientSelection, 1));
    elseif strcmpi(ProjectCode, 'COHORTE') && ~isempty(PatientSelection)
        fprintf('Registre : %s, liste de userCommands_Multi.m gardée (%d épaules)\n', ...
            char(strjoin(string(struct2cell(Reg)), ' ')), size(PatientSelection, 1));
    else
        error('Projet %s : épaules non lues sur le registre (%s). Lancer le registre ou choisir ProjectCode = ''COHORTE''.', ...
            ProjectCode, char(strjoin(string(struct2cell(Reg)), ' ')));
    end
end

% EPAULE_LIGNES (variable d'environnement, ex. '1:3') : essai sur quelques
% lignes de PatientSelection (chaque épaule garde son numéro du registre)
if ~isempty(getenv('EPAULE_LIGNES'))
    lignesEssai      = str2num(getenv('EPAULE_LIGNES')); %#ok<ST2NM>
    PatientSelection = PatientSelection(lignesEssai, :);
    PatientNumbers   = PatientNumbers(lignesEssai);
    fprintf('Essai : %d épaules (EPAULE_LIGNES = %s, n° %s)\n', size(PatientSelection, 1), ...
        getenv('EPAULE_LIGNES'), mat2str(PatientNumbers'));
end

% AsymptomaticSelection : épaules asymptomatiques (côté controlatéral)
% retenues parmi les 182 patients de PatientSelection.
%   {ID patient, côté asymptomatique, condition retenue, date de session}
% (liste lue plus haut dans PatientSelection_local.m)
% Liste tenue dans le registre depuis la refonte (décisions 1 et 2, page
% Exports pour le pipeline) : elle remplace celle ci-dessus, qui ne sert
% plus que si le registre ne répond pas
if ~isempty(RegistreURL)
    try
        RegA = webread([RegistreURL, '/api/matlab/asymptomatic_selection'], weboptions('Timeout', 3));
        if isstruct(RegA) && all(isfield(RegA, {'id', 'cote', 'condition', 'seance'}))
            AsymptomaticSelection = [{RegA.id}', {RegA.cote}', {RegA.condition}', {RegA.seance}'];
            fprintf('Épaules asymptomatiques : %d lues sur le registre\n', size(AsymptomaticSelection, 1));
        else
            fprintf('Épaules asymptomatiques : registre sans liste, liste de userCommands_Multi.m gardée (%d)\n', ...
                size(AsymptomaticSelection, 1));
        end
    catch ME
        fprintf('Épaules asymptomatiques : registre injoignable (%s), liste de userCommands_Multi.m gardée (%d)\n', ...
            ME.message, size(AsymptomaticSelection, 1));
    end
end

% SkipKinematics : true pour sauter le calcul cinématique
SkipKinematics = false;

% STOCKAGE PAR PROJET (décision du 25.11.2026) : un dossier par projet sur le
% bureau du PC, hors OneDrive, qui devient la référence du projet une fois
% terminé (tous les Excels sources du projet au même endroit, Valeurs\) :
%   ProjectsRoot\<ProjectCode>\
%     Patients\<n°>_<ID>_<côté>\   <ID>_<côté>.mat (essais complets), cycles.mat
%                                  (lu par les étapes 2 et 3), valeurs.mat (valeurs
%                                  de l'épaule), etat.json (sources et version du
%                                  code de chaque étape : recalcul sur changement)
%     Valeurs\                     Excels de sortie (ResultsFolder) et Registre\
%     projet.json                  réglages du run, commit du code, replis sur Rab
% Plus de copie des C3D depuis la phase 4 de PLAN_REFONTE.md : les empreintes
% des sources sont dans les archives et etat.json (les dossiers PRE\ et POST\
% des anciens runs peuvent être supprimés)
% StockageProjet = false : ancienne base en parties (Database_<n>_..._partXofN.mat),
% rangée elle aussi dans Valeurs\ du projet. ProjectCode : voir plus haut
% (projet du registre). Le registre lit le dossier du même nom (page du projet).
% Même emplacement sur les deux PC (bureau du profil Windows, hors OneDrive :
% 54 Go pour COHORTE). Un run fait sur la tour CD-8K18T74 reste sur son bureau :
% copier ensuite Projets_epaule\<ProjectCode> sur ce PC pour que le registre le lise.
StockageProjet = true;
ProjectsRoot   = fullfile(getenv('USERPROFILE'), 'Desktop', 'Projets_epaule');
ProjectFolder  = fullfile(ProjectsRoot, ProjectCode);
% ResultsFolder : Excels de sortie du run (et dossiers Registre, Controle_courbes)
ResultsFolder  = fullfile(ProjectFolder, 'Valeurs');
% RecomputeAll : true pour tout refaire (étape 1 traitement et étape 2
% valeurs) ; false (défaut) : seules les épaules dont les sources ou le code
% ont changé depuis leur etat.json sont refaites, annoncées avant le calcul
% (PLAN_REFONTE.md, phase 4). RECALCUL_TOUT=1 (variable d'environnement) le force.
RecomputeAll = ~isempty(getenv('RECALCUL_TOUT')) && ~strcmp(getenv('RECALCUL_TOUT'), '0');
% Signe des courbes : Valeurs/Orientation.m (convention anatomique du côté
% droit, sans abs ; remplace depuis le 26.11.2026 la correction des courbes
% ST et TX inversées et sa référence figée InversionReference_STTX.csv)

% OutputFile : fichier Excel de sortie (contributions cliniques HT/GH/ST/TX)
OutputFile = fullfile(ResultsFolder, 'ClinicalContributions_Summary.xlsx');

% FunctionalOutputFile : fichier Excel de sortie (contributions fonctionnelles HG/GH/ST/TX)
FunctionalOutputFile = fullfile(ResultsFolder, 'FunctionalContributions_Summary.xlsx');

% CoRQualityOutputFile : fichier Excel de sortie (qualité de reconstruction du CoR, SCoRE)
CoRQualityOutputFile = fullfile(ResultsFolder, 'CoRQuality_Summary.xlsx');

% CurveQualityOutputFile : fichier Excel de sortie (validité des courbes HT/HG/GH/ST/TX)
CurveQualityOutputFile = fullfile(ResultsFolder, 'CurveQuality_Summary.xlsx');

% SHRCurvesOutputFile : sortie de ExportSHRCurvesFromDatabase (courbes HT/GH/ST
% point par point PRE/POST relues dans les .mat, lent) ; plus lancée par MAIN,
% gardée pour contrôle : le registre écrit le même fichier
SHRCurvesOutputFile = fullfile(ResultsFolder, 'SHR_Curves.xlsx');
% SHRDataFolder : données du projet TPC2_SHR_calculation_rTSA (abstract ISB).
% SHR_Curves.xlsx y est écrit par le registre (projet TPC2_SHR, fichier de
% sortie de la carte « Fichiers de sortie » : courbes HT, GH, ST du cycle
% retenu, une feuille par courbe, sans relire les .mat) ; SHRReportingPost y lit les
% courbes et n'y écrit rien (sorties dans SHRTableFolder et SHRFigureFolder).
% Chemins relatifs au profil Windows
% pour fonctionner sur les deux machines
SHRDataFolder   = fullfile(getenv('USERPROFILE'), 'OneDrive - Université de Genève', 'PhD Hugo', ...
    '05_Ressources', '01_Data', '01_Etudes', 'TPC2_SHR_calculation_rTSA');
% SHRFigureFolder / SHRTableFolder : figures (PNG, PDF) et tableaux Word de l'abstract
SHRAbstractFolder = fullfile(getenv('USERPROFILE'), 'OneDrive - Université de Genève', 'PhD Hugo', ...
    '01_Etude', '00_Technical project', 'PT01_Kinematics', 'TPC2_SHR_calculation_rTSA', 'Abstract');
SHRFigureFolder = fullfile(SHRAbstractFolder, 'Figures');
SHRTableFolder  = fullfile(SHRAbstractFolder, 'Tables');

% PostureOutputFile : fichier Excel de sortie (inclinaison thoracique + Moroder)
PostureOutputFile = fullfile(ResultsFolder, 'Posture_Summary.xlsx');

% PostureDataFile : données de l'article E02_01 (feuilles Posture, Cinematique...
% et _Asym), entrée de CorrelatePostureROM, InclinationClassification,
% AsymptomaticComparison, PlotMeanCurvesFromDatabase, CheckCurvesFromDatabase
% et ExportSHRCurvesFromDatabase, lu par Outils/ReadPostureSheet.m (ancien
% format ou feuille Analyse du registre). Généré par le registre (projet
% E02_01, fichier de sortie de la carte « Fichiers de sortie » : épaules
% retenues par les critères du projet) et rangé dans le dossier de données de l'étude sur OneDrive
% (hors du dépôt GitHub). 26.11.2026 : 189 épaules (prothèse primaire, SCoRE
% OK et sans saut de cardan en pré et en post), remplace l'ancien fichier
% à 173 épaules trié à la main. Chemin relatif au profil Windows pour
% fonctionner sur les deux machines.
PostureDataFile          = fullfile(getenv('USERPROFILE'), 'OneDrive - Université de Genève', 'PhD Hugo', ...
    '05_Ressources', '01_Data', '01_Etudes', 'E02_01_Posture_rTSA', 'Data_posture.xlsx');
% CorrelationROMOutputFile : sortie commune de CorrelatePostureROM (H2),
% AnalyseThoraxContribution (H1) et PostureSecondaryAnalyses (une feuille par analyse)
CorrelationROMOutputFile = fullfile(Folder.toolbox, 'Multi', 'Results', 'Correlation_Posture_ROM.xlsx');
% InclinationOutputFile : sortie de InclinationClassification (stratification
% de l'inclinaison et seuil critique)
InclinationOutputFile    = fullfile(Folder.toolbox, 'Multi', 'Results', 'Inclination_Classification.xlsx');
% AsymptomaticOutputFile : sortie de AsymptomaticComparison (épaules saines
% controlatérales, feuilles _Asym de PostureDataFile)
AsymptomaticOutputFile   = fullfile(Folder.toolbox, 'Multi', 'Results', 'Asymptomatic_Comparison.xlsx');
% ArticleFigureFolder : figures de l'article (PlotArticleFigures : PNG
% « Figure N.png » à la racine, PDF / SVG dans Sources), dans le dossier de
% publication (04_Outputs, depuis le 01.12.2026) ; IllustrationFolder :
% illustrations des mesures (PlotMeasureIllustrations) et fichiers Inkscape,
% dans Sources\Illustrations du même dossier (un seul dossier depuis le
% 10.12.2026)
ArticleFigureFolder      = fullfile(getenv('USERPROFILE'), 'OneDrive - Université de Genève', 'PhD Hugo', ...
    '04_Outputs', '01_Publications', '01_Etude', '2026_Impact of thoracic posture rTSA', '01_Submission', 'Figures');
IllustrationFolder       = fullfile(ArticleFigureFolder, 'Sources', 'Illustrations');
% CurveCheckFolder : sorties de CheckCurvesFromDatabase (QC_courbes.xlsx,
% figures), dans Valeurs\ du projet avec les autres sorties
CurveCheckFolder         = fullfile(ResultsFolder, 'Controle_courbes');

% PatientInfosFile : fichier Excel de sortie (infos démographiques patients)
PatientInfosFile = fullfile(ResultsFolder, 'PatientInfos_Summary.xlsx');

% DataAvailabilityFile : fichier Excel de sortie (disponibilité des données)
DataAvailabilityFile = fullfile(ResultsFolder, 'DataAvailability_Summary.xlsx');

% ContralateralEligibilityFile : fichier Excel de sortie
ContralateralEligibilityFile = fullfile(ResultsFolder, 'ContralateralEligibility_Summary.xlsx');

% RegistreFolder : export des résultats par épaule pour le registre local
% (resultats.csv, courbes.csv, run.json, voir Registre/ExportRegistre.m)
RegistreFolder = fullfile(ResultsFolder, 'Registre');

% SaveDatabase : true pour sauvegarder .mat
SaveDatabase = true;
if StockageProjet
    DatabaseFile = fullfile(ProjectFolder, 'Patients'); % dossier : un .mat par épaule
else
    DatabaseFile = fullfile(ResultsFolder, sprintf('Database_%d_E02_01_Posture_rTSA.mat', size(PatientSelection, 1)));
end

% NumDatabaseParts : nombre de fichiers .mat sur lesquels repartir la
% cohorte. 37 -> BatchSize=5 (PC portable --> moins puissant (25 minutes)). Tour CD-8K18T74 : 16 ->
% BatchSize=12 (Tour --> plus rapide (16 minutes)).
switch getenv('COMPUTERNAME')
    case 'CD-8K18T74'
        NumDatabaseParts = 18; % 206 patients -> BatchSize = 12
    otherwise
        NumDatabaseParts = 42; % 206 patients -> BatchSize = 5
end

% BatchSize : nombre de patients traités en parallele (parfor) avant
% d'ecrire sur disque et de vider la RAM.
BatchSize = ceil(size(PatientSelection, 1) / NumDatabaseParts);
if ~isempty(getenv('EPAULE_LIGNES')), BatchSize = size(PatientSelection, 1); end % essai : un seul paquet


