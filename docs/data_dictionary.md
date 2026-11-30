# Data Dictionary

## 1. Purpose

This document describes the principal data objects and machine-learning
features used in the Supplier Risk Modeling project.

The project distinguishes between:

1.  The original Azure SQL source data
2.  The validated `Metrics_Clean` dataset
3.  The SQL-generated `dbo.vw_ML_Features` machine-learning view
4.  The exported local ML-ready CSV

------------------------------------------------------------------------

## 2. Source Database Objects

  ------------------------------------------------------------------------
  Object                             Approx. records Purpose
  --------------------- ---------------------------- ---------------------
  `Metrics`                                    6,145 Original
                                                     manufacturing
                                                     production-quality
                                                     events

  `Metrics_Clean`                              5,952 Validated and
                                                     deduplicated
                                                     production events

  `DateDimension`                              1,096 Production date
                                                     attributes

  `Defect`                                       305 Raw defect
                                                     information

  `Defect_Clean`                                  14 Cleaned defect
                                                     categories

  `Defect_Raw_Backup`                            305 Backup copy of the
                                                     original defect data

  `DefectCategoryMap`                              9 Defect category
                                                     mappings

  `DefectType`                                     3 Defect-type
                                                     classifications

  `Material`                                   2,071 Material-level
                                                     information

  `MaterialType`                                  22 Material category
                                                     information

  `Plant`                                         24 Manufacturing plant
                                                     information

  `SubCategory`                                    6 Product/subcategory
                                                     information

  `Vendor`                                       328 Supplier/vendor
                                                     information
  ------------------------------------------------------------------------

------------------------------------------------------------------------

## 3. Dataset Lineage

``` text
Metrics
   ↓
Metrics_Clean
   ↓
SQL joins + feature engineering
   ↓
dbo.vw_ML_Features
   ↓
data/processed/supplier_quality_ml_features.csv
   ↓
Python preprocessing
   ↓
Machine-learning models
```

`dbo.vw_ML_Features` is a machine-learning-ready view. It is not a
complete copy of the Azure SQL database.

------------------------------------------------------------------------

## 4. Machine-Learning Targets

### `Has_Downtime`

**Type:** Binary

**Role:** Classification target

**Meaning:**

``` text
0 = No downtime
1 = Downtime occurred
```

The classification model predicts whether a production-quality event is
associated with downtime.

------------------------------------------------------------------------

### `DowntimeMin`

**Type:** Numeric

**Role:** Regression target

**Meaning:** Duration of downtime associated with the production event,
measured in minutes.

The SQL feature view retains records with both zero and positive downtime. 
In Python, the regression training dataset is restricted to records where `DowntimeMin > 0`.
Consequently, the regression model estimates downtime duration conditional on downtime occurring.
It does not predict zero versus positive downtime; that task is handled by the separate classification model.

Regression evaluation metrics are calculated on the applicable positive-downtime evaluation records.
Any transformations or preprocessing applied to the regression target are performed in the Python workflow
rather than in the SQL feature view.
------------------------------------------------------------------------

## 5. Temporal Features

  -----------------------------------------------------------------------
  Feature                 Role                    Description
  ----------------------- ----------------------- -----------------------
  Production year         Feature                 Calendar year of the
                                                  production event

  Production month        Feature                 Calendar month of the
                                                  production event

  Production quarter      Feature                 Calendar quarter of the
                                                  production event
  -----------------------------------------------------------------------

These variables provide temporal context for manufacturing events.

------------------------------------------------------------------------

## 6. Supplier and Vendor Features

Supplier-related variables identify the vendor associated with a
production event and capture historical supplier behavior.

### `Historical_Vendor_Failure_Rate`

**Type:** Numeric

**Role:** Feature

**Description:** Historical frequency of downtime among prior events
associated with the supplier.

### `Historical_Vendor_Event_Count`

**Type:** Numeric

**Role:** Feature

**Description:** Number of prior supplier quality events available when
calculating historical supplier risk.

Historical supplier features are intended to use information from prior
events rather than the current event.

------------------------------------------------------------------------

## 7. Plant Features

### `Historical_Plant_Failure_Rate`

**Type:** Numeric

**Role:** Feature

**Description:** Historical downtime frequency associated with the plant
based on prior production events.

### `Historical_Plant_Event_Count`

**Type:** Numeric

**Role:** Feature

**Description:** Number of prior plant quality events available when
calculating historical plant risk.

------------------------------------------------------------------------

## 8. Material Features

### `Historical_Material_Failure_Rate`

**Type:** Numeric

**Role:** Feature

**Description:** Historical frequency of downtime among earlier production events associated with the same material type (`MaterialTypeID`).
The event being evaluated is excluded from this calculation.

------------------------------------------------------------------------


## 9. Defect Features

### `Historical_Defect_Failure_Rate`

**Type:** Numeric

**Role:** Feature

**Description:** Historical frequency of downtime among earlier production events associated with the same defect type (`DefectTypeID`). The event being evaluated is excluded from this calculation.

### `DefectQty`

**Type:** Numeric

**Role:** Feature

**Description:** Quantity associated with the quality event.

### `IsExtremeDefect`

**Type:** Binary

**Role:** Feature

**Description:** Indicator equal to 1 when `DefectQty >= 139439` and 0 otherwise. This threshold is an explicit, rounded, EDA-informed upper-tail threshold used by the project's SQL feature-engineering logic.

------------------------------------------------------------------------

## 10. Downtime Variables

### Downtime Duration

**Field:** `DowntimeMin`

The duration of downtime in minutes.

### Downtime Classification

**Field:** `Has_Downtime`

Indicates whether downtime occurred.

These two variables serve different modeling purposes:

``` text
Has_Downtime
    ↓
Classification
    ↓
Risk of downtime

DowntimeMin
    ↓
Regression
    ↓
Estimated duration
```

------------------------------------------------------------------------

## 11. Historical Feature Construction

Historical risk variables are calculated from prior events.

The SQL workflow uses a window frame equivalent to:

``` sql
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
```

Historical events are ordered by `DateKey` and `RecordID`.
Each historical feature uses information from earlier records in the relevant group and excludes the event being evaluated.
If no earlier records are available, the SQL logic assigns a value of 0.

The intended interpretation is:

> What was known about this supplier, plant, material type, or defect type based on earlier events?

This distinction is important when interpreting historical risk features and assessing potential data leakage.


------------------------------------------------------------------------

## 12. Local ML-Ready Dataset

The portfolio reproducibility dataset is:

``` text
data/processed/supplier_quality_ml_features.csv
```

It represents the output of:

``` sql
SELECT *
FROM dbo.vw_ML_Features;
```

The CSV is intended to provide the long-term local input for the Python
modeling workflow after the original Azure SQL resources are no longer
required.

------------------------------------------------------------------------

## 13. Important Interpretation Notes

Feature names and definitions should be interpreted in the context of
the SQL feature-engineering logic.

In particular:

-   Historical features represent prior-event information.
-   `Has_Downtime` is the classification target.
-   `DowntimeMin` is the regression target.
-   The ML-ready CSV is derived from the SQL feature view.
-   Python preprocessing may transform categorical and numerical
    features before model training.
-   The serialized model pipelines include the preprocessing steps used during training and required when preparing new data for inference.