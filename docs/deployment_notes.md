
# Azure Machine Learning Deployment Notes

## 1. Overview

Azure Machine Learning (Azure ML) was used in the Supplier Risk Modeling project for automated model development, model management, model registration, and managed online deployment.

The project includes two complementary machine-learning workflows:

- **Classification:** Predicts whether a manufacturing event will experience downtime.
- **Regression:** Estimates downtime duration in minutes for manufacturing events with positive recorded downtime.

Azure ML AutoML selected VotingEnsemble candidates for both classification and regression.

Both selected models were deployed through Azure Machine Learning Studio using managed real-time endpoints. The endpoints were tested, their successful operation was verified, and both were subsequently deleted to avoid ongoing online compute charges.

The project retains a local inference approach using downloaded AutoML MLflow model packages. This allows model predictions and held-out evaluation to continue without maintaining active online endpoints.

## 2. Selected AutoML Models

The selected models originated from two completed Azure ML AutoML experiments.

| Model | AutoML job | Selected candidate | Displayed AutoML score |
|---|---|---|---:|
| Classification | `loving_sheep_rb808gdnts` | VotingEnsemble | 0.96684 |
| Regression | `cool_office_zhhy5sqmmp` | VotingEnsemble | 0.28327 |

The scores above are the displayed AutoML development results used during model selection.

They should not be confused with the final held-out test metrics reported in Section 14 of the notebook.

The AutoML experiments were conducted separately for classification and regression. Each selected VotingEnsemble model was subsequently evaluated using its corresponding held-out test dataset.

## 3. Prediction Objectives

### Classification

The classification model predicts whether a manufacturing event is associated with downtime.

Target variable:

```text
Has_Downtime

0 = No downtime
1 = Downtime occurred
```

The classification model supports:

- Downtime-risk classification.
- Estimation of the probability associated with the predicted class.
- Identification of manufacturing events that may require further investigation.

### Regression

The regression model estimates downtime duration in minutes.

Target variable:

```text
DowntimeMin
```

The regression dataset contains only observations satisfying:

```text
DowntimeMin > 0
```

The estimated duration is therefore conditional on downtime occurring.

The classification and regression models address separate prediction objectives and were deployed independently.

## 4. Azure ML Workspace

The notebook documents the following Azure ML configuration:

| Setting | Configuration |
|---|---|
| Workspace | `SupplierQualityML` |
| Resource group | `SupplierQuality_RG` |
| Region | Canada Central |
| SDK | Azure Machine Learning SDK v2 |
| Client | `MLClient` |
| Authentication | `InteractiveBrowserCredential` |

Azure ML configuration values are read from environment variables.

The notebook initializes the Azure ML client independently of the selected data source. If Azure ML authentication, the SDK, or workspace access is unavailable, local data preparation and modeling can continue.

The notebook uses the existing `ml_client` object for subsequent Azure ML operations.

Credentials and sensitive configuration values must not be committed to the GitHub repository.

## 5. Model Registration and Model Assets

The notebook records the following registered model assets:

| Model | Model asset ID | Version |
|---|---|---:|
| Classification | `lovingsheeprb8018` | 1 |
| Regression | `coolofficezhhy518` | 1 |

These model assets correspond to the selected AutoML VotingEnsemble candidates.

The selected models were subsequently downloaded as MLflow model packages for local held-out inference.

The local model package directories are:

```text
models/
└── automl_voting_ensembles/
    ├── classification/
    │   └── artifacts/
    │       └── outputs/
    │           └── mlflow-model/
    │
    └── regression/
        └── artifacts/
            └── outputs/
                └── mlflow-model/
```

The downloaded AutoML MLflow packages are distinct from the manually developed LightGBM and Random Forest models.

Model assets, completed AutoML jobs, and managed online endpoints are separate Azure ML resources.

Deleting an online endpoint does not automatically delete its separately registered model assets or completed AutoML jobs.

## 6. Deployment Method

Both selected AutoML models were deployed through Azure Machine Learning Studio.

The deployment procedure used:

```text
Azure Machine Learning Studio
          |
          v
Completed AutoML Experiment
          |
          v
Selected VotingEnsemble Model
          |
          v
Deploy
          |
          v
Real-time Endpoint
          |
          v
Managed Online Deployment
```

Azure Machine Learning generated the scoring script and inference environment for each selected AutoML model.

The notebook documents deployment through Azure ML Studio. It does not establish that a separately maintained custom `score.py` and `conda.yaml` were used for these deployments.

Any local deployment scripts or environment files should be documented separately unless their use in the actual deployment is independently verified.

## 7. Classification Endpoint

The selected classification VotingEnsemble originated from:

```text
loving_sheep_rb808gdnts
```

The model was deployed through Azure Machine Learning Studio using the real-time endpoint deployment workflow.

