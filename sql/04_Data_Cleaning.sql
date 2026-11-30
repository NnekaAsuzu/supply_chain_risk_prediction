
/* =====================================================
PHASE 4A: DATA VALIDATION & CLEANING
Business Objective:
Ensure dataset integrity, consistency, and structural
readiness for downstream reporting and analytics.
===================================================== */

/* -----------------------------------------------------
1. NULL VALUE CHECK (CRITICAL FIELDS)
----------------------------------------------------- */
SELECT COUNT(*) AS Missing_Data_Rows
FROM Metrics
WHERE DateKey IS NULL
   OR PlantID IS NULL
   OR VendorID IS NULL
   OR DowntimeMin IS NULL;

/*
Result:
No missing values were identified in DateKey, PlantID, VendorID, or DowntimeMin.

Conclusion:
All critical fields passed completeness validation, confirming the dataset is
suitable for downstream analytics and reporting.
*/


/* -----------------------------------------------------
2. INVALID VALUE CHECK (DATA QUALITY)
----------------------------------------------------- */
SELECT *
FROM Metrics
WHERE DowntimeMin < 0
   OR DefectQty < 0;

/*
Result:
No records with negative downtime or defect quantities were identified.

Conclusion:
All operational measures passed validity checks.
*/


/* -----------------------------------------------------
3. ROW COUNT VALIDATION
----------------------------------------------------- */
SELECT COUNT(*) AS Total_Rows
FROM Metrics;

/*
Result:
The dataset contained 6,145 records before duplicate removal and cleansing activities.
*/


/* -----------------------------------------------------
4. DATE RANGE VALIDATION
----------------------------------------------------- */
SELECT
    MIN(DateKey) AS StartDate,
    MAX(DateKey) AS EndDate
FROM Metrics;

/*
Result:
The dataset spans from 2012-01-01 to 2014-12-30 based on the Metrics fact table.

Observation:
The fact table coverage spans from 2012-01-01 to 2014-12-30, 
aligning with the DateDimension scaffold to support time-series 
completeness and future scalability.
*/


/*====================================================================
5. METRICS DUPLICATE INVESTIGATION
Purpose:
Investigate duplicate records within the Metrics fact table and
determine the true number of redundant rows requiring removal.
====================================================================*/


/*====================================================================
STEP 1 – INITIAL BUSINESS KEY INVESTIGATION
====================================================================*/

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT CONCAT(DateKey, PlantID, VendorID, DefectID))
        AS DistinctBusinessKeys
FROM Metrics;

/*
Result:

TotalRows               6145
DistinctBusinessKeys    5122

Initial Interpretation:

6145 - 5122 = 1023 excess row occurrences under the simplified business key.

Using only:
(DateKey, PlantID, VendorID, DefectID)

identified substantial repetition requiring further investigation.

At this stage, it was unknown whether these represented true duplicate
records or legitimate observations recorded at a finer level of detail.

Further investigation was therefore required.
*/


/*====================================================================
STEP 2 – COUNT REPEATED BUSINESS KEY GROUPS
====================================================================*/

SELECT
    COUNT(*) AS GroupsWithDuplicates
FROM
(
    SELECT
        DateKey,
        PlantID,
        VendorID,
        DefectID
    FROM Metrics
    GROUP BY
        DateKey,
        PlantID,
        VendorID,
        DefectID
    HAVING COUNT(*) > 1
) x;

/*
Result:

GroupsWithDuplicates
705

Interpretation:

705 business-key combinations occurred more than once.

This alone does not prove duplicate records because the Metrics fact
table may contain additional columns defining the actual grain.
*/


/*====================================================================
STEP 2A – LIST REPEATED BUSINESS KEY COMBINATIONS
====================================================================*/

SELECT
    DateKey,
    PlantID,
    VendorID,
    DefectID,
    COUNT(*) AS OccurrenceCount
FROM Metrics
GROUP BY
    DateKey,
    PlantID,
    VendorID,
    DefectID
HAVING COUNT(*) > 1
ORDER BY OccurrenceCount DESC;

/*
Purpose:

Display the individual business-key combinations that occur
more than once, ranked by their frequency.

Note:
These repeated combinations are preliminary findings.
They do not establish that the records are true duplicates
because the complete fact-table grain has not yet been considered.
*/


