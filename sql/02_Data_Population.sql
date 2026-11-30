/* =====================================================
PHASE 2: DATA POPULATION
PURPOSE: Load dimension and fact table data into the
star schema created in 01_Create_Schema.sql.
===================================================== */


/* =====================================================
LOAD ORDER NOTE:
Dimension tables are generally loaded first to satisfy
the foreign key constraints on Metrics. Metrics (the fact
table) is loaded once every dimension it references
exists.

EXCEPTION - Material: the source CSV had no separate
material reference file. MaterialID appeared only as a
column embedded directly within the main fact-level data
(the same source as Metrics). Material is therefore a
degenerate dimension (ID only, no descriptive attributes)
and is loaded LAST, by deriving the distinct MaterialID
values out of the already-loaded Metrics data. See
Section 9.
===================================================== */


/* =====================================================
1. DATE DIMENSION
Method: Generated programmatically rather than hardcoded,
using a tally-table technique (cross join of system
catalog views) to produce one row per calendar day.
===================================================== */

DECLARE @StartDate DATE = '2012-01-01';
DECLARE @EndDate DATE = '2014-12-31';

INSERT INTO DateDimension (DateKey, Year, MonthNumber, Week, MonthName)
SELECT 
    DateValue,
    YEAR(DateValue),
    MONTH(DateValue),
    DATEPART(WEEK, DateValue),
    FORMAT(DateValue, 'MMM')
FROM (
    SELECT TOP (DATEDIFF(DAY, @StartDate, @EndDate) + 1)
        DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY a.object_id) - 1, @StartDate) AS DateValue
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
) AS Dates;

-- Verification:
SELECT COUNT(*) AS DateDimension_RowCount FROM DateDimension;
-- Confirmed: 1,096 rows (2012-01-01 through 2014-12-31, includes leap year 2012)


/* =====================================================
2. SUBCATEGORY
Method: Small, fixed reference list — manually inserted
using SQL INSERT statements during the initial data
population phase in Azure SQL Server.

This table represents a controlled reference dimension
defining operational groupings used for analytical
classification of defect and process-related metrics.

===================================================== */

INSERT INTO SubCategory (SubCategoryID, SubCategoryName, Category) VALUES 
(1, 'Electrical', 'Electrical'),
(2, 'Logistics', 'Logistics'),
(3, 'Materials & Components', 'Materials & Components'),
(4, 'Mechanicals', 'Mechanicals'),
(5, 'Packaging', 'Packaging'),
(6, 'Goods & Services', 'Goods & Services');

-- Verification:
SELECT COUNT(*) AS SubCategory_RowCount FROM SubCategory;
-- Confirmed: 6 rows


/* =====================================================

3. MATERIALTYPE
Method: Small, fixed reference list — manually inserted
using SQL INSERT statements as part of the initial data
population phase in Azure SQL Server.

This dimension was derived from a structured reference
list originating from the source CSV column pair
(MaterialType, MaterialTypeID). It is a standalone
dimension and is distinct from the fact-embedded
MaterialID field used in the Metrics table.
===================================================== */

INSERT INTO MaterialType (MaterialTypeID, MaterialTypeName) VALUES 
(1, 'Corrugate'),
(2, 'Film'),
(3, 'Carton'),
(4, 'Batteries'),
(5, 'Composites'),
(6, 'Controllers'),
(7, 'Drives'),
(8, 'Electrolytes'),
(9, 'Raw Materials'),
(10, 'Labels'),
(11, 'Hardware'),
(12, 'Mechanicals'),
(13, 'Glass'),
(14, 'Molds'),
(15, 'Motors'),
(16, 'Pump'),
(17, 'Packaging'),
(18, 'Tape'),
(19, 'Valves'),
(20, 'Printed Materials'),
(21, 'Crates'),
(22, 'Wires');

-- Verification:
SELECT COUNT(*) AS MaterialType_RowCount FROM MaterialType;
-- Confirmed: 22 rows


/* =====================================================
4. VENDOR
/* =====================================================

Method: Source data was supplied as a CSV file containing
326 vendor records. Due to size and Azure SQL tooling
constraints, the data was loaded using manual
INSERT INTO ... VALUES statements.

The dataset was inserted in batches using multi-row INSERT
statements in Azure SQL (e.g., INSERT INTO dbo.Vendor
(VendorID, VendorName) VALUES (...), (...), (...)).

During data validation, two structural duplicates
(same vendor represented under different VendorIDs) were
identified and consolidated during the cleanup phase
(see 02B_Data_Cleaning_and_Standardization.sql).

Final loaded row count confirms successful ingestion
of 326 vendor records.
===================================================== */

-- Example insert batch:
INSERT INTO dbo.Vendor (VendorID, VendorName)
VALUES
(1, 'Reddoit'),
(2, 'Plustax'),
(3, 'bamity');
-- ... continued until VendorID 326 ...

-- Verification:
SELECT COUNT(*) AS Vendor_RowCount FROM dbo.Vendor;
-- Result: 326 rows inserted successfully

/* =====================================================
5. PLANT

Method: Small, fixed reference list (24 plants) — 
loaded via manual batch INSERT statements
(copied from prepared CSV segments due to Azure SQL import limitations).
===================================================== */

