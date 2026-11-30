
# Supplier Risk Modeling: Manufacturing Downtime Prediction

A machine-learning and predictive analytics project using supplier-quality and manufacturing data to predict downtime risk and estimate downtime duration.

The project combines SQL-based data preparation, Python machine learning, manual model benchmarking, Azure Machine Learning AutoML, model explainability, held-out evaluation, and Power BI analytics.

**Deployment status:**  Both Azure ML managed online endpoints were successfully deployed and sample-tested, then deleted after evidence capture to avoid ongoing online compute charges.

---

## Table of Contents

- [Supplier Risk Modeling: Manufacturing Downtime Prediction](#supplier-risk-modeling-manufacturing-downtime-prediction)
  - [Table of Contents](#table-of-contents)
- [Objective](#objective)
- [Business Problem](#business-problem)
- [Project Overview](#project-overview)
- [Dataset](#dataset)
  - [Database Architecture and Data Loading](#database-architecture-and-data-loading)
  - [Original Data Source](#original-data-source)
  - [Validated Dataset](#validated-dataset)
    - [Duplicate Investigation and Removal](#duplicate-investigation-and-removal)
  - [Local Reproducibility Dataset](#local-reproducibility-dataset)
- [Prediction Tasks](#prediction-tasks)
  - [Classification](#classification)
  - [Regression](#regression)
- [Methodology](#methodology)
  - [Data Validation](#data-validation)
    - [Data Standardization](#data-standardization)
  - [Exploratory Data Analysis](#exploratory-data-analysis)
  - [Feature Engineering](#feature-engineering)
  - [Data Preprocessing](#data-preprocessing)
  - [Train-Test Preparation](#train-test-preparation)
  - [Model Development](#model-development)
    - [Classification models](#classification-models)
    - [Regression models](#regression-models)
- [Model Benchmarking and Selection](#model-benchmarking-and-selection)
  - [Azure ML AutoML Selection](#azure-ml-automl-selection)
- [Final Held-Out Model Evaluation](#final-held-out-model-evaluation)
  - [Classification Performance](#classification-performance)
  - [Regression Performance](#regression-performance)
- [Model Explainability](#model-explainability)
  - [Classification Explainability](#classification-explainability)
  - [Regression Explainability](#regression-explainability)
  - [Explainability Limitations](#explainability-limitations)
- [Azure Machine Learning Deployment](#azure-machine-learning-deployment)
  - [Selected AutoML Models](#selected-automl-models)
  - [Classification Endpoint](#classification-endpoint)
  - [Regression Endpoint](#regression-endpoint)
  - [Deployment Environment and Scoring](#deployment-environment-and-scoring)
  - [Endpoint Testing](#endpoint-testing)
  - [Deployment and Azure Resource Cleanup](#deployment-and-azure-resource-cleanup)
- [Offline Inference and Power BI](#offline-inference-and-power-bi)
  - [Power BI](#power-bi)
- [Technology Stack](#technology-stack)
  - [Data Analytics](#data-analytics)
  - [Machine Learning](#machine-learning)
  - [Cloud](#cloud)
  - [Development](#development)
- [📂 Folder Structure](#-folder-structure)
- [Reproducibility and Setup](#reproducibility-and-setup)
  - [Software Environment](#software-environment)
  - [1. Clone the Repository](#1-clone-the-repository)
  - [2. Create a Python Environment](#2-create-a-python-environment)
  - [3. Install Dependencies](#3-install-dependencies)
  - [4. Configure the Data Source](#4-configure-the-data-source)
  - [5. Configure Environment Variables](#5-configure-environment-variables)
  - [6. Run the Notebook](#6-run-the-notebook)
- [Limitations](#limitations)
- [Potential Future Improvements](#potential-future-improvements)
  - [Temporal Validation](#temporal-validation)
  - [Classification Threshold Optimization](#classification-threshold-optimization)
  - [Regression Improvement](#regression-improvement)
  - [Historical Feature Validation](#historical-feature-validation)
  - [Model Monitoring](#model-monitoring)
  - [Operational Reporting](#operational-reporting)
  - [Reproducibility](#reproducibility)
- [Project Status](#project-status)
  - [Final Summary](#final-summary)
  - [Project Visuals](#project-visuals)
    - [1. SQL Data Validation and Feature Engineering](#1-sql-data-validation-and-feature-engineering)
    - [2. Exploratory Data Analysis](#2-exploratory-data-analysis)
    - [3. Classification Model Evaluation](#3-classification-model-evaluation)
    - [4. Regression Model Evaluation](#4-regression-model-evaluation)
    - [5. Model Explainability with SHAP](#5-model-explainability-with-shap)
    - [6. Azure Machine Learning AutoML](#6-azure-machine-learning-automl)
    - [7. Azure Machine Learning Deployment and Inference](#7-azure-machine-learning-deployment-and-inference)
    - [8. Power BI Dashboard](#8-power-bi-dashboard)

---

# Objective

Develop and evaluate machine-learning models using supplier-quality and manufacturing data to:

1. Predict whether a manufacturing event will experience downtime.
2. Estimate downtime duration in minutes when downtime occurs.

The project combines:

- SQL-based data validation and feature engineering.
- Exploratory data analysis.
- Python data preparation.
- Classification and regression modeling.
- Manual machine-learning benchmarking.
- Azure Machine Learning AutoML.
- Model evaluation and comparison.
- Permutation feature importance.
- SHAP model explainability.
- Model packaging and local inference.
- Azure ML model registration.
- Managed online endpoint deployment and testing.
- Power BI manufacturing analytics.

The primary predictive objective is downtime-risk classification because identifying potentially high-risk manufacturing events can support earlier investigation.

The regression model provides complementary information about potential downtime duration.

The models are intended to support operational assessment and prioritization, not to replace manufacturing expertise or establish the causes of downtime.

---

# Business Problem

Manufacturing organizations can experience production disruption when quality issues are associated with unexpected downtime.

Traditional reporting can identify historical patterns, including:

- Which suppliers contribute the most defects.
- Which plants experience higher downtime.
- Which defect categories are associated with production disruption.
- How downtime varies across manufacturing events.
- Which materials and operational characteristics are associated with quality issues.

However, historical reporting alone does not directly answer:

**Can manufacturing events associated with downtime risk be identified using historical supplier-quality and operational information?**

This project addresses two related predictive questions:

1. **Downtime Risk:** Is a manufacturing event likely to experience downtime?
2. **Downtime Duration:** When downtime occurs, how many minutes might be associated with the event?

The classification model provides the primary risk signal.

The regression model provides an additional estimate of potential downtime severity.

---

# Project Overview

The project follows an analytics and machine-learning workflow.

```text
Manufacturing and Supplier Data
             |
             v
      Azure SQL Database
             |
             v
          Metrics
             |
             v
       Metrics_Clean
             |
             v
      dbo.vw_ML_Features
             |
             v
     Python Modeling Workflow
              |
              v
       Data Validation
              |
              v
      Feature Preparation
              |
       +------+------+
       |             |
       v             v
 Classification   Regression
       |             |
       +------+------+
              |
              v
    Manual Model Benchmarking
              |
              v
       Azure ML AutoML
              |
              v
      VotingEnsemble Models
              |
              v
     Held-Out Test Evaluation
              |
              v
      Model Explainability
              |
              v
    Historical Azure ML Deployment
              |
              v
       Endpoint Testing
              |
              v
Online Endpoint and Deployment Deletion
              |
              v
       Local Offline Inference
              |
              v
        Power BI Analytics
```

The original data source and the local reproducibility layer are maintained separately.

---

# Dataset

## Database Architecture and Data Loading

The project database was designed and implemented in Azure SQL Database using a relational star schema consisting of a central fact table and supporting dimension tables.

**Fact table:**

- `Metrics`: Stores manufacturing event-level records, including date, supplier, plant, material, defect, defect quantity, and downtime information.

**Dimension tables:**

- `DateDimension`
- `SubCategory`
- `Material`
- `MaterialType`
- `Vendor`
- `Plant`
- `Defect`
- `DefectType`

Primary key and foreign key constraints were established to enforce relationships between the fact and dimension tables. Performance indexes were also created on selected fact-table foreign key columns.

The dimension tables were populated using a combination of manually inserted reference data, source CSV data, and programmatically generated calendar records. The `Material` dimension was derived from distinct `MaterialID` values in the `Metrics` fact table because the source dataset did not provide a separate material reference file.

The original CSV dataset contained **6,145 transactional records**, which were loaded into the `Metrics` table using SQL INSERT statements in batches to accommodate SQL Server insertion limits.

Post-load validation confirmed the expected table record counts, primary key uniqueness in the fact table, and referential integrity across all eight foreign key relationships.

The database was subsequently subjected to data quality assessment, duplicate investigation, cleaning, and standardization before preparing the analytics-ready dataset.


## Original Data Source

This project uses a supplier quality and manufacturing dataset. Microsoft's [**Supplier Quality Analysis sample for Power BI**](https://learn.microsoft.com/en-us/power-bi/create-reports/sample-supplier-quality) is included as a related reference.

The dataset contains manufacturing quality and operational information, including defect quantities, suppliers, plants, materials, defect types, and manufacturing downtime.

The original `Metrics` table contained **6,145 records**.

The project dataset was stored in an Azure SQL Database and organized across the following subject areas:

- Manufacturing metrics
- Suppliers
- Plants
- Materials and material types
- Defects and defect types
- Subcategories
- Date information
- Defect category mappings

Additional features, including historical supplier, plant, material, and defect risk measures, were engineered using SQL Server as part of this project.

The final machine-learning dataset was generated from the SQL view:

```sql
dbo.vw_ML_Features
```

The view combines validated manufacturing metrics with supporting dimension information and engineered features.

The Python workflow loads the feature view using:

```sql
SELECT *
FROM dbo.vw_ML_Features;
```

The notebook supports both Azure SQL and a preserved local CSV source.

## Validated Dataset

The original `Metrics` table contained 6,145 records.

SQL validation and deduplication reduced the dataset to 5,952 manufacturing events.

| Object | Records |
|---|---:|
| `Metrics` | 6,145 |
| `Metrics_Clean` | 5,952 |

### Duplicate Investigation and Removal

A full-grain duplicate investigation was performed using the complete set of manufacturing event attributes.

The SQL analysis identified:

- **133 duplicate groups**
- **326 total records** across those groups
- **193 excess duplicate rows** removed

The `Metrics_Clean` table retains one representative record from each duplicate group, selected using `ROW_NUMBER()` ordered by `RecordID`.

The cleaned dataset contains **5,952 records**, compared with the original 6,145 records.

The original `Metrics` table was retained separately from the cleaned `Metrics_Clean` table.

The cleaned metrics table contains unique `RecordID` values.

The extracted machine-learning dataset contains:

| Attribute | Value |
|---|---:|
| Records | 5,952 |
| Variables | 29 |

The notebook performs post-extraction checks for:

- Missing values.
- Duplicate records.
- Negative operational values.
- Binary indicator consistency.
- Production calendar ranges.
- Target consistency.
- Categorical feature consistency.

The notebook reports no missing values, duplicate records, or negative operational values in the validated feature dataset.

The feature view represents the final analytical dataset passed to Python. It is not the complete Azure SQL database.

## Local Reproducibility Dataset

The notebook supports a local CSV copy of the final machine-learning feature dataset.

Recommended location:

```text
data/processed/supplier_quality_ml_features.csv
```

This file contains the data exported from:

```sql
SELECT *
FROM dbo.vw_ML_Features;
```

The notebook supports two data-source configurations:

| Setting | Description |
|---|---|
| `azure_sql` | Loads the original SQL feature view, with CSV fallback when available |
| `csv` | Loads the preserved local CSV directly |

The original project architecture is:

```text
Azure SQL Database
        |
        v
Metrics_Clean
        |
        v
dbo.vw_ML_Features
        |
        v
Python Modeling
```

The local reproducibility architecture is:

```text
data/processed/
        |
        v
supplier_quality_ml_features.csv
        |
        v
Python Modeling
```

The local CSV allows the core data preparation and modeling workflow to continue without an active Azure SQL Database.

It does not replace the original relational database or its SQL feature-engineering process.

---

# Prediction Tasks

The project addresses two complementary machine-learning problems.

## Classification

**Business question:**

Will this manufacturing event experience downtime?

Target:

```text
Has_Downtime

0 = No downtime
1 = Downtime occurred
```

The classification model produces a predicted downtime-risk class and class probabilities.

The model is the primary predictive use case because it can support prioritization of manufacturing events for further investigation.

## Regression

**Business question:**

How many minutes of downtime are associated with an event when downtime occurs?

Target:

```text
DowntimeMin
```

The regression dataset is restricted to:

```python
DowntimeMin > 0
```

The model estimates downtime duration for qualifying observations.

The regression model is therefore conditional on downtime occurring. It does not predict zero versus non-zero downtime.

The two models can be interpreted as a two-stage prediction framework:

```text
Manufacturing Event
        |
        v
Downtime Classifier
        |
        +----------------+
        |                |
        v                v
    No Downtime       Downtime
                         |
                         v
                  Duration Model
                         |
                         v
                 Estimated Minutes
```

---

# Methodology

## Data Validation

SQL performed the primary data-cleaning activities.

These included:

- Missing-value investigation.
- Invalid-value detection.
- Duplicate investigation and removal.
- Text standardization.
- Referential integrity validation.
- Data consistency checks.

The final cleaned metrics table contains 5,952 records.

Python performs additional validation after extracting the machine-learning feature dataset.

No data transformations are performed during the notebook's initial validation stage.


### Data Standardization

SQL updates were used to standardize selected dimension-table values.

The activities included:

- Standardizing vendor-name capitalization and replacing double-space sequences.
- Correcting inconsistent plant-location names, including spelling and capitalization variations.

These updates improved consistency in the descriptive dimension attributes used for reporting and analysis.

## Exploratory Data Analysis

Exploratory data analysis examines the characteristics of the manufacturing dataset before model development.

The analysis includes:

- Numerical feature distributions.
- Classification target distribution.
- Downtime duration distribution.
- Correlation analysis.
- Outlier investigation.
- Percentile analysis.
- Categorical feature frequencies.
- Relationships between predictors and targets.

The original downtime duration variable contains many zero values.

The notebook also identifies substantial variability in defect quantities and downtime durations.

These characteristics informed the separate classification and regression modeling workflows.

## Feature Engineering

The SQL feature view combines manufacturing metrics with supplier, plant, material, defect, and other dimension information.

The machine-learning feature dataset includes:

- Production year.
- Production month.
- Production quarter.
- Vendor information.
- Plant information.
- Material information.
- Material type.
- Defect information.
- Defect type.
- Subcategory.
- Defect quantity.
- Extreme-defect indicator.
- Downtime duration.
- Downtime classification target.
- Historical operational risk features.

Historical risk features include:

| Feature | Description |
|---|---|
| `Historical_Plant_Failure_Rate` | Historical plant downtime indicator based on prior records; fractional rates were not preserved in the original calculation. |
| `Historical_Plant_Event_Count` | Previous plant quality events. |
| `Historical_Vendor_Failure_Rate` | Historical supplier downtime indicator based on prior records; fractional rates were not preserved in the original calculation. |
| `Historical_Vendor_Event_Count` | Previous supplier quality events. |
| `Historical_Material_Failure_Rate` | Historical material downtime indicator based on prior records; fractional rates were not preserved in the original calculation. |
| `Historical_Defect_Failure_Rate` | Historical defect-type downtime indicator based on prior records; fractional rates were not preserved in the original calculation. |


The SQL feature-engineering process uses previous-event calculations to generate historical risk features. Each calculation excludes
the current record and uses preceding records within the corresponding plant, supplier, material, or defect group.

The temporal validity of these features, including event ordering and their use in future-event prediction, has not been fully validated.

## Data Preprocessing

The notebook prepares separate classification and regression datasets.

The initial modeling feature set contains 24 predictors.

Seven identifier or code fields are excluded from the final predictor set, leaving 17 predictors for each task.

The predictor types are:

| Feature type | Count |
|---|---:|
| Numerical | 10 |
| Categorical | 6 |
| Binary | 1 |
| **Total** | **17** |

Separate preprocessing workflows are used for classification and regression.

The preprocessing approach includes:

- Numerical scaling.
- Categorical encoding.
- Binary feature handling.
- Consistent transformation between training and inference.

The notebook uses scikit-learn preprocessing components, including `StandardScaler`, `OneHotEncoder`, and `ColumnTransformer`.

The transformed feature dimensions differ between the classification and regression workflows because categorical encodings are fitted separately.

## Train-Test Preparation

The notebook uses separate training and held-out test partitions.

| Task | Training observations | Test observations |
|---|---:|---:|
| Classification | 4,761 | 1,191 |
| Regression | 1,732 | 433 |

The regression population includes only observations with positive recorded downtime.

Cross-validation and hyperparameter tuning are performed during model development.

The held-out test data is retained for final evaluation of the selected AutoML models.

The notebook also verifies that prediction outputs align with their corresponding held-out target indices.

## Model Development

The project evaluates baseline and advanced machine-learning models.

### Classification models

- Logistic Regression.
- Random Forest Classifier.
- XGBoost Classifier.
- LightGBM Classifier.

### Regression models

- Linear Regression.
- Random Forest Regressor.
- XGBoost Regressor.
- LightGBM Regressor.

The manual modeling workflow includes:

- Baseline development.
- Cross-validation.
- Hyperparameter tuning.
- Model comparison.
- Evaluation using task-specific metrics.

Azure ML AutoML was used as a separate automated model-development and benchmarking workflow.

---

# Model Benchmarking and Selection

The project compares manually developed models with Azure ML AutoML candidates.

The manual models and AutoML models are distinct workflows.

The strongest manually developed candidate was Random Forest for both classification and regression.

Azure ML AutoML selected VotingEnsemble candidates for both prediction tasks.

## Azure ML AutoML Selection

| Task | AutoML job | Selected candidate | Displayed development score |
|---|---|---|---:|
| Classification | `loving_sheep_rb808gdnts` | VotingEnsemble | 0.96684 |
| Regression | `cool_office_zhhy5sqmmp` | VotingEnsemble | 0.28327 |

The AutoML development scores are used to document the selected candidates.

They are not the final held-out test results.

The selected VotingEnsemble models were downloaded as MLflow model packages and evaluated against the held-out test datasets.

The same AutoML model candidates were used for the historical Azure ML online deployments.

---

# Final Held-Out Model Evaluation

The selected AutoML VotingEnsemble models were evaluated using their corresponding held-out test datasets.

The notebook generated local predictions from the downloaded MLflow model packages.

Prediction alignment was verified before calculating the final evaluation metrics.

## Classification Performance

<badge color="success">91.44% accuracy</badge>

The final held-out classification results were:

| Metric | Result |
|---|---:|
| Accuracy | 91.44% |
| Precision | 87.36% |
| Recall | 89.38% |
| F1 Score | 88.36% |
| ROC-AUC | Approximately 0.97 |

The classification model demonstrates strong ability to distinguish manufacturing events associated with downtime from those without downtime in the evaluated test dataset.

However, false-positive and false-negative predictions remain possible.

The model should therefore be treated as a risk-assessment tool rather than a guarantee that downtime will or will not occur.

## Regression Performance

The final held-out regression results were:

| Metric | Result |
|---|---:|
| R² | 0.35 |
| MAE | 50.30 minutes |
| RMSE | 106.94 minutes |

The regression model explains approximately 35% of the variation in held-out downtime duration.

The MAE indicates an average absolute prediction error of approximately 50.30 minutes.

The higher RMSE reflects the influence of larger prediction errors.

The regression model provides some information about downtime duration, but individual predictions may have substantial errors, particularly for long-duration events.

The classification model demonstrates stronger predictive performance for its intended objective than the regression model does for exact downtime duration.

---

# Model Explainability

The notebook uses permutation feature importance and SHAP analysis to examine model behavior.

The objective is to understand which features contribute to the fitted models' predictions.

## Classification Explainability

Permutation feature importance identified `DefectTypeName` as the leading feature in the reported classification analysis.

The approximate mean decrease in ROC-AUC when the feature was shuffled was 0.18.

Other features with smaller reported contributions included:

- `MaterialTypeName`.
- `PlantLocation`.
- `DefectQty`.
- `Historical_Vendor_Event_Count`.

The SHAP analysis also examined contributions from defect type, material type, plant location, subcategory, and historical supplier information.

## Regression Explainability

Permutation importance identified `DefectQty` as the leading feature in the reported regression analysis.

The approximate mean decrease in R² when the feature was shuffled was 0.49.

Other features included:

- `PlantLocation`.
- `MaterialTypeName`.
- `VendorName`.
- `Historical_Vendor_Event_Count`.
- `SubCategoryName`.

SHAP analysis also identified defect quantity as an important contributor to the regression model's predictions.

## Explainability Limitations

The notebook uses relatively small SHAP samples.

Categorical features are encoded for the SHAP analysis, so their numerical values should not be interpreted as meaningful ordered quantities.

Permutation importance and SHAP explain patterns learned by the models.

They do not establish causation or prove the operational reasons for downtime.

---

# Azure Machine Learning Deployment

Azure Machine Learning was used for automated model development, model management, model registration, and historical managed online deployment.

Both selected AutoML VotingEnsemble models were deployed independently through Azure Machine Learning Studio.

The deployment workflow included:

- Selecting the completed AutoML models.
- Deploying the classification model.
- Deploying the regression model.
- Verifying endpoint provisioning.
- Testing sample observations.
- Capturing deployment evidence.
- Deleting both online endpoints.
- Verifying endpoint cleanup.

## Selected AutoML Models

| Task | AutoML job | Model candidate |
|---|---|---|
| Classification | `loving_sheep_rb808gdnts` | VotingEnsemble |
| Regression | `cool_office_zhhy5sqmmp` | VotingEnsemble |

The displayed development scores were:

- Classification: 0.96684.
- Regression: 0.28327.

## Classification Endpoint

The classification model was deployed using Azure Machine Learning Studio.

| Configuration | Value |
|---|---|
| Endpoint | `supplier-dt-class-automl` |
| Deployment | `votingensemble-classifier` |
| Model asset | `lovingsheeprb8018:1` |
| VM size | `Standard_D2as_v4` |
| Instance count | 1 |
| Authentication | Key |
| Traffic allocation | 100% |

Azure ML Studio confirmed that the endpoint and deployment reached `Succeeded`.

## Regression Endpoint

The regression model was deployed independently.

| Configuration | Value |
|---|---|
| Endpoint | `supplier-dt-reg-automl` |
| Deployment | `votingensemble-regressor` |
| Model asset | `coolofficezhhy518:1` |
| VM size | `Standard_D2as_v4` |
| Instance count | 1 |
| Authentication | Key |
| Traffic allocation | 100% |

Azure ML Studio confirmed that the endpoint and deployment reached `Succeeded`.

## Deployment Environment and Scoring

Azure Machine Learning generated the scoring script and inference environment for the selected AutoML models during the Studio deployment workflow.

The deployment evidence therefore relates to the AutoML-generated scoring and environment configuration.

The deployment should not be confused with a separately implemented custom LightGBM scoring script.

## Endpoint Testing

The classification endpoint was tested through the Azure Machine Learning Studio Test interface.

Two representative observations were submitted using the 17 predictor features required by the classification model.

The endpoint returned:

| Test | Prediction |
|---|---|
| Test 1 | `[false]` |
| Test 2 | `[true]` |

The second observation had an actual target value of `0` in the original dataset.

The prediction of `true` was therefore a false positive.

This confirms that the endpoint successfully returned a prediction, although the individual prediction did not match the known actual outcome.

The regression endpoint was tested using a sample supplier observation from September 2014.

The endpoint returned:

```text
38.60 minutes
```

The notebook also invoked the regression endpoint through the Azure ML SDK and returned:

```text
38.59975855490129
```

The SDK result was consistent with the Azure ML Studio result.

These sample requests demonstrate endpoint inference. They are separate from the full held-out model evaluation.

## Deployment and Azure Resource Cleanup

Both classification and regression models were successfully deployed through Azure Machine Learning managed online endpoints.

The endpoints were tested, and their inference results were captured before cleanup.

The file `deployment/regression_test_input.json` contains a sample request payload used to test the historical Azure Machine Learning regression endpoint.

The following endpoints were deleted:

- `supplier-dt-class-automl`
- `supplier-dt-reg-automl`

The notebook subsequently verified that both endpoints were absent from the Azure ML workspace by attempting to retrieve them and receiving `ResourceNotFoundError`.

Following the completion of the project, the remaining Azure resources used for the workflow were also deleted, including:

- Azure Machine Learning workspace.
- Azure SQL Database.
- Associated Azure storage resources.

**Current Azure status:** The project's Azure environment has been retired. No active managed online endpoints or retained project Azure infrastructure are maintained.

The downloaded AutoML MLflow model packages and local project artifacts are retained separately for offline analysis and reproducibility.

Deleting the Azure resources does not affect the locally retained model packages, notebook, or project documentation.

---

# Offline Inference and Power BI

The project retains downloaded AutoML MLflow model packages for local inference.

The notebook generates held-out predictions using the downloaded models rather than requiring active online endpoints.

The local prediction directory is:

```text
models/predictions/
```

The prediction files include:

```text
classification_test_features.csv
regression_test_features.csv

automl_classification_predictions.csv
automl_regression_predictions.csv
```

These files support held-out model evaluation and analysis.

The retained models support local inference without active managed online endpoints. The notebook demonstrates this using the held-out test datasets. Scoring new manufacturing records would require preparing the input data using the appropriate feature schema and preprocessing workflow.

## Power BI

Power BI is used for supplier-quality and manufacturing analytics.

Structured model prediction outputs can also be loaded into Power BI from CSV files or database tables.

This provides a reporting approach that does not require Power BI to invoke an active REST endpoint for individual predictions during report refresh.

The notebook documents local prediction generation and Power BI analytics.

An automated live endpoint-to-Power BI integration is not claimed as a completed deliverable.

---

# Technology Stack

## Data Analytics

- Azure SQL Database.
- T-SQL.
- pandas.
- NumPy.
- Power BI.

## Machine Learning

- Python.
- scikit-learn.
- Logistic Regression.
- Random Forest.
- XGBoost.
- LightGBM.
- Azure Machine Learning AutoML.
- MLflow.
- SHAP.
- Joblib.

## Cloud

- Microsoft Azure.
- Azure Machine Learning SDK v2.
- Azure ML model assets.
- Azure ML managed online endpoints (historical deployment).

## Development

- Jupyter Notebook.
- Git.
- GitHub.
- Python 3.10.
- Conda / Python virtual environments.

---

# 📂 Folder Structure

The project separates source data, processed data, notebooks, model packages, prediction outputs, artifacts, documentation, visualizations, and Power BI assets.

```text
Supplier-Risk-Modeling/
|
├── README.md
├── requirements.txt
├── .gitignore
├── .env                       # Local only; never commit
|
├── data/
│   ├── raw/
│   ├── staging/
│   │   ├── automl_classification/
│   │   └── automl_regression/
│   │
│   └── processed/
│       └── supplier_quality_ml_features.csv
|
├── notebooks/
│   └── Supplier_Chain_Risk_Modeling.ipynb
|
├── sql/
|
├── models/
│   ├── automl_voting_ensembles/
│   │   ├── classification/
│   │   │   └── artifacts/
│   │   │       └── outputs/
│   │   │           └── mlflow-model/
│   │   │
│   │   └── regression/
│   │       └── artifacts/
│   │           └── outputs/
│   │               └── mlflow-model/
│   │
│   └── predictions/
│       ├── classification_test_features.csv
│       ├── regression_test_features.csv
│       ├── automl_classification_predictions.csv
│       └── automl_regression_predictions.csv
|
├── artifacts/
│   ├── benchmarks/
│   └── run_logs/
│
├── deployment/
│   └── regression_test_input.json
|
├── images/
│   ├── graphs/
│   │   ├── eda/
│   │   ├── classification/
│   │   ├── regression/
│   │   └── shap/
│   │
│   └── sql/
|
├── power_bi/
|
└── docs/
    └── deployment_notes.md
```

The folder structure represents the notebook's project organization and intended artifact locations.

Only include files and directories that are actually committed to GitHub. Empty or automatically generated folders should not be represented as completed deliverables.

---

# Reproducibility and Setup

## Software Environment

The notebook records the following environment:

| Component | Version |
|---|---|
| Python | 3.10.19 |
| NumPy | 1.23.5 |
| pandas | 1.5.3 |
| scikit-learn | 1.5.1 |
| XGBoost | 1.5.2 |
| LightGBM | 4.6.0 |
| SHAP | 0.44.0 |

Other dependencies are listed in `requirements.txt` without version pins because their exact versions were not recorded in the notebook.

## 1. Clone the Repository

```bash
git clone https://github.com/NnekaAsuzu/Supplier-Risk-Modeling.git

cd Supplier-Risk-Modeling
```

Adjust the repository URL if the published repository uses a different name.

## 2. Create a Python Environment

Python 3.10 is recommended.

```bash
python -m venv .venv
```

Activate the environment.

**Windows PowerShell:**

```powershell
.venv\Scripts\Activate.ps1
```

**macOS / Linux:**

```bash
source .venv/bin/activate
```

## 3. Install Dependencies

```bash
python -m pip install --upgrade pip

pip install -r requirements.txt
```

For Azure SQL connectivity, install the Microsoft ODBC Driver 18 for SQL Server separately at the operating-system level.

## 4. Configure the Data Source

For local reproducibility, set:

```python
DATA_SOURCE = "csv"
```

Ensure the local feature dataset is available at:

```text
data/processed/supplier_quality_ml_features.csv
```

Alternatively, the notebook supports:

```python
DATA_SOURCE = "azure_sql"
```


This option requires an accessible Azure SQL Database with the required feature view, credentials, 
and connection configuration. The original project database has been retired and would need to be recreated
or replaced before this option can be used.


## 5. Configure Environment Variables

The notebook uses environment variables for Azure and database configuration.

Azure ML configuration:

```text
AZURE_SUBSCRIPTION_ID
AZURE_RESOURCE_GROUP
AZURE_WORKSPACE_NAME
AZURE_TENANT_ID
```

Database configuration:

```text
DB_SERVER
DB_PORT
DB_DATABASE
DB_USER
DB_PASSWORD
```

The notebook uses `python-dotenv` to load local environment configuration.

Keep the `.env` file outside version control.

Do not publish passwords, connection strings, subscription secrets, access keys, or endpoint authentication keys.

## 6. Run the Notebook

```bash
jupyter notebook
```

Open:

```text
notebooks/Supplier_Chain_Risk_Modeling.ipynb
```

Execute the sections in order.

The notebook separates optional database and Azure ML connectivity from local data preparation and modeling.

Azure-specific AutoML and endpoint operations require the corresponding Azure resources, permissions, SDK, and authentication.

If the Azure resources have been deleted, use the local CSV and retained model packages for the supported local workflow.

---

# Limitations

The project has several limitations:

- The analysis is based on historical manufacturing and supplier-quality data.
- External operational factors are not included.
- Model performance depends on the quality and availability of historical supplier and manufacturing information.
- Classification errors, including false positives and false negatives, remain possible.
- Downtime duration is substantially harder to predict than downtime occurrence.
- Regression predictions have material uncertainty, especially for long-duration events.
- Historical risk features require careful validation to ensure that only information available before the prediction event is used.
- SHAP analysis uses relatively small samples and encoded categorical features.
- Held-out evaluation does not guarantee equivalent performance on future production data.
- The historical endpoint tests demonstrate successful sample inference, not production readiness.
- No active managed online endpoints are maintained.
- An automated live endpoint-to-Power BI integration is not claimed as implemented.
- Historical failure-rate feature limitation: The four historical failure-rate features were calculated using SQL Server's `AVG()` over an integer downtime indicator. The resulting values did not preserve fractional historical rates as intended. The models were trained using these original feature values. Fractional historical-rate calculations and their impact on model performance have not been validated through a subsequent retraining and evaluation cycle.

The models should be treated as decision-support tools rather than autonomous manufacturing decision systems.

---

# Potential Future Improvements

## Temporal Validation

Evaluate the models using time-based train/test partitions to better represent prediction on future manufacturing events.

## Classification Threshold Optimization

Evaluate alternative classification thresholds to understand the trade-off between:

- False positives.
- False negatives.
- Recall.
- Precision.
- Operational intervention volume.

## Regression Improvement

Investigate approaches to improve downtime-duration estimates, particularly for long-duration events and extreme observations.

## Historical Feature Validation

Further validate that historical supplier, plant, material, and defect features use only information available before the prediction event.

## Model Monitoring

If the models are redeployed, monitor:

- Model performance.
- Feature distributions.
- Prediction distributions.
- Data drift.
- Model drift.

## Operational Reporting

Develop a documented offline scoring workflow that generates predictions for new manufacturing records and integrates those outputs into Power BI.

## Reproducibility

Continue validating that the local CSV and downloaded AutoML model packages support the intended local analysis and inference workflow without requiring the original Azure resources.

---

# Project Status

| Workstream | Status |
|---|---|
| Original Azure SQL data preparation | Completed in original environment |
| SQL feature engineering | Completed in original environment |
| Local CSV reproducibility path | Implemented in notebook |
| Exploratory data analysis | Completed |
| Data validation | Completed |
| Classification preprocessing | Completed |
| Regression preprocessing | Completed |
| Manual model development | Completed |
| Cross-validation and hyperparameter tuning | Completed |
| Azure ML AutoML experiments | Completed |
| VotingEnsemble model selection | Completed |
| Held-out prediction generation | Completed |
| Held-out model evaluation | Completed |
| Permutation feature importance | Completed |
| SHAP analysis | Completed |
| Local MLflow model inference | Completed |
| Classification endpoint deployment | Completed, then deleted |
| Regression endpoint deployment | Completed, then deleted |
| Classification endpoint testing | Completed |
| Regression endpoint testing | Completed |
| Endpoint cleanup verification | Completed |
| Offline inference using downloaded AutoML models | Implemented and validated in notebook |
| Power BI analytics | Completed |
| Automated live endpoint-to-Power BI integration | Not implemented |
| Azure resource retirement | Completed |

## Final Summary

The Supplier Risk Modeling project demonstrates a predictive analytics workflow using manufacturing and supplier-quality data.

The project includes SQL-based data preparation, Python machine learning, manual model benchmarking, Azure ML AutoML, model evaluation, and explainability.

Azure ML selected VotingEnsemble candidates for both classification and regression. Both models were deployed through managed online endpoints, tested successfully at the inference-interface level, and subsequently deleted after evidence capture.

The final held-out classification results achieved 91.44% accuracy and approximately 0.97 ROC-AUC. The regression model achieved an R² of 0.35 and an MAE of 50.30 minutes.

The retained local MLflow model packages and reproducibility dataset provide a path for continued offline analysis without requiring active managed online endpoints.

The project therefore documents both the historical cloud deployment workflow and the local reproducibility approach for continued portfolio use.


## Project Visuals

### 1. SQL Data Validation and Feature Engineering

SQL Server was used to validate and clean the manufacturing data, investigate duplicate records, engineer features, and prepare the consolidated machine-learning dataset.

**Data validation and cleaning**

![SQL Data Validation](images/Sql/04_data_cleaning/phase_4a_data_validation_and_cleaning/06b_row_count_validation_metrics_vs_metrics_clean.png)

**Engineered feature dataset**

![Engineered Feature Dataset](images/Sql/06_feature_engineering/feature_preview.png)

### 2. Exploratory Data Analysis

Exploratory data analysis examined numerical relationships and manufacturing downtime patterns.

**Correlation analysis**

![Correlation Matrix](images/graphs/eda/correlation_matrix.png)

**Downtime distribution**

![Downtime Duration Distribution](images/graphs/eda/downtime_duration_distribution.png)

### 3. Classification Model Evaluation

The classification model was evaluated using a confusion matrix and permutation feature importance.

**Confusion matrix**

![Classification Confusion Matrix](images/graphs/classification/final_confusion_matrix.png)

**Permutation feature importance**

![Classification Permutation Importance](images/graphs/classification/classification_permutation_importance.png)

### 4. Regression Model Evaluation

The regression model was evaluated by comparing actual and predicted downtime values and examining residual patterns.

**Actual vs. predicted downtime**

![Regression Actual vs Predicted](images/graphs/regression/final_actual_vs_predicted.png)

**Residual analysis**

![Regression Residual Analysis](images/graphs/regression/final_residual_analysis.png)

### 5. Model Explainability with SHAP

SHAP summary plots were used to examine feature contributions to classification and regression predictions.

**Classification SHAP summary**

![Classification SHAP Summary](images/graphs/shap/automl_classification_shap_summary.png)

**Regression SHAP summary**

![Regression SHAP Summary](images/graphs/shap/automl_regression_shap_summary.png)

### 6. Azure Machine Learning AutoML

Azure Machine Learning AutoML was used to train and compare multiple models. VotingEnsemble was selected for both classification and regression.

**Classification VotingEnsemble**

![Azure ML Classification Voting Ensemble](images/azure_ml/auto_ml/classification/automl_classification_voting_ensemble.png)

**Regression VotingEnsemble**

![Azure ML Regression Voting Ensemble](images/azure_ml/auto_ml/Regression/automl_regression_voting_ensemble.png)

### 7. Azure Machine Learning Deployment and Inference

The selected classification and regression models were deployed to Azure ML managed online endpoints and tested through inference requests. Deployment status and traffic configuration were verified. The endpoints and deployments were subsequently deleted to avoid ongoing costs.

**Classification endpoint deployment**

![Azure ML Classification Endpoint Deployment](images/azure_ml/models_deployment/classification/endpoint_and_deployment_1.png)

**Classification inference test**

![Azure ML Classification Inference Test](images/azure_ml/models_deployment/classification/Endpoint%20Inference%20Test%20%E2%80%93%20Solozap%20Supplier_1.png)


**Regression endpoint deployment**

![Azure ML Regression Endpoint Deployment](images/azure_ml/models_deployment/regression/endpoint_and_deployment_1.png)

**Regression inference test**

![Azure ML Regression Inference Test](images/azure_ml/models_deployment/regression/Endpoint_Inference_Test_1.png)

### 8. Power BI Dashboard

The Power BI dashboard presents manufacturing supplier quality, downtime, and operational risk insights through interactive visualizations.

![Manufacturing Supplier Quality Analytics Dashboard](images/power_bi/Manufacturing%20Supplier%20Quality%20Analytics%20Dashboard%20demo.gif)