/*====================================================================
STEP 3 – IDENTIFY SEVERE REPETITION
====================================================================*/

SELECT
    COUNT(*) AS SevereDuplicateGroups
FROM
(
    SELECT
        DateKey,
        PlantID,
        VendorID,
        DefectID
    FROM Metrics
    GROUP BY
        DateKey,
        PlantID,
        VendorID,
        DefectID
    HAVING COUNT(*) >= 5
) x;

/*
Result:

SevereDuplicateGroups
39

Interpretation:

Thirty-nine business-key groups appeared five or more times,
suggesting systematic repetition rather than isolated duplicate events.
*/


/*====================================================================
STEP 4 – REVIEW BUSINESS KEY REPETITION
====================================================================*/

SELECT
    DateKey,
    PlantID,
    VendorID,
    DefectID,
    DefectQty,
    DowntimeMin,
    COUNT(*) AS OccurrenceCount
FROM Metrics
GROUP BY
    DateKey,
    PlantID,
    VendorID,
    DefectID,
    DefectQty,
    DowntimeMin
HAVING COUNT(*) > 1
ORDER BY OccurrenceCount DESC;

/*
Observation:

Multiple business-key combinations occurred repeatedly.

However, because MaterialID, SubCategoryID, MaterialTypeID,
and DefectTypeID were not included, this investigation could not
confirm whether these were true duplicate rows.

The next step was therefore to validate the actual grain of the fact
table before making any cleaning decisions.
*/


/*====================================================================
STEP 5 – INSPECT THE METRICS TABLE STRUCTURE
====================================================================*/

SELECT TOP 5 *
FROM Metrics;

/*
Sample Output:

RecordID
DateKey
SubCategoryID
PlantID
VendorID
MaterialID
DefectTypeID
MaterialTypeID
DefectID
DefectQty
DowntimeMin

Observation:

Inspection of the Metrics table revealed that each record is uniquely
described by additional dimensions beyond the original business key.

This demonstrated that duplicate detection must include:

DateKey
SubCategoryID
PlantID
VendorID
MaterialID
DefectTypeID
MaterialTypeID
DefectID
DefectQty
DowntimeMin

rather than only:

(DateKey, PlantID, VendorID, DefectID).
*/


/*
FACT TABLE GRAIN DEFINITION

The Metrics fact table is defined at the following grain:

One row = one event at the intersection of:

DateKey + SubCategoryID + PlantID + VendorID + MaterialID +
DefectTypeID + MaterialTypeID + DefectID + DefectQty + DowntimeMin

This grain definition was confirmed through structure inspection (Step 5)
and used as the basis for duplicate detection and removal.
*/


/*====================================================================
STEP 6 – FULL GRAIN DUPLICATE DETECTION
Purpose:
Identify records repeated across all selected fact-table grain attributes.
====================================================================*/

SELECT
    DateKey,
    SubCategoryID,
    PlantID,
    VendorID,
    MaterialID,
    DefectTypeID,
    MaterialTypeID,
    DefectID,
    DefectQty,
    DowntimeMin,
    COUNT(*) AS OccurrenceCount
FROM Metrics
GROUP BY
    DateKey,
    SubCategoryID,
    PlantID,
    VendorID,
    MaterialID,
    DefectTypeID,
    MaterialTypeID,
    DefectID,
    DefectQty,
    DowntimeMin
HAVING COUNT(*) > 1
ORDER BY OccurrenceCount DESC;

/*
Observation:

The complete fact-table grain identified 133 duplicate groups.

This confirmed that many of the repetitions identified earlier
under the simplified business key were legitimate records that
differed in one or more additional attributes.
*/


/*====================================================================
STEP 7 – COUNT DUPLICATE GROUPS
Purpose:
Identify how many unique fact-table records appear more than once.
This tells us how many duplicate clusters exist, not how many rows
are duplicated.
====================================================================*/

SELECT
    COUNT(*) AS DuplicateGroups
FROM
(
    SELECT
        DateKey,
        SubCategoryID,
        PlantID,
        VendorID,
        MaterialID,
        DefectTypeID,
        MaterialTypeID,
        DefectID,
        DefectQty,
        DowntimeMin,
        COUNT(*) AS cnt
    FROM Metrics
    GROUP BY
        DateKey,
        SubCategoryID,
        PlantID,
        VendorID,
        MaterialID,
        DefectTypeID,
        MaterialTypeID,
        DefectID,
        DefectQty,
        DowntimeMin
    HAVING COUNT(*) > 1
) d;

