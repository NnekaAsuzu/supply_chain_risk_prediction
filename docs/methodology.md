# Methodology

## 1. Overview

The Supplier Risk Modeling project applies data validation, SQL-based
feature engineering, exploratory analysis, and machine learning to
identify manufacturing downtime risk and estimate downtime duration.

The project uses two complementary prediction tasks:

-   **Classification:** Predict whether a manufacturing record has
    downtime using `Has_Downtime`.
-   **Regression:** Estimate downtime duration in minutes using
    `DowntimeMin`, restricted to observations where `DowntimeMin > 0`.

The workflow combines Azure SQL Database, Python, scikit-learn, Azure
Machine Learning AutoML, and Power BI. Manual machine learning models
are compared with automated model candidates before the held-out test
datasets are used for evaluation.

### 1.1 Workflow

``` text
Operational and Supplier Quality Data
                |
                v
      SQL Data Validation
                |
                v
      Data Cleaning and EDA
                |
                v
     SQL Feature Engineering
                |
                v
       ML Feature Dataset
                |
                v
   Train/Test Split and Preprocessing
                |
                v
      Baseline and Advanced Models
                |
                v
     Cross-Validation (Section 11)
                |
                v
  Random Forest Hyperparameter Tuning
                |
                v
      Azure ML AutoML Benchmarking
                |
                v
    Development-Stage Candidate Review
                |
                v
       Held-Out Test Evaluation
                |
                v
  Interpretation, Error Analysis and
       Power BI Reporting
```

## 2. Source Data and Data Validation

The project uses manufacturing quality and operational records
containing supplier, plant, material, defect, and downtime information.

Data validation is performed before feature engineering and model
development. The SQL workflow checks record counts, duplicate records,
missing values, invalid numeric values, and consistency between the
source data and cleaned data.

The SQL source table `Metrics` contains 6,145 records. The cleaned
table, `Metrics_Clean`, contains 5,952 records.

Duplicate handling and data-quality checks help establish a consistent
analytical dataset. Record-count differences are documented so that data
preparation can be traced and reviewed.

Validation includes:

-   Checking record counts before and after cleaning.
-   Identifying and removing duplicate records according to the cleaning
    logic.
-   Checking missing values in relevant fields.
-   Reviewing numeric fields for invalid or unexpected values.
-   Verifying the availability of fields required for feature
    engineering and prediction.

Data cleaning is kept separate from model evaluation. The held-out test
datasets are reserved for the evaluation stage rather than used during
model development.

## 3. SQL Feature Engineering

SQL is used to prepare the cleaned analytical dataset and construct
features for machine learning.

The view `dbo.vw_ML_Features` provides the feature dataset used by the
modelling workflow. The features represent manufacturing conditions and
historical quality patterns associated with downtime.

Feature engineering includes preparing the prediction targets,
organizing categorical and numeric variables, and calculating historical
risk indicators.

The resulting feature dataset is exported for use in Python and Azure
Machine Learning. The notebook's current file paths and asset versions
should be treated as the source of truth for reproducing the exact
dataset used in a particular run.

## 4. Historical Risk Features

Historical features are used to summarize earlier quality events at
different operational levels, including plant, vendor, material, and
defect type.

The documented feature set includes:

-   `Historical_Plant_Failure_Rate`
-   `Historical_Plant_Event_Count`
-   `Historical_Vendor_Failure_Rate`
-   `Historical_Vendor_Event_Count`
-   `Historical_Material_Failure_Rate`
-   `Historical_Defect_Failure_Rate`

The SQL window logic uses a frame equivalent to:

``` sql
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
```

This excludes the current row from the corresponding window calculation.
However, excluding the current row alone does not guarantee that every
historical feature was available before the event being predicted.
Chronological ordering, ties, and actual data availability must also be
checked to rule out temporal leakage.

For a real deployment, each feature should be available at the intended
prediction time.

## 5. Prediction Tasks

### 5.1 Downtime Classification

