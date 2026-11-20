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
% Configuration lue par MAIN_MULTI_Protocol_01.m avant de lancer le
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

% PatientSelection : {ID patient, côté à traiter, date PRE, date POST}
%   ID patient : identifiant retrouvé comme sous-chaîne du nom du dossier
%                patient 
%   Côté       : 1 = Gauche (L), 0 = Droit (R)
%   Date PRE/POST : date complète 'YYYYMMDD' (ex: '20231003') ou juste
%                l'année 'YYYY' (ex: '2023'). Le script prend le dossier 
%                de session dont le nom commence par cette valeur.
PatientSelection = { ...
    };

% Cohorte à jour lue sur le registre (nouvelles épaules comprises). Si le
% registre ne répond pas ou refuse (numérotation non continue), la liste
% ci-dessus est gardée.
if ~isempty(RegistreURL)
    try
        Reg = webread([RegistreURL, '/api/matlab/patient_selection'], weboptions('Timeout', 3));
        if isstruct(Reg) && all(isfield(Reg, {'numero', 'id', 'cote', 'pre', 'post'}))
            if ~isequal([Reg.numero], 1:numel(Reg)), error('numérotation'); end
            PatientSelection = [{Reg.id}', {Reg.cote}', {Reg.pre}', {Reg.post}'];
            fprintf('PatientSelection lue sur le registre : %d épaules\n', size(PatientSelection, 1));
        else
            fprintf('Registre : cohorte refusée (%s), liste de userCommands_Multi.m gardée\n', ...
                char(string(struct2cell(Reg))));
        end
    catch
        fprintf('Registre injoignable : liste de userCommands_Multi.m gardée (%d épaules)\n', size(PatientSelection, 1));
    end
end

% AsymptomaticSelection : épaules asymptomatiques (côté controlatéral)
% retenues parmi les 182 patients de PatientSelection.
%   {ID patient, côté asymptomatique, condition retenue, date de session}
AsymptomaticSelection = { ...
    };

% SkipKinematics : true pour sauter le calcul cinématique
SkipKinematics = false;

% ResultsFolder : dossier où sont écrits les Excels de sortie et le PatientDatabase.mat.
switch getenv('COMPUTERNAME')
    case 'FRANCALANCIPHD' 
        ResultsFolder = 'C:\Users\franc\OneDrive - Université de Genève\PhD Hugo\05_Ressources\01_Data\01_Etudes\E02_01_Posture_rTSA';
    case 'CD-8K18T74'
        ResultsFolder = 'C:\Users\francala\OneDrive - Université de Genève\PhD Hugo\05_Ressources\01_Data\01_Etudes\E02_01_Posture_rTSA\Processing CD-8K18T74';
    otherwise
        ResultsFolder = ''; % machine inconnue : demandé via fenêtre au lancement
end

% OutputFile : fichier Excel de sortie (contributions cliniques HT/GH/ST/TX)
OutputFile = fullfile(ResultsFolder, 'ClinicalContributions_Summary.xlsx');

% FunctionalOutputFile : fichier Excel de sortie (contributions fonctionnelles HG/GH/ST/TX)
FunctionalOutputFile = fullfile(ResultsFolder, 'FunctionalContributions_Summary.xlsx');

% CoRQualityOutputFile : fichier Excel de sortie (qualité de reconstruction du CoR, SCoRE)
CoRQualityOutputFile = fullfile(ResultsFolder, 'CoRQuality_Summary.xlsx');

% CurveQualityOutputFile : fichier Excel de sortie (validité des courbes HT/HG/GH/ST/TX)
CurveQualityOutputFile = fullfile(ResultsFolder, 'CurveQuality_Summary.xlsx');

% SHRCurvesOutputFile : fichier Excel de sortie (courbes HT/GH/ST point par
% point PRE/POST, ExportSHRCurvesFromDatabase)
SHRCurvesOutputFile = fullfile(ResultsFolder, 'SHR_Curves.xlsx');
% SHRAbstractFolder : dossier de l'abstract ISB 2027 (SHR_Curves.xlsx validé
% copié ici ; TestSHRFormulas y lit les courbes et écrit SHR_Formulas.xlsx).
% Chemin relatif au profil Windows pour fonctionner sur les deux machines
SHRAbstractFolder = fullfile(getenv('USERPROFILE'), 'OneDrive - Université de Genève', 'PhD Hugo', ...
    '04_Outputs', '02_Conferences', 'Congress', '2027_International Society of Biomechanics', ...
    'Abstract', 'Abstract 3', 'Data');