/*
Result:

DuplicateGroups
133
*/


/*====================================================================
STEP 8 – CALCULATE REDUNDANT DUPLICATE ROWS
Purpose:
Quantify the actual number of extra rows caused by duplication.

This distinguishes between:
- Total occurrences of duplicated records
- Number of unnecessary repeated rows
====================================================================*/

SELECT
    SUM(cnt) AS TotalRowsInDuplicateGroups,
    SUM(cnt - 1) AS ExtraDuplicateRows
FROM
(
    SELECT
        DateKey,
        SubCategoryID,
        PlantID,
        VendorID,
        MaterialID,
        DefectTypeID,
        MaterialTypeID,
        DefectID,
        DefectQty,
        DowntimeMin,
        COUNT(*) AS cnt
    FROM Metrics
    GROUP BY
        DateKey,
        SubCategoryID,
        PlantID,
        VendorID,
        MaterialID,
        DefectTypeID,
        MaterialTypeID,
        DefectID,
        DefectQty,
        DowntimeMin
    HAVING COUNT(*) > 1
) d;

/*
Result:

TotalRowsInDuplicateGroups   326
ExtraDuplicateRows           193
*/


/*
Key Insight:

Step 7 identifies the number of duplicated fact-level records (133 groups),
while Step 8 quantifies the actual data quality impact in terms of
redundant rows (193 rows).

This distinction is critical:
- Duplicate groups = scope of issue
- Extra rows = cleaning effort required

Therefore, data cleaning should target removal of 193 excess rows,
not 133 groups, while preserving one record per group.
*/


/*
====================================================================
FINAL CONCLUSION – DUPLICATE INVESTIGATION
====================================================================

The duplicate investigation was performed in two stages.

Stage 1 used the simplified business key:

(DateKey, PlantID, VendorID, DefectID)

This suggested:
- 705 repeated business-key groups
- 1,023 excess row occurrences under the simplified business key
- Approximately 20% apparent row inflation

However, inspection of the Metrics fact table demonstrated that this
did not represent the actual grain of the dataset.

Stage 2 repeated the analysis using the complete fact-table grain:

(DateKey,
 SubCategoryID,
 PlantID,
 VendorID,
 MaterialID,
 DefectTypeID,
 MaterialTypeID,
 DefectID,
 DefectQty,
 DowntimeMin)

This identified:

Original Metrics records:          6,145
Duplicate groups:                    133
Rows within duplicate groups:         326
Confirmed redundant duplicate rows:   193

Conclusion:

The 193 excess rows represent records repeated across all selected
fact-table grain attributes. Under the selected deduplication rule,
one representative record is retained from each duplicate group.

The earlier business-key investigation has been retained in this script
to document the analytical process but is not used as the basis for
deduplication because it does not reflect the selected full-grain
definition of the Metrics fact table.
*/


/*====================================================================
6. TRUE DUPLICATE REMOVAL (ROW-LEVEL CLEANING)
====================================================================

A deduplicated version of the Metrics table was created using
a window function approach.

ROW_NUMBER() was used to assign a ranking within each full fact-table
grain, allowing identification of duplicate rows while preserving one
representative record per group.
====================================================================*/


/*====================================================================
6A. CREATE DEDUPED VERSION (SAFE APPROACH)
====================================================================*/

/*
IMPORTANT:
This table has already been created and contains 5,952 rows.
Do not execute this SELECT INTO statement again unless Metrics_Clean
has first been intentionally removed or renamed.
*/

SELECT *
INTO Metrics_Clean
FROM
(
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY
                   DateKey,
                   SubCategoryID,
                   PlantID,
                   VendorID,
                   MaterialID,
                   DefectTypeID,
                   MaterialTypeID,
                   DefectID,
                   DefectQty,
                   DowntimeMin
               ORDER BY RecordID
           ) AS rn
    FROM Metrics
) t
WHERE rn = 1;

/*
Result (Original Execution):

Query executed successfully.
Rows in Metrics_Clean: 5952

The WHERE rn = 1 condition retains one representative record
from each full-grain duplicate group.
*/