### Deployment configuration

| Setting | Value |
|---|---|
| Project | `SupplierQualityML` |
| Model ID | `lovingsheeprb8018:1` |
| Endpoint | `supplier-dt-class-automl` |
| Deployment | `votingensemble-classifier` |
| VM size | `Standard_D2as_v4` |
| Compute | 2 cores, 8 GB RAM |
| Instance count | 1 |
| Authentication | Key |
| Traffic allocation | 100% |

Azure ML Studio confirmed that the endpoint and deployment reached:

```text
Succeeded
```

### Classification scoring

The endpoint accepts the 17 predictor features used by the classification model, excluding the target variable:

```text
Has_Downtime
```

The endpoint returns a Boolean classification prediction.

## 8. Regression Endpoint

The selected regression VotingEnsemble originated from:

```text
cool_office_zhhy5sqmmp
```

The model was deployed independently through Azure Machine Learning Studio.

### Deployment configuration

| Setting | Value |
|---|---|
| Project | `SupplierQualityML` |
| Model ID | `coolofficezhhy518:1` |
| Endpoint | `supplier-dt-reg-automl` |
| Deployment | `votingensemble-regressor` |
| VM size | `Standard_D2as_v4` |
| Compute | 2 cores, 8 GB RAM |
| Instance count | 1 |
| Authentication | Key |
| Traffic allocation | 100% |

Azure ML Studio confirmed that the endpoint and deployment reached:

```text
Succeeded
```

### Regression scoring

The regression endpoint accepts the 17 predictor features used by the regression model.

It returns an estimated downtime duration in minutes.

The estimate applies to the regression model's intended population of observations with positive downtime.

## 9. Endpoint Testing

Endpoint testing was performed after deployment to verify that the models could accept requests and return predictions through the Azure ML inference service.

The endpoint tests were conducted separately from the full held-out model evaluation.

### 9.1 Classification Endpoint Testing

Two representative observations were submitted through the Azure Machine Learning Studio Test interface.

The requests used the 17 predictor features required by the classification model.

The endpoint returned:

| Test | Observation | Endpoint prediction |
|---|---|---|
| Test 1 | Solozap, Elgin, Illinois | `[false]` |
| Test 2 | Xx-way, Detroit, Michigan | `[true]` |

The second observation was located in the original dataset.

Its actual target value was:

```text
Has_Downtime = 0
```

The endpoint predicted:

```text
Has_Downtime = 1
```

This example was therefore a false positive.

The endpoint successfully accepted the request and returned a prediction, even though the predicted class did not match the known actual outcome.

The two sample requests demonstrate successful endpoint inference. They are illustrative tests rather than a comprehensive assessment of classification performance.

### 9.2 Regression Endpoint Testing

The regression endpoint was tested in Azure Machine Learning Studio using a sample supplier observation from September 2014.

The endpoint returned an estimated downtime duration of approximately:

```text
38.60 minutes
```

The notebook also invoked the regression endpoint directly using the Azure ML SDK.

The returned prediction was:

```text
38.59975855490129
```

This was consistent with the result displayed in Azure ML Studio.

The test confirmed that the deployed regression endpoint accepted the request and returned a numerical prediction through the Azure ML inference service.

### 9.3 Endpoint Testing Limitations

Endpoint testing and held-out model evaluation serve different purposes.

Endpoint tests verify the inference interface and the ability to return predictions.

They do not establish overall model performance or production readiness.

The classification false positive and the regression prediction of approximately 38.60 minutes are individual examples and should not be presented as model-wide evaluation results.

## 10. Held-Out Model Evaluation

The selected AutoML models were evaluated separately using held-out test datasets.

The notebook downloaded the selected AutoML models as MLflow model packages and generated predictions locally.

The held-out test datasets contained:

| Task | Test observations |
|---|---:|
| Classification | 1,191 |
| Regression | 433 |

The regression test population includes observations with positive recorded downtime.

The notebook verifies prediction alignment with the original held-out target indices before calculating the final metrics.

### Classification results

| Metric | Held-out result |
|---|---:|
| Accuracy | 91.44% |
| Precision | 87.36% |
| Recall | 89.38% |
| F1 score | 88.36% |
| ROC-AUC | Approximately 0.97 |

### Regression results

| Metric | Held-out result |
|---|---:|
| R² | 0.35 |
| MAE | 50.30 minutes |
| RMSE | 106.94 minutes |

The classification and regression results represent the held-out evaluation of the selected AutoML models.

They are separate from the displayed AutoML development scores and individual endpoint test requests.

## 11. Local Offline Inference

The notebook preserves the downloaded AutoML MLflow model packages for local prediction.

The local inference workflow is:

