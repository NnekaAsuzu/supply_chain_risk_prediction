/* =====================================================
PHASE 3: SCHEMA VERIFICATION 
OBJECTIVE: Audit schema and verify table row counts,
referential integrity, and dimension data cleanliness.
NOTE:
This phase reflects POST-LOAD state only.
No cleaning, consolidation, or transformation assumptions
are included here.

/* =====================================================


/* =====================================================
1. ROW COUNTS (POST-LOAD VALIDATION)
===================================================== */

-- Verified via live system catalog query:
SELECT 
    'Table' AS ObjectType,
    t.name AS TableName,
    SUM(p.rows) AS TotalRows
FROM sys.tables t
LEFT JOIN sys.partitions p 
    ON t.object_id = p.object_id
WHERE t.name IN (
    'Metrics', 
    'DateDimension', 
    'SubCategory', 
    'Material', 
    'MaterialType', 
    'Vendor', 
    'Plant', 
    'Defect', 
    'DefectType'
)
AND p.index_id IN (0, 1)
GROUP BY t.name
ORDER BY TableName;

/* =====================================================
EXPECTED OUTPUT (POST-LOAD VALIDATION RESULTS)
=====================================================

DateDimension  : 1096
Defect         : 305
DefectType     : 3
Material       : 2071
MaterialType   : 22
Metrics        : 6145
Plant          : 24
SubCategory    : 6
Vendor         : 328

===================================================== */

/* =====================================================
2. PRIMARY KEY INTEGRITY (METRICS)
===================================================== */

SELECT 
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT RecordID) AS UniqueRecordIDs
FROM Metrics;

-- Result:
-- TotalRows = 6145
-- UniqueRecordIDs = 6145

/* =====================================================
INTERPRETATION:
The equality between TotalRows and UniqueRecordIDs confirms that:
- Each record in the Metrics fact table has a unique RecordID
- No duplicate primary keys exist
- No data loss or duplication occurred during the load process

CONCLUSION:
Primary key integrity is fully preserved in the Metrics table.
===================================================== */


/* =====================================================
3. REFERENTIAL INTEGRITY (ALL FOREIGN KEYS)
=====================================================

Checks every Metrics foreign key for orphaned references
that don't exist in their corresponding dimension tables.

This ensures full relational integrity between the Fact
table (Metrics) and all Dimension tables.

===================================================== */

SELECT 'Metrics.DateKey -> DateDimension' AS Relationship, COUNT(*) AS OrphanCount
FROM Metrics m 
LEFT JOIN DateDimension d ON m.DateKey = d.DateKey
WHERE m.DateKey IS NOT NULL AND d.DateKey IS NULL

UNION ALL

SELECT 'Metrics.SubCategoryID -> SubCategory', COUNT(*)
FROM Metrics m 
LEFT JOIN SubCategory s ON m.SubCategoryID = s.SubCategoryID
WHERE m.SubCategoryID IS NOT NULL AND s.SubCategoryID IS NULL

UNION ALL

SELECT 'Metrics.PlantID -> Plant', COUNT(*)
FROM Metrics m 
LEFT JOIN Plant p ON m.PlantID = p.PlantID
WHERE m.PlantID IS NOT NULL AND p.PlantID IS NULL

UNION ALL

SELECT 'Metrics.VendorID -> Vendor', COUNT(*)
FROM Metrics m 
LEFT JOIN Vendor v ON m.VendorID = v.VendorID
WHERE m.VendorID IS NOT NULL AND v.VendorID IS NULL

UNION ALL

SELECT 'Metrics.MaterialID -> Material', COUNT(*)
FROM Metrics m 
LEFT JOIN Material mt ON m.MaterialID = mt.MaterialID
WHERE m.MaterialID IS NOT NULL AND mt.MaterialID IS NULL

UNION ALL

SELECT 'Metrics.DefectTypeID -> DefectType', COUNT(*)
FROM Metrics m 
LEFT JOIN DefectType dt ON m.DefectTypeID = dt.DefectTypeID
WHERE m.DefectTypeID IS NOT NULL AND dt.DefectTypeID IS NULL

UNION ALL

SELECT 'Metrics.MaterialTypeID -> MaterialType', COUNT(*)
FROM Metrics m 
LEFT JOIN MaterialType mty ON m.MaterialTypeID = mty.MaterialTypeID
WHERE m.MaterialTypeID IS NOT NULL AND mty.MaterialTypeID IS NULL

UNION ALL

SELECT 'Metrics.DefectID -> Defect', COUNT(*)
FROM Metrics m 
LEFT JOIN Defect df ON m.DefectID = df.DefectID
WHERE m.DefectID IS NOT NULL AND df.DefectID IS NULL;


/* =====================================================
RESULT (LIVE EXECUTION OUTPUT)

Relationship                              OrphanCount
------------------------------------------------------
Metrics.DateKey -> DateDimension          0
Metrics.SubCategoryID -> SubCategory      0
Metrics.PlantID -> Plant                  0
Metrics.VendorID -> Vendor                0
Metrics.MaterialID -> Material            0
Metrics.DefectTypeID -> DefectType        0
Metrics.MaterialTypeID -> MaterialType    0
Metrics.DefectID -> Defect                0

=====================================================

INTERPRETATION:
All foreign key relationships returned zero orphan records,
confirming full referential integrity across the entire
star schema.

CONCLUSION:
The Metrics fact table is fully and correctly linked to all
dimension tables with no broken or missing relationships.
===================================================== */