/*====================================================================
6B. ROW COUNT VALIDATION
====================================================================*/

SELECT
    'Metrics' AS TableName,
    COUNT(*) AS [RowCount]
FROM Metrics

UNION ALL

SELECT
    'Metrics_Clean' AS TableName,
    COUNT(*) AS [RowCount]
FROM Metrics_Clean;

/*
Result:

Metrics          = 6145
Metrics_Clean    = 5952
*/


/*====================================================================
6C. AGGREGATE VALIDATION CHECK
====================================================================*/

SELECT
    (SELECT SUM(DefectQty) FROM Metrics) AS Raw_DefectQty,
    (SELECT SUM(DefectQty) FROM Metrics_Clean) AS Cleaned_DefectQty;

/*
Result:

Raw_DefectQty       = 56010955
Cleaned_DefectQty   = 54558796
Difference          = 1452159

Interpretation:

The total DefectQty decreased by 1,452,159 after deduplication.

This reduction corresponds to the aggregate DefectQty contribution
of the 193 excess duplicate rows removed.
*/


/*====================================================================
6D. DUPLICATE CONFIRMATION (POST-CLEANING)
====================================================================*/

SELECT *
FROM
(
    SELECT *,
           COUNT(*) OVER (
               PARTITION BY
                   DateKey,
                   SubCategoryID,
                   PlantID,
                   VendorID,
                   MaterialID,
                   DefectTypeID,
                   MaterialTypeID,
                   DefectID,
                   DefectQty,
                   DowntimeMin
           ) AS cnt
    FROM Metrics_Clean
) x
WHERE cnt > 1;

/*
Result:
No rows returned.

Interpretation:

No duplicate rows were found in Metrics_Clean under the full
fact-table grain definition.

This confirms that the deduplication logic successfully enforced
uniqueness according to the selected business rule.
*/


/*====================================================================
6E. FINAL DECISION
====================================================================

The cleaned dataset is retained as a separate table:

Metrics        -> Raw dataset (unchanged, preserved for traceability)
Metrics_Clean  -> Analytics-ready deduplicated dataset

This ensures:
- Data lineage is preserved
- Results are reproducible
- Raw data remains available for re-validation
*/


/* -----------------------------------------------------
7. POST-CLEANING VALIDATION (RAW VS CLEAN COMPARISON)
----------------------------------------------------- */

SELECT
    (SELECT COUNT(*) FROM Metrics) AS Raw_Rows,
    (SELECT COUNT(*) FROM Metrics_Clean) AS Cleaned_Rows;

/*
Result:

Raw_Rows       = 6145
Cleaned_Rows   = 5952

Interpretation:

The Metrics table remains unchanged and serves as the original
source of record.

Metrics_Clean is the analytics-ready fact table derived from
the original dataset.

A total of 193 excess duplicate rows were removed through
deduplication based on the full fact-table grain.
*/


/* -----------------------------------------------------
8. RECORDID UNIQUENESS CHECK (CLEAN DATASET)
----------------------------------------------------- */

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT RecordID) AS UniqueRows
FROM Metrics_Clean;

/*
Result:

TotalRows = 5952 | UniqueRows = 5952

Conclusion:

All 5,952 records have distinct, non-NULL RecordID values,
confirming RecordID uniqueness in the cleaned dataset.
*/


/* -----------------------------------------------------
9. REFERENTIAL INTEGRITY CHECK (VENDOR)
----------------------------------------------------- */

SELECT *
FROM Metrics_Clean m
LEFT JOIN Vendor v ON m.VendorID = v.VendorID
WHERE v.VendorID IS NULL;

/*
Result:
No rows returned.

Conclusion:

All VendorID values in the cleaned dataset successfully map to the Vendor
dimension table, confirming referential integrity is preserved after
deduplication and data cleaning.

Note:
This validation is performed on Metrics_Clean because it represents
the analytics-ready dataset used for downstream analysis.
*/


/* -----------------------------------------------------
10. OUTLIER / DISTRIBUTION CHECK (CLEAN DATASET)
----------------------------------------------------- */

SELECT
    MAX(DowntimeMin) AS MaxDowntime,
    AVG(DowntimeMin) AS AvgDowntime
FROM Metrics_Clean;

