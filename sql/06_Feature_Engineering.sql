/* =====================================================
PHASE 6: FEATURE ENGINEERING

OBJECTIVE:
Create machine-learning-ready features for predicting
manufacturing downtime risk and severity.


ML OBJECTIVES:

1. CLASSIFICATION

Target:
Has_Downtime

0 = No downtime
1 = Downtime occurred


2. REGRESSION

Target:
DowntimeMin


SQL:
- Feature creation
- Business and operational indicators
- Historical risk features

Python:
- Feature selection
- Log transformation
- One-hot encoding
- Feature scaling
- Train/Test split
- Model training
- Model evaluation

===================================================== */


CREATE OR ALTER VIEW vw_ML_Features
AS


WITH Feature_Base AS
(

SELECT


/* ==========================
IDENTIFIERS
========================== */

m.RecordID,

m.DateKey,



/* ==========================
TIME FEATURES
========================== */

YEAR(m.DateKey) AS Production_Year,

MONTH(m.DateKey) AS Production_Month,

DATEPART(QUARTER,m.DateKey) AS Production_Quarter,



/* ==========================
DIMENSION FEATURES
========================== */

m.PlantID,

m.VendorID,

m.MaterialID,

m.MaterialTypeID,

m.DefectID,

m.DefectTypeID,

m.SubCategoryID,


v.VendorName,

p.PlantLocation,

mt.MaterialTypeName,

d.DefectName,

dt.DefectTypeName,

sc.Category,

sc.SubCategoryName,



/* ==========================
RAW NUMERICAL FEATURES


Raw numerical variables retained.
Feature transformations (for example,
log transformation and scaling) are
performed later in the Python pipeline.

========================== */

m.DefectQty,

m.DowntimeMin,



/* ==========================
CLASSIFICATION TARGET
========================== */

CASE
    WHEN m.DowntimeMin > 0 THEN 1
    ELSE 0
END AS Has_Downtime,



/* ==========================
SEVERITY FEATURE

Based on EDA:
Extreme defect quantity

========================== */

CASE
    WHEN m.DefectQty >= 139439
    THEN 1
    ELSE 0
END AS IsExtremeDefect



FROM Metrics_Clean m


LEFT JOIN Vendor v
ON m.VendorID = v.VendorID


LEFT JOIN Plant p
ON m.PlantID = p.PlantID


LEFT JOIN MaterialType mt
ON m.MaterialTypeID = mt.MaterialTypeID


LEFT JOIN Defect d
ON m.DefectID = d.DefectID


LEFT JOIN DefectType dt
ON m.DefectTypeID = dt.DefectTypeID


LEFT JOIN SubCategory sc
ON m.SubCategoryID = sc.SubCategoryID


)



SELECT


f.*,



/* =====================================================
HISTORICAL PLANT RISK

Only previous events.
No leakage.

===================================================== */


COALESCE(

AVG(Has_Downtime) OVER
(
PARTITION BY PlantID
ORDER BY DateKey, RecordID
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
),

0

)
AS Historical_Plant_Failure_Rate,



COALESCE(

COUNT(*) OVER
(
PARTITION BY PlantID
ORDER BY DateKey, RecordID
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
),

0

)
AS Historical_Plant_Event_Count,



/* =====================================================
HISTORICAL VENDOR RISK
===================================================== */


COALESCE(

AVG(Has_Downtime) OVER
(
PARTITION BY VendorID
ORDER BY DateKey, RecordID
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
),

0

)
AS Historical_Vendor_Failure_Rate,



COALESCE(

COUNT(*) OVER
(
PARTITION BY VendorID
ORDER BY DateKey, RecordID
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
),

0

)
AS Historical_Vendor_Event_Count,



/* =====================================================
HISTORICAL MATERIAL RISK
===================================================== */


COALESCE(

AVG(Has_Downtime) OVER
(
PARTITION BY MaterialTypeID
ORDER BY DateKey, RecordID
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
),

0

)
AS Historical_Material_Failure_Rate,



/* =====================================================
HISTORICAL DEFECT RISK
===================================================== */


COALESCE(

AVG(Has_Downtime) OVER
(
PARTITION BY DefectTypeID
ORDER BY DateKey, RecordID
ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
),

0

)
AS Historical_Defect_Failure_Rate



FROM Feature_Base f;


GO