/* =====================================================
4. NULL VISIBILITY (METRICS)
=====================================================

Schema allows NULLs on these columns; this audit confirms
the quality of incoming fact data after load.

This check validates whether any critical fact attributes
are missing in the Metrics table.

===================================================== */

SELECT 
    SUM(CASE WHEN DateKey IS NULL THEN 1 ELSE 0 END) AS Null_DateKey,
    SUM(CASE WHEN SubCategoryID IS NULL THEN 1 ELSE 0 END) AS Null_SubCategoryID,
    SUM(CASE WHEN PlantID IS NULL THEN 1 ELSE 0 END) AS Null_PlantID,
    SUM(CASE WHEN VendorID IS NULL THEN 1 ELSE 0 END) AS Null_VendorID,
    SUM(CASE WHEN MaterialID IS NULL THEN 1 ELSE 0 END) AS Null_MaterialID,
    SUM(CASE WHEN DefectTypeID IS NULL THEN 1 ELSE 0 END) AS Null_DefectTypeID,
    SUM(CASE WHEN MaterialTypeID IS NULL THEN 1 ELSE 0 END) AS Null_MaterialTypeID,
    SUM(CASE WHEN DefectID IS NULL THEN 1 ELSE 0 END) AS Null_DefectID
FROM Metrics;


/* =====================================================
RESULT (LIVE EXECUTION OUTPUT)

Null_DateKey        = 0
Null_SubCategoryID  = 0
Null_PlantID        = 0
Null_VendorID       = 0
Null_MaterialID     = 0
Null_DefectTypeID   = 0
Null_MaterialTypeID = 0
Null_DefectID       = 0

=====================================================

INTERPRETATION:
No missing values were detected across any key columns in
the Metrics fact table.

This confirms complete data population with no NULL gaps
in required analytical fields.

CONCLUSION:
The Metrics dataset is fully populated and structurally
complete with respect to required fact table attributes.
===================================================== */


/* =====================================================
/* =====================================================
5. DIMENSION DATA CLEANLINESS
Confirms duplicate values across dimension tables.
This is a PRE-CLEANING / POST-LOAD audit step used to
identify data quality issues in raw dimension tables.
===================================================== */

-- Duplicate check across key dimension tables
SELECT 'Vendor' AS TableName, VendorName AS DuplicateValue, COUNT(*) AS Freq
FROM Vendor 
GROUP BY VendorName 
HAVING COUNT(*) > 1

UNION ALL

SELECT 'Plant', PlantLocation, COUNT(*)
FROM Plant 
GROUP BY PlantLocation 
HAVING COUNT(*) > 1

UNION ALL

SELECT 'Defect', DefectName, COUNT(*)
FROM Defect 
GROUP BY DefectName 
HAVING COUNT(*) > 1;

/*
RESULT SUMMARY (LIVE QUERY OUTPUT):

TableName   DuplicateValue        Freq
------------------------------------------------
Vendor      Quotefix              2
Vendor      roundphase            2
Defect      Bad Seams             5
Defect      Bad Welding           2
Defect      Contamination         3
Defect      Damaged in Transit    2
Defect      Damaged Parts         2
Defect      Dents                 3
Defect      Holes                 2
Defect      Leaking Packaging     2
Defect      Missing Components    2
Defect      Missing Labels        2
Defect      No Adhesive           2
Defect      No Liner              2
Defect      Not Certified         2
Defect      Not Cleaned           2
Defect      Odor                  2
Defect      Other                 2
Defect      Out of Spec           2
Defect      Packaging Issues      2
Defect      Scrap attached        2
Defect      Scratches             3
Defect      Split Seams           2
Defect      Too Stiff             2
Defect      Warped                2
Defect      Water Damage          2
Defect      Wrong Core            2
Defect      Wrong Cut             2
Defect      Wrong Registration    2

Conclusion:
- Vendor table contains 2 duplicate business names.
- Defect table contains multiple duplicate/raw entries.
- Plant table shows no duplicates in current result set.
*/


/* =====================================================
FINAL VERIFICATION SUMMARY (PHASE 3)
OBJECTIVE: Confirm structural integrity and consistency
of the fully loaded data warehouse.
===================================================== */

-- 1. All row counts match expected totals (POST-LOAD)
--    across Fact and Dimension tables - CONFIRMED

-- 2. No orphaned records found in Fact table across all
--    7 foreign key relationships (referential integrity
--    fully validated) - CONFIRMED

-- 3. Defect dimension contains 305 records at load stage
--    (raw source representation confirmed at schema level)
--    

-- 4. Vendor dimension contains 328 records at load stage
--    (duplicate analysis exists but is outside this phase)
--    - CONFIRMED loaded state

-- 5. No database-level UNIQUE constraints exist on
--    VendorName or DefectName — therefore uniqueness is
--    not enforced at schema level and is NOT assumed here

-- SYSTEM STATUS: GREEN (schema-level validation passed)
-- The data warehouse structure is valid, fully loaded,
-- and referentially intact as of this verification phase.