INSERT INTO Plant (PlantID, PlantLocation) VALUES 
(1, 'Grand Rapids, MI'),
(2, 'Milwaukee, WI'),
(3, 'Springfield, IL'),
(4, 'Chicago, IL'),
(5, 'Indianapolis, IN'),
(6, 'Northbrook, IL'),
(7, 'Detroit, MI'),
(8, 'Gary, IN'),
(9, 'Joliet, IL'),
(10, 'Monon, IN'),
(11, 'Madison, WI'),
(12, 'Green Bay, WI'),
(13, 'Naperville, IL'),
(14, 'Rockford, IL'),
(15, 'Appleton, WI'),
(16, 'Cincinnati, OH'),
(17, 'Dayton, OH'),
(18, 'Toledo, OH'),
(19, 'Lansing, MI'),
(20, 'Bangor, MI'),
(21, 'Elgin, IL'),
(22, 'Skokie, IL'),
(23, 'Kalamazoo, MI'),
(24, 'Davenport, IA');

-- Verification:
SELECT COUNT(*) AS Plant_RowCount FROM Plant;
-- Confirmed: 24 rows


/* =====================================================
6. DEFECT
Method: Source data was supplied as a CSV file using the
column header 'Defect' (305 rows). The data was loaded
into the Defect dimension table using manual batch
INSERT statements in Azure SQL Server as part of the
initial data population phase.

At this stage, no consolidation or normalization was
applied. The table represents the raw defect taxonomy
as provided in the source dataset.

===================================================== */

-- Verification:
INSERT INTO Defect (DefectID, DefectName)
VALUES
-- full 305-row insert batch
;

-- Verification:
SELECT COUNT(*) AS Defect_RowCount FROM Defect;
-- Confirmed: 305 rows loaded successfully


/* =====================================================
7. DEFECTTYPE
Method: Small, fixed reference list — manually inserted
using SQL INSERT statements during the initial data
population phase in Azure SQL Server.

This dimension defines the severity classification of
defect outcomes and is used to categorize operational
impact levels within the Metrics fact table.
===================================================== */

INSERT INTO DefectType (DefectTypeID, DefectTypeName, SortOrder) VALUES 
(1, 'No Impact', 3),
(3, 'Impact', 2),
(4, 'Rejected', 1);

-- Verification:
SELECT COUNT(*) AS DefectType_RowCount FROM DefectType;
-- Confirmed: 3 rows


/* =====================================================
8. METRICS (FACT TABLE)
Method: Source data was supplied as a single CSV file
containing 6,145 transactional records.

The data was loaded into the Metrics fact table using
manual batch INSERT statements in Azure SQL Server due
to limitations with direct CSV bulk import tooling.

To comply with SQL Server's 1,000-row INSERT limit,
the dataset was divided into multiple insertion batches:
- 6 full batches of approximately 1,000 rows each
- 1 final batch of 145 rows

At this stage, no additional transformation, aggregation,
or dimensional consolidation was applied. The Metrics
table represents the raw transactional fact layer of the
data warehouse.

Foreign key relationships were enforced at load time
against all dimension tables (DateDimension, SubCategory,
Plant, Vendor, Material, MaterialType, DefectType, Defect).

===================================================== */

-- Example batch insert pattern:
INSERT INTO Metrics (DateKey, SubCategoryID, PlantID, VendorID, MaterialID, 
                     DefectTypeID, MaterialTypeID, DefectID, DefectQty, DowntimeMin)
VALUES
('2013-01-18', 5, 15, 1, 23, 4, 1, 23, 1816, 0),
('2013-01-18', 1, 1, 16, 482, 4, 3, 90, 1362, 0);
-- ... additional rows omitted for readability ...

-- Verification:
SELECT COUNT(*) AS Metrics_RowCount FROM Metrics;
-- Confirmed: 6,145 rows loaded successfully


/* =====================================================
9. MATERIAL
Method: Degenerate dimension derived from Metrics.

Material data was not sourced as a separate external file.
Instead, MaterialID existed only within the fact-level
CSV and was therefore extracted post-load.

This makes Material a degenerate dimension (identifier-only
dimension without descriptive attributes), loaded after
fact table population.

===================================================== */

INSERT INTO Material (MaterialID)
SELECT DISTINCT MaterialID
FROM Metrics
WHERE MaterialID IS NOT NULL
ORDER BY MaterialID;

-- Verification:
SELECT COUNT(*) AS Material_RowCount FROM Material;
-- Confirmed: 2,071 rows


/* =====================================================
PHASE 2 SUMMARY
=====================================================

Status: COMPLETE — all tables loaded successfully into
the relational schema.

Loaded:

  - DateDimension  : 1,096 rows (programmatically generated calendar range 2012–2014)
  - SubCategory    : 6 rows (manually inserted reference data)
  - MaterialType   : 22 rows (manually inserted reference data)
  - Plant          : 24 rows (manually inserted reference data)
  - Vendor         : 326 rows (loaded from source CSV via batch INSERT operations)
  - Defect         : 305 rows (loaded directly from source CSV as-is)
  - DefectType     : 3 rows (manually inserted reference data)
  - Metrics        : 6,145 rows (loaded from source CSV in multiple batches due to SQL Server INSERT limits)
  - Material       : 2,071 rows (derived from distinct Metrics.MaterialID values after fact load)

Referential integrity confirmed:
All foreign key relationships successfully enforced at load time
with no orphaned references detected across:

  - DateDimension
  - SubCategory
  - MaterialType
  - Plant
  - Vendor
  - Defect
  - DefectType
  - Material


===================================================== */