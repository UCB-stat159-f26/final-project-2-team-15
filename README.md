# Berkeley Police Data Analysis

**STAT 159 Final Project**

**Authors:** Ivan Chan, Shiyi Yuan, Leyao Huang

[![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/https://ucb-stat159-f26.github.io/final-project-2-team-15/HEAD)

**[View Project Website](https://ucb-stat159-f26.github.io/final-project-2-team-15/)**

## Project overview

We use public records from the Berkeley Police Transparency Hub to investigate patterns in policing and public safety in Berkeley, California. Our project examines three datasets: Crime, Calls for Service, and Use of Force.

We study when and where criminal incidents are recorded, how calls for service are prioritized, how calls vary near UC Berkeley during the academic year, and how recorded use-of-force incidents vary across racial groups and geographic locations.

The [main report](main.ipynb) presents our research questions, methodology, figures, findings, and limitations.

## Analyses and authors

| Component | Lead | Scope |
| --- | --- | --- |
| Calls for Service | Shiyi Yuan | Examines how high-priority calls vary by incident type and reporting channel, and compares call volume and priority near campus with the rest of Berkeley. |
| Crime | Ivan Chan | Examines how recorded incident types are distributed by hour, day of week, and ZIP code. |
| Use of Force | Leyao Huang | Examines how recorded use-of-force levels vary across incidents involving different racial groups and identifies geographic concentrations of recorded use-of-force incidents across Berkeley street blocks. |

See [Contributions and Reflections](contributions_reflections.ipynb) for individual accounts of project contributions and learning experiences, and [AI Documentation](ai-documentation.txt) for the team's use of AI tools.

## Data sources

- [Berkeley Police Transparency Hub](https://bpd-transparency-initiative-berkeleypd.hub.arcgis.com/search) provides the three raw datasets in `data/`.
- The UC Berkeley Registrar's published academic calendars provide the semester dates in [academic_calendar.csv](data/academic_calendar.csv).
- [California ZIP Code Boundaries](https://data.ca.gov/@california-department-of-technology/ca-zip-code-boundaries) provides the geographic boundaries used in the crime maps.

The original datasets are preserved separately from the generated analysis outputs to support transparency and reproducibility.

## Set up the environment

From the repository root, create and activate the Conda environment:

```bash
conda env create -f environment.yml
conda activate final-project-env
```

If `conda activate` does not work on Berkeley DataHub, use the following alternative:

```bash
source /srv/conda/bin/activate final-project-env
```

Register the R kernel used by the Calls for Service notebooks:

```bash
Rscript -e 'IRkernel::installspec(name = "ir", displayname = "R", user = TRUE)'
```

Check the available Jupyter kernels:

```bash
jupyter kernelspec list
```

Ensure that the notebooks use Python and R kernels associated with the project environment.

If the environment already exists, update it with:

```bash
conda env update --name final-project-env --file environment.yml
```

### Run with Binder

Alternatively, readers can launch an interactive Jupyter
environment using the Binder badge at the top of this
README. Binder installs the project dependencies specified
in `environment.yml`, allowing readers to explore and
execute the analysis notebooks without installing the
environment locally.

## Run the analyses

Run the following commands from the repository root with the environment activated.

To execute the complete analysis pipeline:

```bash
make all
```

To execute each dataset's analysis independently:

```bash
make crime
make cfs
make uof
```

The analysis targets execute the notebooks in place and regenerate the figures and summary tables under `outputs/`.

Open [main.ipynb](main.ipynb) after running the analyses to read the complete report.

## Run the unit tests

The project includes unit tests for reusable Python and R analysis functions.

To run all unit tests:

```bash
make test
```

To run the tests for each dataset independently:

```bash
make test-crime
make test-cfs
make test-uof
```

These tests help verify the correctness of the data processing and analysis functions used throughout the project.

## Build the project website

The project website is built using MyST Markdown
and the Book Theme. The website structure and
configuration are defined in `myst.yml`.

To install MyST:

​```bash
pip install mystmd
​```

To preview the website locally:

​```bash
myst start
​```

To generate the static HTML website:

​```bash
myst build --html
​```

The generated website files are stored in `_build/`.

## Repository layout

| Path | Contents |
| --- | --- |
| [main.ipynb](main.ipynb) | Main report containing the research questions, methodology, findings, and limitations |
| [notebooks/](notebooks/) | Crime, Calls for Service, and Use of Force analysis notebooks |
| [scripts/](scripts/) | Reusable Python and R analysis functions |
| [tests/](tests/) | Unit tests for the analysis functions |
| [data/](data/) | Raw datasets, academic calendar dates, and ZIP code boundaries |
| [outputs/](outputs/) | Figures and summary tables generated by the notebooks |
| [environment.yml](environment.yml) | Conda environment configuration and project dependencies |
| [Makefile](Makefile) | Automated analysis and testing workflow |
| [.gitignore](.gitignore) | Files and directories excluded from version control |
| [contributions_reflections.ipynb](contributions_reflections.ipynb) | Individual contributions and project reflections |
| [ai-documentation.txt](ai-documentation.txt) | Documentation of AI assistance throughout the project |
| [`myst.yml`](myst.yml) | MyST website configuration, metadata, and table of contents |
| [`LICENSE`](LICENSE) | Licensing information for the project source code and content |

## Reproducibility

This project follows reproducible computational research practices by separating raw data, reusable analysis functions, computational notebooks, and generated outputs.

The Conda environment specifies the required Python and R dependencies, while the Makefile provides a centralized workflow for executing analyses and running unit tests. Generated figures and tables are stored separately from the original datasets.

Git and GitHub are used for version control, collaboration, and tracking changes throughout the development of the project.

## Limitations

The datasets represent recorded police activity rather than a complete measure of crime, public safety, or police interactions in Berkeley. Differences in reporting practices, geographic coverage, missing values, and observation periods may affect comparisons.

Our analyses are primarily descriptive and should not be interpreted as establishing causal relationships. Additional dataset-specific limitations are discussed in the main report.

## License

The source code developed for this project is licensed under
the [BSD 3-Clause License](https://opensource.org/license/bsd-3-clause).

The report, original figures, and written documentation are
licensed under the [Creative Commons Attribution 4.0
International License](https://creativecommons.org/licenses/by/4.0/).

The original datasets remain subject to the licensing terms
of their respective data providers.