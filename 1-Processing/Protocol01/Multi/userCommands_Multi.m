% -------------------------------------------------------------------------
% MULTI-PATIENT USER COMMANDS
% -------------------------------------------------------------------------
% Configuration lue par MAIN_MULTI_Protocol_01.m avant de lancer le
% traitement. Modifier ce fichier pour choisir les patients et le côté à
% traiter, sans toucher au script principal.
% -------------------------------------------------------------------------

% DataFolder : dossier racine contenant un sous-dossier par patient
DataFolder = 'C:\Users\franc\OneDrive - Université de Genève\PhD Hugo\05_Ressources\01_Data\01_Etudes\E02_Classification_rTSA\Clinique\Données\KLAB-UPPERLIMB-PROTOCOL01\Data';

% PatientSelection : {ID patient, côté à traiter, date PRE, date POST}
%   ID patient : identifiant retrouvé comme sous-chaîne du nom du dossier
%                patient 
%   Côté       : 1 = Gauche (L), 0 = Droit (R)
%                (accepte aussi 'R', 'L' ou 'RL' pour les deux côtés)
%   Date PRE/POST : date complète 'YYYYMMDD' (ex: '20231003') ou juste
%                l'année 'YYYY' (ex: '2023'). Le script prend le dossier 
%                de session dont le nom commence par cette valeur. Toujours 
%                renseigner les deux, même si le patient a plus de 2 sessions 
%                sur le disque : seules les dates indiquées ici sont traitées.
%                Attention : une année seule doit correspondre à une seule
%                session sur le disque, sinon c'est ambigu.
PatientSelection = { ...
    };

% SkipKinematics : true pour sauter le calcul cinématique
SkipKinematics = false;

% ResultsFolder : dossier où sont écrits les Excels de sortie. 
ResultsFolder = fullfile(fileparts(mfilename('fullpath')), 'Results');

% OutputFile : fichier Excel de sortie (contributions cliniques HT/GH/ST/TX)
OutputFile = fullfile(ResultsFolder, 'ClinicalContributions_Summary.xlsx');

% PatientInfosFile : fichier Excel de sortie (infos démographiques patients)
PatientInfosFile = fullfile(ResultsFolder, 'PatientInfos_Summary.xlsx');

% DataAvailabilityFile : fichier Excel de sortie (disponibilité des données)
DataAvailabilityFile = fullfile(ResultsFolder, 'DataAvailability_Summary.xlsx');

% SaveDatabase : true pour sauvegarder, en plus des Excels, un seul fichier
% PatientDatabase.mat contenant le Trial complet de chaque patient, avec Patient/Session/
% Pathology.
SaveDatabase = true;
DatabaseFile = fullfile(ResultsFolder, 'Database_182_E02_01_Posture_rTSA.mat');


