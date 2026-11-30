/* =====================================================
PHASE 1: DATA WAREHOUSE ARCHITECTURE (STAR SCHEMA)
===================================================== */

/* =====================================================
FACT TABLE
===================================================== */
CREATE TABLE Metrics (
    RecordID INT IDENTITY(1,1) PRIMARY KEY,
    DateKey DATE NULL,
    SubCategoryID INT NULL,
    PlantID INT NULL,
    VendorID INT NULL,
    MaterialID INT NULL,
    DefectTypeID INT NULL,
    MaterialTypeID INT NULL,
    DefectID INT NULL,
    DefectQty INT NULL,
    DowntimeMin INT NULL
);

/* =====================================================
DIMENSION TABLES
===================================================== */

CREATE TABLE DateDimension (
    DateKey DATE PRIMARY KEY,
    Year INT,
    MonthNumber INT,
    Week INT,
    MonthName NVARCHAR(10)
);

CREATE TABLE SubCategory (
    SubCategoryID INT PRIMARY KEY,
    SubCategoryName NVARCHAR(100),
    Category NVARCHAR(100)
);

CREATE TABLE Material (
    MaterialID INT PRIMARY KEY
);

CREATE TABLE MaterialType (
    MaterialTypeID INT PRIMARY KEY,
    MaterialTypeName NVARCHAR(100)
);

CREATE TABLE Vendor (
    VendorID INT PRIMARY KEY,
    VendorName NVARCHAR(255)
);

CREATE TABLE Plant (
    PlantID INT PRIMARY KEY,
    PlantLocation NVARCHAR(255)
);


CREATE TABLE Defect (
    DefectID INT PRIMARY KEY,
    DefectName NVARCHAR(255)
);

CREATE TABLE DefectType (
    DefectTypeID INT PRIMARY KEY,
    DefectTypeName NVARCHAR(100),
    SortOrder INT
);



/* =====================================================
FOREIGN KEYS 
===================================================== */
ALTER TABLE Metrics ADD CONSTRAINT FK_Metrics_Date FOREIGN KEY (DateKey) REFERENCES DateDimension(DateKey);
ALTER TABLE Metrics ADD CONSTRAINT FK_Metrics_SubCategory FOREIGN KEY (SubCategoryID) REFERENCES SubCategory(SubCategoryID);
ALTER TABLE Metrics ADD CONSTRAINT FK_Metrics_Plant FOREIGN KEY (PlantID) REFERENCES Plant(PlantID);
ALTER TABLE Metrics ADD CONSTRAINT FK_Metrics_Vendor FOREIGN KEY (VendorID) REFERENCES Vendor(VendorID);
ALTER TABLE Metrics ADD CONSTRAINT FK_Metrics_Material FOREIGN KEY (MaterialID) REFERENCES Material(MaterialID);
ALTER TABLE Metrics ADD CONSTRAINT FK_Metrics_MaterialType FOREIGN KEY (MaterialTypeID) REFERENCES MaterialType(MaterialTypeID);
ALTER TABLE Metrics ADD CONSTRAINT FK_Metrics_Defect FOREIGN KEY (DefectID) REFERENCES Defect(DefectID);
ALTER TABLE Metrics ADD CONSTRAINT FK_Metrics_DefectType FOREIGN KEY (DefectTypeID) REFERENCES DefectType(DefectTypeID);

/* =====================================================
PERFORMANCE INDEXES 
===================================================== */
CREATE INDEX IX_Metrics_DateKey ON Metrics(DateKey);
CREATE INDEX IX_Metrics_VendorID ON Metrics(VendorID);
CREATE INDEX IX_Metrics_PlantID ON Metrics(PlantID);
CREATE INDEX IX_Metrics_DefectID ON Metrics(DefectID);
CREATE INDEX IX_Metrics_MaterialID ON Metrics(MaterialID);
CREATE INDEX IX_Metrics_SubCategoryID ON Metrics(SubCategoryID);