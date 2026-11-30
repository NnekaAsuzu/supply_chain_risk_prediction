# Model Card

## 1. Model Overview

The Supplier Risk Modeling project contains two complementary machine learning models developed to investigate manufacturing downtime risk and duration.

| Model | Prediction Objective | Selected Model Candidate |
|---|---|---|
| Classification | Predict whether a production event will result in downtime | Azure ML AutoML VotingEnsemble |
| Regression | Estimate downtime duration for events with recorded downtime | Azure ML AutoML VotingEnsemble |

The classification model predicts the likelihood of downtime occurrence, while the regression model estimates the duration of downtime when it occurs.

The two models address separate prediction problems and are developed and evaluated independently.

The classification model represents the primary business use case because identifying potentially high-risk production events can support earlier investigation and operational review.

## 2. Intended Use

The models are intended to support manufacturing and supplier-quality decision-making.

Potential uses include:

- Identifying potentially high-risk production events
- Prioritizing supplier investigations
- Identifying plants associated with historical downtime
- Investigating defect patterns associated with production disruption
- Supporting proactive quality monitoring
- Providing risk-based operational review
- Estimating potential downtime duration for qualifying production events

The models are intended as **decision-support tools**, not autonomous production decision-makers.

Predictions should be interpreted alongside historical performance, operational context, and professional judgment.

## 3. Classification Model

### Business Question

> Will this production event result in downtime?

### Target Variable

```text
Has_Downtime

0 = No downtime
1 = Downtime occurred
````

The classification task uses the full classification population, including production events with and without downtime.

### Selected Model Candidate

Azure ML AutoML VotingEnsemble

The classification model produces:

- Predicted downtime-risk class
- Predicted probability of downtime

The probability represents the model's estimated likelihood of downtime, not a guarantee that downtime will occur.

## 4. Classification Performance

The Azure ML AutoML classification VotingEnsemble achieved the following development-stage validation results:

| Metric          | Validation Result |
| --------------- | ----------------- |
| AUC Weighted    | 0.966837          |
| Accuracy        | 0.913254          |
| F1 Macro        | 0.905603          |
| F1 Micro        | 0.913254          |
| F1 Weighted     | 0.912997          |
| Precision Macro | 0.908437          |
| Recall Macro    | 0.903309          |
| AUC Macro       | 0.966837          |
| AUC Micro       | 0.969400          |

These results indicate strong classification performance during AutoML validation.

The AutoML metrics use macro, micro, and weighted averaging conventions. They should not be directly equated with the positive-class precision, recall, F1-score, or ROC-AUC reported for manually developed models.

The validation results contributed to model selection. They are not held-out test results and should not be presented as final estimates of generalization performance.

## 5. Regression Model

### Business Question

> How long will the downtime last?

### Target Variable

```
DowntimeMin
```

The regression task uses records with positive downtime duration:

```
DowntimeMin > 0
```

This makes the regression task conditional on downtime having occurred. It does not estimate duration for every production event.

### Selected Model Candidate

Azure ML AutoML VotingEnsemble

The regression model produces:

\- Estimated downtime duration in minutes

The estimated duration is a model prediction, not a guaranteed operational outcome.

## 6. Regression Performance

The Azure ML AutoML regression VotingEnsemble achieved the following development-stage validation results:

| Metric                  | Validation Result |
| ----------------------- | ----------------- |
| R²                      | 0.283270          |
| Explained Variance      | 0.284560          |
| MAE                     | 45.419000         |
| MAPE                    | 164.520000        |
| Median Absolute Error   | 23.484000         |
| Normalized MAE          | 0.045511          |
| Normalized Median Absolute Error | 0.023531 |
| Normalized RMSE         | 0.093922          |
| Normalized RMSLE        | 0.152840          |
| RMSE                    | 93.734000         |
| RMSLE                   | 0.949870          |
| Spearman Correlation    | 0.465330          |

These results indicate that the selected regression candidate explains approximately 28.3% of the variation in downtime duration.

The AutoML metrics provide complementary measures of prediction error, explained variance, and correlation between predicted and actual downtime duration. The MAE and RMSE measure prediction error in minutes, while the Spearman Correlation measures the strength of the relationship between predicted and actual rankings.

The MAPE of 164.520% indicates substantial relative prediction error and should be interpreted cautiously, particularly for records with small actual downtime durations.

The validation results contributed to model selection. They are not held-out test results and should not be presented as final estimates of generalization performance.

## 7. Model Selection

The project evaluated multiple model families through manual model development, cross-validation, hyperparameter tuning, and Azure ML AutoML benchmarking.

### Classification Candidates

- Logistic Regression
- Random Forest
- XGBoost
- LightGBM
- Azure ML AutoML VotingEnsemble

### Regression Candidates

- Linear Regression
- Random Forest
- XGBoost
- LightGBM
- Azure ML AutoML VotingEnsemble

Random Forest was identified as the strongest manually developed candidate for both classification and regression during cross-validation.

Hyperparameter tuning was subsequently performed on the Random Forest candidates.

Azure ML AutoML independently evaluated classification and regression algorithms and selected VotingEnsemble candidates for both tasks.

The AutoML VotingEnsemble candidates were selected for final held-out test evaluation based on development-stage evaluation evidence.

The selection process distinguishes manual model performance from AutoML performance because their evaluation metrics and scoring conventions are not necessarily identical.

## 8. Explainability

Model interpretation was performed using feature importance and SHAP analysis during manual model development.

The analysis is intended to investigate questions such as:

> Which features contribute to the model's predictions?

Relevant factors include:

- Historical supplier behaviour
- Historical plant behaviour
- Historical material patterns
- Historical defect patterns
- Defect quantity
- Manufacturing characteristics

SHAP analysis provides information about the contribution and direction of individual feature values to predictions for the models on which the analysis was performed.

Feature importance and SHAP results should not automatically be attributed to the selected AutoML VotingEnsemble models unless ensemble-specific interpretation has been performed.

SHAP values describe model behaviour and feature contributions. They do not establish causation or prove that a particular operational factor caused downtime.

## 9. Model Inputs

The models use features derived from the machine-learning-ready SQL view:

```
dbo.vw_ML_Features
```

The local reproducibility copy is:

```
data/supplier_quality_ml_features.csv
```

The engineered features include:

- Historical plant failure rate
- Historical plant event count
- Historical vendor failure rate
- Historical vendor event count
- Historical material failure rate
- Historical defect failure rate
- Production quarter
- Extreme-defect indicator
- Other relevant manufacturing, supplier, plant, material, and defect characteristics

The classification target is:

```
Has_Downtime
```

The regression target is:

```
DowntimeMin
```

A detailed description of the dataset fields and engineered variables is provided in:

```
docs/data_dictionary.md
```

## 10. Model Scoring and Deployment Status

Azure Machine Learning AutoML was used for model development, candidate selection, and evaluation.

Online endpoints were created and tested for the classification and regression model candidates. These tests demonstrated the ability to submit inputs and receive model predictions.

The online endpoints and their deployments were subsequently deleted. Therefore, the project does not currently have active online scoring endpoints.

At the conclusion of the project, the Azure Machine Learning workspace and associated cloud resources will also be deleted as part of project cleanup.

The project supports an offline scoring approach, provided that the selected model artifacts, preprocessing requirements, and feature schema are retained separately.

For Power BI integration, model predictions can be generated through a separate scoring process, saved to structured CSV files or database tables, and then loaded into Power BI.

This approach allows the reporting layer to present model-generated predictions without requiring continuously running online endpoints.


## 11. Limitations

The models have several important limitations:

- The analysis is based on historical manufacturing data.
- External operational factors are not included unless represented in the available dataset.
- Performance depends on the quality and availability of historical supplier and manufacturing information.
- Downtime duration is substantially harder to predict than downtime occurrence.
- Historical risk features depend on the assumption that previous production events provide useful information about future events.
- Model performance may vary across plants, suppliers, materials, and defect categories.
- Classification probabilities should not be interpreted as certainty.
- Regression estimates should not be interpreted as guaranteed downtime durations.
- Operational alert thresholds should be determined using business costs and risk tolerance.
- Additional validation with future production data would be required before relying on the models for high-impact operational decisions.

## 12. Risk of Data Leakage

Historical risk features are designed to use information from previous production events rather than allowing the current event to contribute to its own historical risk indicators.

The SQL feature engineering uses a preceding-row window frame:

```
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
```

This excludes the current row from the preceding-row calculation.

However, this window frame alone does not establish that every feature would have been available at the intended prediction time.

Additional checks are required to confirm chronological ordering, handling of timestamp ties, and the actual availability of input variables when a prediction would be made.

Further temporal validation remains an important improvement.

## 13. Recommended Future Validation

Future versions should include the following improvements.

### Temporal Validation

Use time-based training and testing splits to better simulate predictions on future production events.

This would help assess whether model performance remains reliable when applied to production records occurring after the training period.

### Classification Threshold Optimization

Evaluate different classification probability thresholds based on:

- False negatives
- False positives
- Recall
- Precision
- Operational intervention volume
- Business cost

The classification threshold should reflect the operational consequences of missed downtime events and unnecessary interventions.

### Conditional Duration Modeling

A future architecture could separate downtime occurrence from downtime duration:

```
Production Event
       |
       v