% SHRFigureFolder / SHRTableFolder : figures (PNG, PDF) et tableaux Word de
% l'abstract, à côté de Data
SHRFigureFolder = fullfile(fileparts(SHRAbstractFolder), 'Figures');
SHRTableFolder  = fullfile(fileparts(SHRAbstractFolder), 'Tables');

% PostureOutputFile : fichier Excel de sortie (inclinaison thoracique + Moroder)
PostureOutputFile = fullfile(ResultsFolder, 'Posture_Summary.xlsx');

% PostureDataFile : Excel trié à la main (feuilles Posture, Cinematique...
% et _Asym), entrée de CorrelatePostureROM, InclinationClassification,
% AsymptomaticComparison et PlotMeanCurvesFromDatabase ; gardé sur OneDrive
% (hors du dépôt GitHub). Chemin relatif au profil Windows pour fonctionner
% sur les deux machines. CorrelationROMOutputFile : sortie commune de
% CorrelatePostureROM (H2), AnalyseThoraxContribution (H1) et
% PostureSecondaryAnalyses (une feuille par analyse)
PostureDataFile          = fullfile(getenv('USERPROFILE'), 'OneDrive - Université de Genève', 'PhD Hugo', ...
    '01_Etude', '02_Sub-projects 2', 'E02_Classification_rTSA', 'E02_01 Posture rTSA', 'Results', ...
    'Data_posture.xlsx');
% (octobre 2026 : élévations sur le meilleur des 3 cycles, voir BestCycle.m ;
% l'ancienne version, moyenne des 3 cycles, est archivée dans
% Results/02_Pre-article_posture/Preliminary_data_posture.xlsx)
CorrelationROMOutputFile = fullfile(Folder.toolbox, 'Multi', 'Results', 'Correlation_Posture_ROM.xlsx');
% InclinationOutputFile : sortie de InclinationClassification (stratification
% de l'inclinaison et seuil critique)
InclinationOutputFile    = fullfile(Folder.toolbox, 'Multi', 'Results', 'Inclination_Classification.xlsx');
% AsymptomaticOutputFile : sortie de AsymptomaticComparison (épaules saines
% controlatérales, feuilles _Asym de PostureDataFile)
AsymptomaticOutputFile   = fullfile(Folder.toolbox, 'Multi', 'Results', 'Asymptomatic_Comparison.xlsx');
% ArticleFigureFolder : figures de l'article (PlotArticleFigures, une par
% fichier, PDF / SVG / PNG), à côté de PostureDataFile (OneDrive)
ArticleFigureFolder      = fullfile(fileparts(PostureDataFile), 'Figures_article');
% CurveCheckFolder : sorties de CheckCurvesFromDatabase (QC_courbes.xlsx,
% figures), à côté de PostureDataFile (OneDrive)
CurveCheckFolder         = fullfile(fileparts(PostureDataFile), 'Controle_courbes');

% PatientInfosFile : fichier Excel de sortie (infos démographiques patients)
PatientInfosFile = fullfile(ResultsFolder, 'PatientInfos_Summary.xlsx');

% DataAvailabilityFile : fichier Excel de sortie (disponibilité des données)
DataAvailabilityFile = fullfile(ResultsFolder, 'DataAvailability_Summary.xlsx');

% ContralateralEligibilityFile : fichier Excel de sortie
ContralateralEligibilityFile = fullfile(ResultsFolder, 'ContralateralEligibility_Summary.xlsx');

% RegistreFolder : export des résultats par épaule pour le registre local
% (resultats.csv, courbes.csv, run.json, voir IO/ExportRegistre.m)
RegistreFolder = fullfile(ResultsFolder, 'Registre');

% SaveDatabase : true pour sauvegarder .mat
SaveDatabase = true;
DatabaseFile = fullfile(ResultsFolder, sprintf('Database_%d_E02_01_Posture_rTSA.mat', size(PatientSelection, 1)));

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