/* =====================================================
FEATURE VALIDATION
=====================================================

Validation Date:
Completed Successfully

Summary:

✓ Feature view created successfully.
✓ No duplicate records detected.
✓ Classification target is reasonably balanced.
✓ Regression target retained for separate ML model.
✓ Historical features use only prior observations,
  preventing target leakage.
✓ Initial historical records correctly return 0
  after COALESCE because no prior history exists.

===================================================== */


/* =====================================================
1. FEATURE PREVIEW

Purpose:
Confirm all engineered features were created.

Result:
✓ Successful
✓ Preview returned expected columns.

===================================================== */

SELECT TOP (20) *

FROM vw_ML_Features;



/* =====================================================
2. CLASSIFICATION TARGET VALIDATION

Purpose:
Check target distribution for classification model.

Result:

Has_Downtime = 0
Records = 3,787
Percentage = 63.63%

Has_Downtime = 1
Records = 2,165
Percentage = 36.37%

Conclusion:
Dataset is moderately imbalanced but suitable for
classification. Stratified train/test splitting can
be applied during model training if needed.

===================================================== */

SELECT

    Has_Downtime,

    COUNT(*) AS Record_Count,

    CAST
    (
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM vw_ML_Features)
        AS DECIMAL(5,2)
    ) AS Percentage

FROM vw_ML_Features

GROUP BY Has_Downtime;



/* =====================================================
3. REGRESSION TARGET VALIDATION

Purpose:
Review downtime distribution for regression model.

Result:

Minimum Downtime = 0 minutes
Maximum Downtime = 999 minutes
Average Downtime = 23 minutes

Conclusion:
The regression target is highly right-skewed,
with most observations reporting little or no
downtime and a small number of extreme downtime
events. This is consistent with the EDA findings.
Log transformation will be performed later in
Python.
===================================================== */

SELECT

    MIN(DowntimeMin) AS Minimum_Downtime,

    MAX(DowntimeMin) AS Maximum_Downtime,

    AVG(DowntimeMin) AS Average_Downtime

FROM vw_ML_Features;



/* =====================================================
4. EXTREME DEFECT FEATURE VALIDATION

Purpose:
Validate EDA-derived severity indicator.

Result:

Extreme Defect Count = 60

Conclusion:
Rare-event feature successfully captures the
largest defect quantity observations identified
during exploratory analysis.

===================================================== */

SELECT

    SUM(IsExtremeDefect) AS Extreme_Defect_Count

FROM vw_ML_Features;



/* =====================================================
5. HISTORICAL FEATURE VALIDATION

Purpose:
Confirm historical risk features are calculated using
only previous production events.

Observed Behaviour:

✓ Earliest observations have no prior production
  history. The window function therefore returns NULL,
  which is converted to 0 using COALESCE.

✓ Later observations accumulate historical failure
information from prior production events,
providing increasingly informative historical
risk estimates.

Conclusion:

Historical features correctly use only prior events,
avoid target leakage, and provide complete numeric
inputs for machine learning models.

===================================================== */

SELECT TOP (20)

    DateKey,

    PlantID,

    Historical_Plant_Failure_Rate,

    Historical_Vendor_Failure_Rate

FROM vw_ML_Features

ORDER BY DateKey;



/* =====================================================
6. DUPLICATE RECORD VALIDATION

Purpose:
Ensure one engineered feature record exists for each
production record.

Result:

No duplicate RecordID values detected.

Conclusion:
Feature dataset maintains one-to-one correspondence
with the cleaned production dataset.

===================================================== */

SELECT

    RecordID,

    COUNT(*) AS Duplicate_Count

FROM vw_ML_Features

GROUP BY RecordID

HAVING COUNT(*) > 1;



/* =====================================================
FEATURE ENGINEERING COMPLETE

Output:
vw_ML_Features

Machine Learning Objectives

Classification Model
--------------------
Target:
Has_Downtime

Business Question:
Will a production event result in downtime?


Regression Model
----------------
Target:
DowntimeMin

Business Question:
How severe will production downtime be?


Dataset Status

✓ Clean
✓ One record per production event
✓ No duplicate records
✓ Historical features prevent target leakage
✓ Ready for Python preprocessing


Python Pipeline Responsibilities

✓ Feature selection
✓ Log transformation of DowntimeMin (regression only)
✓ One-hot encoding
✓ Feature scaling
✓ Train/Test split
✓ Model training
✓ Model evaluation

===================================================== */