Downtime Risk Classifier
       |
   +---+---+
   |       |
   No      Yes
   |       |
   v       v
 0 min   Duration Model
           |
           v
    Estimated Minutes
```

This approach first determines whether downtime is likely and then estimates its duration for events classified as potentially resulting in downtime.

### Model Monitoring

Future operational use should include monitoring of:

- Prediction performance
- Feature distributions
- Data quality
- Model drift
- Changes in supplier and plant behaviour

## 14. Non-Intended Use

The models should not be used as:

- An autonomous production-control system
- A replacement for manufacturing or quality professionals
- A sole basis for high-impact operational decisions
- A substitute for investigating underlying quality problems
- A guarantee of future downtime occurrence or duration

Predictions should be interpreted alongside operational context and professional judgment.

## 15. Summary

The Supplier Risk Modeling project develops two complementary machine learning solutions for manufacturing downtime analysis.

The classification model predicts whether a production event will result in downtime, while the regression model estimates downtime duration for events with positive recorded downtime.

Random Forest was identified as the strongest manually developed candidate for both prediction tasks during cross-validation. Azure ML AutoML subsequently selected VotingEnsemble candidates for classification and regression, which were chosen for final held-out test evaluation based on development-stage evidence.

The classification model represents the primary business use case because identifying potentially high-risk production events can support earlier investigation and operational review. The regression model provides complementary information about potential downtime duration, although its validation performance indicates limitations in explaining duration variability.

The project also incorporates historical feature engineering, model interpretation, held-out evaluation, historical endpoint testing, and Power BI analytics.

Although the online endpoints were tested and subsequently deleted, the project retains an offline scoring approach for generating model predictions and integrating them into the Power BI reporting layer.

The models are intended to support evidence-based manufacturing and supplier-quality analysis, not to replace operational expertise or automate production decisions.