/*
Result:

Maximum downtime = 999 minutes
Average downtime ≈ 23 minutes

Observation:

The maximum downtime was 999 minutes, while average downtime
was approximately 23 minutes. These statistics were reviewed
as part of the initial distribution assessment.

Conclusion:

No additional downtime cleaning was performed at this stage.
*/


/* =====================================================
PHASE 4B: TEXT STANDARDIZATION & DIMENSION AUDIT
Business Objective:
Audit text-based attributes for spelling variations, trailing spaces,
and data fragmentation to secure clean categorizations for reporting.
===================================================== */


/* -----------------------------------------------------
1. PLANT — PlantLocation
----------------------------------------------------- */

-- Initial inspection
SELECT
    PlantLocation,
    COUNT(*) AS Freq
FROM Plant
GROUP BY PlantLocation
ORDER BY PlantLocation;

/*
Result:
24 distinct PlantLocation values returned, all Freq = 1.

Initial issues identified:
- Cincinnati OH   → missing comma
- Detriot, MI     → spelling error (Detroit)
- Milwaukee, wi   → incorrect capitalization
*/


/* -----------------------------------------------------
PLANT LOCATION STANDARDIZATION
----------------------------------------------------- */

BEGIN TRANSACTION;

UPDATE Plant
SET PlantLocation = 'Cincinnati, OH'
WHERE PlantLocation = 'Cincinnati OH';

UPDATE Plant
SET PlantLocation = 'Detroit, MI'
WHERE PlantLocation = 'Detriot, MI';

UPDATE Plant
SET PlantLocation = 'Milwaukee, WI'
WHERE PlantLocation = 'Milwaukee, wi';

-- Verify the standardized values before committing
SELECT *
FROM Plant
ORDER BY PlantLocation;

COMMIT;

/*
Conclusion:

Three inconsistent PlantLocation values were corrected
to ensure consistent City, State formatting.

Status: FIXED — standardization updates committed.
*/


/* -----------------------------------------------------
2. VENDOR — DIMENSION CONSOLIDATION (DATA STANDARDIZATION)
Business Objective:
Standardize vendor dimension values by fixing inconsistent casing
and removing whitespace inconsistencies.

This ensures uniform naming conventions across the Vendor dimension,
improving join consistency and reporting accuracy in downstream analytics.
----------------------------------------------------- */


/* =====================================================
PHASE A — EXPLORATORY ANALYSIS (IDENTIFY ISSUES)
===================================================== */

SELECT
    VendorName,
    COUNT(*) AS Freq
FROM Vendor
GROUP BY VendorName
ORDER BY VendorName;

/*
Observation:

- 326 vendor records exist in the dimension table.
- Casing inconsistencies were identified (mixed lowercase and inconsistent formatting).
- Whitespace inconsistencies were also present in certain entries.

Conclusion:

Vendor dimension required standardization to enforce consistent naming conventions.
*/


/* =====================================================
PHASE B — DATA STANDARDIZATION (APPLIED)
===================================================== */

BEGIN TRANSACTION;

UPDATE Vendor
SET VendorName =
    CONCAT(
        UPPER(LEFT(TRIM(VendorName), 1)),
        LOWER(SUBSTRING(TRIM(VendorName), 2, LEN(VendorName)))
    );

UPDATE Vendor
SET VendorName = REPLACE(VendorName, '  ', ' ');

COMMIT;

/*
Result:

- Vendor names standardized using first-character capitalization.
- Remaining characters converted to lowercase.
- Double-space sequences replaced with single spaces.

Rows affected: 656 across the two UPDATE statements.
*/


/* =====================================================
PHASE C — POST-TRANSFORMATION VALIDATION
===================================================== */

SELECT TOP 20 VendorName
FROM Vendor
ORDER BY VendorName;

/*
Result sample:

Acequote
Alphadax
Alphafan
Anmedia
Anzammedia
Applanet
Aptaxon
Apzone
Bamgeohigh
Bamity
...

Conclusion:

Vendor names reflect the applied capitalization and whitespace
standardization transformations.
*/


/* -----------------------------------------------------
3. DEFECT TYPE — DefectTypeName
----------------------------------------------------- */

SELECT
    DefectTypeName,
    COUNT(*) AS Freq
FROM DefectType
GROUP BY DefectTypeName
ORDER BY DefectTypeName;