The classification target is `Has_Downtime`, representing whether
downtime occurred.

The model learns patterns in the available manufacturing and quality
features to distinguish records with downtime from records without
downtime.

The primary classification evaluation measures are:

-   **F1 Score:** Balances precision and recall for the positive class.
-   **ROC-AUC:** Measures the model's ability to rank positive cases
    above negative cases.

Accuracy, precision, and recall are also reported to provide additional
context about classification performance.

### 5.2 Downtime Duration Regression

The regression target is `DowntimeMin`.

The regression task is restricted to observations where
`DowntimeMin > 0`. This focuses the model on estimating the duration of
downtime when downtime occurs.

Regression performance is evaluated using:

-   **R²:** The primary regression selection metric.
-   **MAE:** Mean absolute prediction error, measured in minutes.
-   **RMSE:** Root mean squared error, measured in minutes.

MAE and RMSE complement R² by expressing prediction error in the
original unit of downtime duration.

The classification and regression models are developed and assessed
independently because they solve different prediction problems.

## 6. Train/Test Split and Preprocessing

Separate classification and regression datasets are prepared for model
development and evaluation.

The classification split uses stratification to preserve the
target-class distribution across the training and test datasets. The
regression split is performed separately and is not stratified.

The held-out test datasets are kept separate from training,
cross-validation, hyperparameter tuning, and AutoML model development.

Preprocessing is incorporated into cross-validation pipelines. This
ensures that each validation fold learns preprocessing parameters from
its own training portion rather than from the corresponding validation
portion.

Depending on the feature type and model requirements, preprocessing
addresses categorical and numeric inputs. The exact transformations are
defined by the executed notebook code.

The held-out datasets are retained for the later evaluation stage.

## 7. Baseline and Advanced Model Development

The project develops and compares manually specified baseline and
advanced machine learning candidates.

### 7.1 Classification Candidates

The manual classification experiments include:

-   Logistic Regression
-   Random Forest Classifier
-   XGBoost Classifier
-   LightGBM Classifier

These experiments provide a comparison of linear and tree-based
approaches to downtime classification.

### 7.2 Regression Candidates

The manual regression experiments include:

-   Linear Regression
-   Random Forest Regressor
-   XGBoost Regressor
-   LightGBM Regressor

These candidates are evaluated for their ability to estimate positive
downtime duration.

LightGBM is documented here only as one of the earlier manually
developed candidates. It is not assumed to be the selected or final
model.

## 8. Cross-Validation and Manual Candidate Comparison

Section 11 compares the manually developed models using cross-validation
on the training data.

Preprocessing is performed inside the cross-validation pipelines to
prevent information from a validation fold from influencing the
preprocessing learned by its training fold.

For classification, the comparison reports Accuracy, Precision, Recall,
F1 Score, and ROC-AUC. F1 Score and ROC-AUC are the primary
classification selection criteria.

For regression, the comparison reports R², MAE, and RMSE, with R²
serving as the primary selection metric.

The cross-validation results identified Random Forest as the strongest
manually developed candidate for both prediction tasks. These results
determine which manual candidates proceed to hyperparameter tuning.

Cross-validation scores are development-stage results, not held-out test
results.

## 9. Random Forest Hyperparameter Tuning

Section 12 tunes the Random Forest classification and regression
candidates identified through Section 11.

Hyperparameter search is conducted using cross-validation on the
training data only. The held-out classification and regression test
datasets are not used during the search.

### 9.1 Classification Tuning

The classification Random Forest is tuned using `RandomizedSearchCV` and
five-fold stratified cross-validation.

F1 Score is the optimization metric because it balances precision and
recall when identifying downtime events. ROC-AUC is also evaluated as
additional development-stage selection evidence for the selected tuned
configuration.

The tuned configuration is compared with the original Random Forest
using cross-validation results.

The recorded results indicate that tuning produced only a negligible
improvement in cross-validated F1 Score, while the selected tuned
configuration had a lower cross-validated ROC-AUC than the original
model. Therefore, tuning does not automatically establish the tuned
classifier as the stronger candidate across all criteria.

