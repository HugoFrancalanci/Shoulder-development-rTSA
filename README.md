<p align="center">
  <img src="docs/logo_blab.png" alt="B-Lab, Biomechanics and Translational Research In Surgery" width="340">
</p>

<h1 align="center">Shoulder Development rTSA</h1>

<p align="center">
  A MATLAB toolbox to analyse the factors related to shoulder function<br>
  before and after reverse shoulder arthroplasty.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Processing-MATLAB-b3124f" alt="MATLAB">
  <img src="https://img.shields.io/badge/Input-C3D-b3124f" alt="C3D">
  <img src="https://img.shields.io/badge/Status-active_research-b3124f" alt="Status: active research">
  <img src="https://img.shields.io/badge/Patient_data-not_included-2b1459" alt="Patient data not included">
</p>

<p align="center"><b>English</b> | <a href="README.fr.md">Français</a></p>

![Both arms raised sideways, the scapula following the movement, and scapula rotation against arm elevation for many shoulders](docs/overview_en.png)

<p align="center"><sub>Drawn from real recordings, without any identifying information.</sub></p>

## Why

This toolbox is part of a PhD project at the B-Lab (Biomechanics and Translational Research in Surgery Group, University of Geneva). The project looks at the factors related to shoulder function before and after reverse shoulder arthroplasty.

It computes the movement data used to study these factors, from a single session to a whole cohort. Some parts are stable and validated, others are still experimental.

## Five factors

1. Surgical parameters
2. Preoperative assessment
3. Patient characteristics
4. Postoperative assessment
5. Scapulohumeral rhythm (SHR) assessment

## What it computes

| Domain | Content |
|---|---|
| **Joint kinematics** | Euler angles following ISB recommendations, with quaternions as a complement |
| **Joint centre** | Glenohumeral centre of rotation with the SCoRE method, compared with Rab regression and CT |
| **Thorax posture** | Inclination and contribution of the thorax to arm movement |
| **Scapulohumeral rhythm** | Several formulas, compared on the same data |
| **Quality** | Checks on curves, joint centre and available data |

## How it works

```mermaid
flowchart LR
    A[C3D files and<br>session sheet] --> B[Solo<br>one session, checked by eye]
    A --> C[Multi<br>whole cohort, in parallel]
    B -. same calculation .- C
    C --> D[Values<br>and curves]
    D --> E[Registry]
    D --> F[Study analyses]
```

| Mode | Use |
|---|---|
| **Solo** | Process one session, look at the figures, run the validation tests |
| **Multi** | Apply the same calculation to every shoulder, and recompute only what has changed |

The registry is a separate project: [Registry-shoulder-rTSA](https://github.com/HugoFrancalanci/Registry-shoulder-rTSA).

## Development principles

- **Traceability**: each method rests on a scientific reference and a validation step.
- **Backward compatibility**: sessions already processed should never break silently.
- **Readable output**: console reports and checks are part of the code.

## Getting started

You need Windows and MATLAB, with the Parallel Computing Toolbox for the cohort mode. The C3D reader (BTK) is included.

**One session**

1. Set `MainFolder` at the top of `Solo/MAIN_Protocol_01.m`.
2. Run the script and select the session folder.

**A cohort**

1. Set the data folder and the options in `Multi/userCommands_Multi.m`.
2. Start the registry, which provides the list of shoulders. Without it, write the list in `Multi/PatientSelection_local.m`, which Git ignores:

   ```matlab
   % {patient ID, side, PRE session, POST session}
   PatientSelection = { ...
       '00000000', 'R', '2023', '2024'; ...
       };
   ```

3. Run `Multi/MAIN_MULTI.m`.

Details are in the [cohort pipeline guide](1-Processing/Protocol01/Multi/README.md) (in French).

## Repository layout

```
1-Processing/
  Protocol01/
    Core/              kinematics, joint centre, thorax, rhythm
    Init/, IO/         data structures, import and export
    Solo/              one session: processing, figures, tests
    Multi/             cohort pipeline
      Valeurs/         values computed for each shoulder
      Registre/        export to the registry
      Analyses/        analyses for each study
    userCommands.txt   processing settings
  dependencies/        third-party functions
docs/                  images of this page
```

## Privacy

This repository is for code only. Recordings, session sheets, results per patient and local lists (`*_local.m`) stay outside it and are ignored by Git.

## License

[CC BY-NC 4.0](LICENSE.md): reuse with credit to the authors, no commercial use. Third-party functions in `1-Processing/dependencies/` keep their own license.