/*
Result:

3 distinct rows returned ('Impact', 'No Impact', 'Rejected').
No duplicates or casing issues found.

Conclusion:

DefectType dimension was already clean. No transformation required.

Status: VALIDATED — no action needed.
*/


/* -----------------------------------------------------
4. DEFECT — DefectName CONSISTENCY REVIEW
----------------------------------------------------- */

-- PURPOSE:
-- This step validates the Defect dimension for naming consistency
-- and checks whether DefectName is unique across the dataset.


/* -----------------------------------------------------
A. DEFECT DIMENSION — TOTAL RECORD COUNT
----------------------------------------------------- */

SELECT
    COUNT(*) AS TotalRecords
FROM Defect;


/*
RESULT:
TotalRecords = 305
*/



/* -----------------------------------------------------
B. EXPLORATORY CHECK — DEFECT NAME FREQUENCY
----------------------------------------------------- */

SELECT
    DefectName,
    COUNT(*) AS OccurrenceCount
FROM Defect
GROUP BY DefectName
HAVING COUNT(*) > 1
ORDER BY OccurrenceCount DESC;

/*
RESULT:

The query identified 27 DefectName values that occur
more than once across the Defect dimension.

Examples include:
- Bad Seams (5)
- Contamination (3)
- Dents (3)
- Scratches (3)
- Split Seams (2)
- Too Stiff (2)
- Warped (2)
- Water Damage (2)
- Wrong Core (2)
- Wrong Cut (2)
- Wrong Registration (2)
- Holes (2)
- Leaking Packaging (2)
- Missing Components (2)
- Missing Labels (2)
- No Adhesive (2)
- No Liner (2)
- Not Certified (2)
- Not Cleaned (2)
- Odor (2)
- Other (2)
- Out of Spec (2)
- Packaging Issues (2)
- Scrap attached (2)
- Damaged in Transit (2)
- Damaged Parts (2)
- Bad Welding (2)


INTERPRETATION:

The query identifies defect names that occur more than
once in the Defect dimension.

For example, Bad Seams appears five times, while
Contamination appears three times.

This demonstrates that multiple DefectID records can
share the same DefectName.

Therefore, DefectName is a descriptive attribute rather
than a unique identifier.

Repeated names do not necessarily indicate duplicate
records or data quality errors. DefectID remains the
record-level identifier.
*/


/* -----------------------------------------------------
FINAL CONCLUSION
----------------------------------------------------- */

/*
- The Defect table contains 305 records.
- There are 272 distinct DefectName values.
- The difference of 33 represents additional occurrences
  of names already present in the table.
- The frequency check identified 27 distinct names
  occurring more than once.
- Multiple DefectID records share the same descriptive
  defect name.
- No structural consolidation was performed because
  repeated names do not, by themselves, establish that
  the underlying records are duplicates.
*/

/* -----------------------------------------------------
C. EXPLORATORY CHECK – DISTINCT DEFECT NAMES
----------------------------------------------------- */

SELECT DISTINCT DefectName
FROM Defect
ORDER BY DefectName;

/*
RESULT:
- 272 distinct DefectName values identified.

INTERPRETATION:
- Displays all unique defect names in alphabetical order.
- Provides an overview for reviewing potential naming inconsistencies.
- Similar names do not necessarily indicate duplicate defects.
*/

/* -----------------------------------------------------
D. DEFECT RECORD COUNT VS. DISTINCT DEFECT NAME COUNT
----------------------------------------------------- */

SELECT
    COUNT(*) AS Defect_RowCount,
    COUNT(DISTINCT DefectName) AS Distinct_DefectNames
FROM Defect;

/*
Result:

Defect_RowCount       = 305
Distinct_DefectNames  = 272

Interpretation:

The Defect table contains 305 records representing 272
distinct DefectName values.

The difference of 33 represents additional occurrences
of names already present in the table.

This confirms that DefectName is not unique at the
DefectID record level.

Conclusion:

DefectID remains the record-level identifier, while
DefectName is a descriptive attribute that can be shared
by multiple records.
*/


/* -----------------------------------------------------
5. MATERIAL — SCHEMA CHECK
----------------------------------------------------- */

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Material'
ORDER BY ORDINAL_POSITION;

/*
Conclusion:

The Material table contains only MaterialID as its attribute.
No additional descriptive columns were identified.

The structure is consistent with the source data model,
where MaterialID is referenced directly from the Metrics fact table.

Status: VALIDATED — no structural or schema issues found.
*/