### 9.2 Regression Tuning

The regression Random Forest is tuned using cross-validation on the
regression training data.

R² is the optimization metric, consistent with the primary regression
selection criterion established in Section 11. MAE and RMSE are retained
as supporting measures.

The recorded cross-validation results show an improvement in R² for the
tuned Random Forest compared with the original Random Forest. This
improvement is development-stage evidence and does not, by itself,
establish the final model.

The original and tuned Random Forest models are carried forward for
comparison with the corresponding AutoML candidates.

## 10. Azure Machine Learning AutoML

Section 13 uses Azure Machine Learning AutoML to generate automated
benchmark candidates for the classification and regression tasks.

The AutoML experiments use versioned Azure Machine Learning data assets.
The held-out test datasets remain separate from the AutoML training
assets.

### 10.1 Classification AutoML

The classification experiment predicts `Has_Downtime` using the
classification training population.

The AutoML optimization metric is `AUC_weighted`. The completed
experiment selected a VotingEnsemble within its own model search and
validation process.

The recorded development-stage validation results include:

  Metric              Validation result
  ----------------- -------------------
  Accuracy                     0.913254
  F1 Macro                     0.905603
  F1 Micro                     0.913254
  F1 Weighted                  0.912997
  Precision Macro              0.908437
  Recall Macro                 0.903309
  AUC Macro                    0.966837
  AUC Micro                    0.969400
  AUC Weighted                 0.966837

These values describe AutoML validation performance, not held-out test
performance.

AutoML's macro and weighted metrics do not have the same definitions as
the positive-class F1 Score and ROC-AUC used for the manually developed
models. The comparison therefore retains each metric's definition rather
than treating the values as perfectly interchangeable.

### 10.2 Regression AutoML

The regression experiment predicts `DowntimeMin` using only training
observations where `DowntimeMin > 0`.

The AutoML optimization metric is `r2_score`, displayed by Azure Machine
Learning as R2 score. MAE and RMSE provide additional information about
the prediction error.

The completed experiment records a VotingEnsemble as its best candidate
within the AutoML search process, with a previously recorded validation
R² of approximately 0.283. The precise regression validation values
should be taken from the latest completed and re'n tained AutoML run.

AutoML validation metrics are development-stage results and are not
substitutes for the held-out test evaluation.

## 11. Development-Stage Candidate Comparison

The original Random Forest, tuned Random Forest, and AutoML
VotingEnsemble are compared before held-out test evaluation.

The comparison is conducted separately for classification and
regression.

For classification, the review considers F1 Score and ROC-AUC for the
manual candidates and the corresponding macro or weighted metrics
reported by AutoML. Because the metric definitions differ, the values
are interpreted with that limitation in mind.

For regression, R² is the primary comparison metric, with MAE and RMSE
as supporting measures.

The development-stage comparison is used to determine which candidate
proceeds to held-out evaluation. AutoML selecting a VotingEnsemble
within its own experiment does not, by itself, prove that the
VotingEnsemble is superior to every manually developed model.

The final candidate for each prediction task must follow the actual
selection logic and results recorded in the latest executed Section 13.
Classification and regression may select different models.

## 12. Held-Out Test Evaluation

Section 14 evaluates the selected candidates using their corresponding
held-out test datasets after model development and candidate selection
have been completed.

The test datasets are not used for fitting, hyperparameter tuning,
AutoML search, or development-stage candidate selection.

The evaluation is performed separately for classification and
regression.

### 12.1 Classification Evaluation

The classification evaluation reports:

-   Accuracy
-   Precision
-   Recall
-   F1 Score
-   ROC-AUC
-   Confusion matrix

F1 Score and ROC-AUC are the primary classification criteria, with
accuracy, precision, and recall providing additional context.

The confusion matrix shows the distribution of true positives, false
positives, true negatives, and false negatives. This helps assess the
practical consequences of missed downtime events and false alarms.