```text
Held-Out Test Features
          |
          v
Downloaded AutoML MLflow Model
          |
          v
Local Prediction
          |
          v
Prediction and Target Alignment
          |
          v
Prediction Output Files
          |
          v
Held-Out Evaluation
```

The prediction files are stored under:

```text
models/predictions/
```

The notebook defines the following outputs:

```text
classification_test_features.csv
regression_test_features.csv

automl_classification_predictions.csv
automl_regression_predictions.csv
```

The prediction files support held-out evaluation and model analysis.

Local inference does not require an active managed online endpoint once the model packages and compatible dependencies are available locally.

Offline test predictions should be distinguished from predictions generated for separate unseen production records.

## 12. Power BI Integration

Power BI is used in the project for historical supplier-quality and manufacturing analytics.

Structured prediction outputs can be loaded into Power BI from CSV files or database tables.

The notebook documents local prediction generation and the use of Power BI for analytical reporting.

However, it does not establish that an automated live endpoint-to-Power BI integration was implemented.

Any future prediction reporting workflow should identify:

- The prediction source file or database table.
- The model-generated output fields.
- The record identifier used to associate predictions with manufacturing events.
- The refresh process.
- The model version and scoring date, where available.

The offline approach avoids requiring Power BI to invoke a continuously running REST endpoint for individual records during report refresh.

## 13. Endpoint Lifecycle and Cleanup

Managed online endpoints use provisioned compute resources and may incur charges while running, even when no prediction requests are being submitted.

After endpoint testing and screenshot capture, both online endpoints were deleted to avoid ongoing endpoint-related compute charges.

The deletion operations were completed using the Azure ML SDK.

The deleted endpoint names were:

```text
supplier-dt-class-automl
supplier-dt-reg-automl
```

The deletion operation removes the online endpoints and their associated deployments.

### Cleanup verification

After deletion, the notebook attempted to retrieve both endpoints from the Azure ML workspace.

Both endpoint lookups returned:

```text
ResourceNotFoundError
```

This confirmed that both endpoints were absent from the workspace when the cleanup verification was performed.

The completed AutoML jobs and separately registered model artifacts were not deleted as part of this endpoint cleanup.

### Current deployment status

| Component | Status |
|---|---|
| Classification AutoML experiment | Completed |
| Regression AutoML experiment | Completed |
| Classification model asset | Registered separately |
| Regression model asset | Registered separately |
| Classification endpoint | Deleted |
| Regression endpoint | Deleted |
| Classification endpoint testing | Completed |
| Regression endpoint testing | Completed |
| Endpoint cleanup | Completed |
| Cleanup verification | Completed |
| Active managed online endpoints | None |

This status reflects the notebook's recorded cleanup verification. It does not establish that the entire Azure subscription, workspace, database, or storage infrastructure has been deleted.

## 14. Azure ML Model Registration and Storage

Azure Machine Learning was used to manage the selected AutoML model artifacts and support their deployment.

The classification and regression VotingEnsemble models were successfully made available for deployment.

Both models were subsequently deployed through Azure Machine Learning managed online endpoints, and both deployments reached the `Succeeded` provisioning state.

The deployed endpoints were tested successfully:

- The classification endpoint accepted sample input and returned Boolean predictions.
- The regression endpoint returned a numerical downtime prediction of approximately 38.60 minutes.

The downloaded MLflow model packages were also loaded successfully for local inference and held-out evaluation.

The completed workflow therefore includes successful model availability, deployment, endpoint testing, and local model inference.

## 15. Security and Repository Hygiene

The repository must not contain:

- Client secrets.
- Storage access keys.
- Connection strings.
- Endpoint authentication keys.
- Access tokens.
- Database passwords.
- Personal credentials.
- Other sensitive Azure configuration values.

Azure configuration and database credentials should be supplied through environment variables or an appropriate identity mechanism.

The `.env` file should remain excluded from Git version control.

The repository should document the configuration variable names without publishing their secret values.

## 16. Deployment Lifecycle

The completed deployment workflow is summarized below.

```text
Azure ML AutoML Experiments
          |
          v
Selected VotingEnsemble Models
          |
          v
Registered Model Assets
          |
          v
Managed Online Endpoint Deployment
          |
          v
Endpoint Provisioning Verification
          |
          v
Classification and Regression Testing
          |
          v
Evidence and Screenshot Capture
          |
          v
Endpoint Deletion
          |
          v
ResourceNotFoundError Verification
          |
          v
Local Offline Inference
```

The project demonstrates the deployment and testing of two AutoML VotingEnsemble models through Azure Machine Learning managed online endpoints.

Both endpoints were subsequently deleted, while the completed AutoML jobs and separately registered model assets were retained according to the notebook's recorded cleanup results.

The local MLflow model packages support continued offline inference and held-out evaluation without requiring continuously running online compute.