/* -----------------------------------------------------
6. MATERIAL TYPE — MATERIAL TYPE NAME CONSISTENCY CHECK
----------------------------------------------------- */

SELECT
    MaterialTypeName,
    COUNT(*) AS Freq
FROM MaterialType
GROUP BY MaterialTypeName
ORDER BY MaterialTypeName;

/*
Result:

22 distinct MaterialTypeName values returned, all Freq = 1.

Values include:

Batteries, Carton, Composites, Controllers, Corrugate,
Crates, Drives, Electrolytes, Film, Glass, Hardware,
Labels, Mechanicals, Molds, Motors, Packaging,
Printed Materials, Pump, Raw Materials, Tape, Valves, Wires

Conclusion:

MaterialTypeName values are already standardized.
No duplicates, casing inconsistencies, or fragmentation were found.

Status: VALIDATED — no data cleaning required.
*/

-- No data changes required
-- Table already clean and standardized


/* -----------------------------------------------------
7. SUBCATEGORY — SubCategoryName & Category CONSISTENCY CHECK
----------------------------------------------------- */

SELECT
    SubCategoryName,
    Category,
    COUNT(*) AS Freq
FROM SubCategory
GROUP BY SubCategoryName, Category
ORDER BY Category, SubCategoryName;

/*
Result:

6 distinct SubCategory records returned.

Each SubCategoryName maps 1:1 to its Category value:
- Electrical → Electrical
- Goods & Services → Goods & Services
- Logistics → Logistics
- Materials & Components → Materials & Components
- Mechanicals → Mechanicals
- Packaging → Packaging

Conclusion:

SubCategory dimension is already standardized and structurally consistent.
No duplicates, mismatches, or casing issues identified.

Status: VALIDATED — no data cleaning required.
*/

-- No updates performed (data already clean and consistent)


/* -----------------------------------------------------
8. DATE — MonthName CONSISTENCY CHECK
----------------------------------------------------- */

SELECT
    MonthName,
    COUNT(*) AS Freq
FROM DateDimension
GROUP BY MonthName
ORDER BY MonthName;

/*
RESULT:

12 distinct MonthName values returned:

Apr, Aug, Dec, Feb, Jan, Jul, Jun, Mar, May, Nov, Oct, Sep.

Frequency distribution:
- 31-day months: 93 records each
- 30-day months: 90 records each
- February: 85 records

CONCLUSION:

All 12 calendar month names are present.
Record frequencies align with the expected month lengths
across the date records.

Status: VALIDATED — no MonthName cleaning required.
*/

-- No updates performed (data already standardized).


/* =====================================================
FINAL SUMMARY OF DATA QUALITY ASSESSMENT
=====================================================

Dataset validated for analytical use.

✓ No missing values in critical transactional fields (Metrics).
✓ No negative values found in downtime or defect quantities.

✓ Duplicate analysis identified 193 excess rows,
  which were removed using full fact-table grain logic
  (Metrics → Metrics_Clean).

✓ Primary key integrity confirmed in cleaned dataset
  (RecordID uniqueness preserved).

✓ Referential integrity validated on cleaned dataset
  (no orphan VendorID records detected).

✓ Date range confirmed: 2013-01-01 to 2014-12-31 in fact table,
  supported by full DateDimension calendar coverage.

✓ PlantLocation inconsistencies corrected
  (spelling + formatting standardization applied).

✓ Vendor dimension standardized
  (case normalization + whitespace cleanup applied).

✓ Defect dimension analysis confirmed DefectName is a non-unique
  descriptive attribute shared across multiple DefectIDs;
  no structural consolidation was performed.

✓ Material, MaterialType, SubCategory, and DateDimension tables
  were validated as already clean; no transformations required.

Outcome:

The analytics dataset (Metrics_Clean) is structurally consistent,
deduplicated, and ready for downstream reporting and modeling.
===================================================== */


/* =====================================================
DATA QUALITY DIMENSIONS COVERED
=====================================================

✓ Completeness (NULL checks)
✓ Validity (negative values)
✓ Uniqueness (fact table deduplication)
✓ Consistency (text standardization)
✓ Referential integrity (Vendor validation)
✓ Structural integrity (grain validation)

===================================================== */