### 12.2 Regression Evaluation

The regression evaluation reports:

-   R²
-   MAE in minutes
-   RMSE in minutes

R² is the primary regression selection metric. MAE and RMSE describe the
magnitude of prediction errors and help identify whether large errors
may be a concern.

Regression metrics are calculated on the held-out positive-downtime
observations.

### 12.3 Interpretation of Test Results

The test results represent the performance of the candidates evaluated
on the held-out data. If the held-out results are subsequently used to
choose between candidates, that dataset becomes part of the
model-selection process and should not be described as a completely
independent, unbiased final evaluation.

For a strict final performance estimate, model selection should be
completed without reference to the test results, or an additional
independent test dataset should be retained.

Exact final model names and held-out metrics should be reported from the
latest executed Section 14 results rather than copied from older
notebook versions.

## 13. Model Interpretation and Explainability

Model interpretation is used to investigate which features contribute to
predictions and to help explain patterns in the manufacturing quality
data.

The project includes feature-importance analysis and SHAP-based
interpretation where supported by the fitted model and its artifact
structure.

The recorded manual-model analysis identified `DefectTypeName` as an
important classification feature and `DefectQty` as an important
regression feature. Other features examined include `PlantLocation`,
`MaterialTypeName`, and `VendorName`.

These findings should be attributed to the particular model and analysis
that produced them. They should not automatically be presented as
explanations of an AutoML VotingEnsemble unless that ensemble's own
interpretation procedure has been executed and verified.

Feature importance and SHAP values describe model behaviour and feature
contributions under the chosen method. They do not establish that a
feature causes downtime.

Categorical variables encoded as integers must also be interpreted
carefully because the numerical codes do not necessarily represent a
meaningful order.



## 14. Power BI Analytics

Power BI is used to analyze manufacturing quality performance through descriptive,
diagnostic, and predictive reporting. The report examines defect frequency, defect severity,
supplier quality, plant performance, and the operational impact of production downtime,
extending the analysis to machine learning predictions and decision-support insights.

The completed Power BI report consists of six analytical pages:

- **Executive Overview:** Summarizes manufacturing quality performance through key indicators, including total defect records, total defect quantity, total downtime minutes, downtime events, downtime rate, and average downtime. Trend and category visuals provide an overview of quality issues and their operational impact.

- **Supplier Quality Analysis:** Evaluates supplier performance using defect quantity, downtime minutes, downtime rate, and average downtime. Vendor comparisons and category breakdowns help identify suppliers associated with frequent quality issues or greater production disruption.

- **Plant Performance Analysis:** Compares manufacturing locations based on defect quantity, downtime, and downtime rates. Plant-level visuals, including a performance matrix and geographic map, support the identification of locations requiring further operational review. Project-defined downtime-rate bands distinguish lower, moderate, and higher levels of reported downtime.

- **Downtime and Defect Analysis:** Examines downtime event distributions and the relationships between defect quantity, material types, defect categories, and production downtime. Reporting Period, Material Type, Defect Type, and Category slicers allow users to filter the analysis. Visuals include a downtime event distribution histogram, defect impact scatter chart, top 10 material-defect analysis, top 10 defect types by downtime, and operational trends comparing defect quantity with downtime minutes over time.

- **Feature Engineering Insights:** Presents the historical indicators and engineered variables prepared for machine learning. Reporting Period, Plant, Supplier, and Material Type slicers allow users to examine historical risk indicators across different production scenarios. Visuals include historical plant, supplier, material, and defect failure-rate comparisons, along with an engineered feature summary table containing historical event counts, production quarter, extreme-defect indicators, and the classification and regression target variables.

- **Machine Learning Predictions and Recommendations:** Presents predictive analytics and decision-support insights derived from the machine learning workflow. The page brings together downtime risk classifications, prediction probabilities, estimated downtime durations, key findings, and business recommendations to help identify potentially higher-risk production events, plants, and suppliers for further investigation and operational review.

The six pages provide an integrated reporting framework that progresses from historical performance analysis and identification of quality issues to engineered predictive indicators and machine learning decision support.

Observed historical measures, model evaluation results, and model predictions are distinguished to ensure that results are interpreted according to their purpose. Project-defined risk indicators and business recommendations support further investigation and should not be interpreted as proof of causation or as automated operational instructions.



## 15. Azure Machine Learning Endpoint Testing and Cleanup

The project includes endpoint testing for the AutoML classification and
regression candidates.

The recorded tests include classification examples returning predicted
classes and probabilities, and a regression example returning an
estimated downtime duration.

The endpoints were subsequently deleted, and their absence was checked.
This represents completed endpoint testing followed by cleanup, not a
currently running prediction service.

The endpoint tests demonstrate that the deployed artifacts could be
invoked during the test period. They do not establish ongoing production
availability, production monitoring, or a continuously operating
prediction service.

Any future deployment should use the actual selected model artifacts and
a verified inference configuration. The deployment process should not
assume that an earlier manually trained model and an AutoML
VotingEnsemble share the same packaging or inference interface.

## 16. Methodological Limitations

The results should be interpreted in light of the following limitations.

### 16.1 Historical Feature Availability

Excluding the current row from a SQL window calculation does not alone
guarantee that all historical features were available before the
prediction event. Feature timestamps, event ordering, and operational
availability require verification.

### 16.2 Potential Target Leakage

Features such as `DefectQty` or `IsExtremeDefect` may be recorded during
or after inspection or an event. Their suitability depends on whether
they would be available at the intended prediction time.

### 16.3 Regression Performance

Downtime duration can be difficult to predict precisely because
manufacturing events may vary substantially. R² should be interpreted
alongside MAE and RMSE rather than in isolation.

### 16.4 Differences Between Model Evaluation Procedures

Manual cross-validation and AutoML validation may use different folds,
metric aggregation methods, search procedures, and preprocessing
configurations. Development-stage scores are therefore useful for
comparison but are not always directly equivalent.

### 16.5 Generalization to Future Events

A random train/test split evaluates performance on held-out observations
from the available dataset. It does not necessarily measure how well the
model will generalize to future periods, new suppliers, or previously
unseen plants.

### 16.6 Deployment Status

Historical endpoint tests do not imply that a service remains deployed.
Production use would require renewed deployment verification, access
controls, monitoring, and operational testing.

## 17. Future Methodological Improvements

Potential improvements include:

-   Evaluating a chronological split to measure performance on future
    manufacturing events.
-   Verifying that all predictive features are available at the intended
    decision time.
-   Reviewing false positives and false negatives to understand
    operational trade-offs.
-   Examining regression residuals and the frequency of large duration
    errors.
-   Assessing model performance across plants, vendors, materials, and
    defect categories.
-   Monitoring prediction quality and feature distributions if the model
    is deployed.
-   Retaining a separate final test dataset if an additional round of
    model selection is required.
-   Documenting the exact selected model, AutoML job, artifact version,
    metric definitions, and test results for reproducibility.



## 18. Conclusion

The Supplier Risk Modeling project combines SQL-based data preparation,
historical feature engineering, manual machine learning, Azure Machine Learning AutoML,
held-out evaluation, model interpretation, and Power BI analytics to investigate manufacturing downtime risk
and duration.

Random Forest was identified as the strongest manually developed candidate for both prediction tasks during 
cross-validation and was subsequently tuned. The original and tuned Random Forest candidates were then compared
with Azure ML AutoML VotingEnsemble candidates using development-stage evaluation results.

The project evaluates classification and regression independently, recognizing that identifying downtime events
and estimating downtime duration are distinct prediction problems. The methodology also distinguishes cross-validation,
AutoML validation, held-out test evaluation, and historical endpoint testing to ensure that results are interpreted according
to the stage at which they were produced.

Power BI complements the modelling workflow through descriptive and diagnostic analytics and can provide predictive decision support
where machine learning outputs have been integrated into the reporting layer.