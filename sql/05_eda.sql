/* =================================================================
PHASE 5: EXPLORATORY DATA ANALYSIS (EDA)
================================================================= */


OBJECTIVE:
Transform raw manufacturing metrics into actionable business 
intelligence to identify risks in supply chain and operations,
and establish the statistical baseline for ML feature selection.

================================================================= */

/* =====================================================
SECTION 0: DATA PROFILING (BASELINE DISTRIBUTION SUMMARY)

Business Purpose:
Establish the statistical baseline of the two primary business
measures (DowntimeMin and DefectQty) before performing deeper
exploratory analysis.

This profiling step evaluates:
- Central tendency (Mean, Median)
- Dispersion (Standard Deviation)
- Range (Minimum, Maximum)
- Distribution shape (P95 and P99 percentiles)

These statistics help determine whether the data is normally
distributed, identify skewness and potential outliers, and
guide later decisions regarding anomaly detection,
aggregation methods, and machine learning feature engineering.
===================================================== */

SELECT
    'DowntimeMin' AS Metric,
    AVG(CAST(DowntimeMin AS FLOAT)) AS Mean,
    STDEV(CAST(DowntimeMin AS FLOAT)) AS StDev,
    MIN(DowntimeMin) AS MinVal,
    MAX(DowntimeMin) AS MaxVal,
    (
        SELECT DISTINCT
            PERCENTILE_CONT(0.5)
            WITHIN GROUP (ORDER BY CAST(DowntimeMin AS FLOAT))
            OVER ()
        FROM Metrics_Clean
    ) AS Median,
    (
        SELECT DISTINCT
            PERCENTILE_CONT(0.95)
            WITHIN GROUP (ORDER BY CAST(DowntimeMin AS FLOAT))
            OVER ()
        FROM Metrics_Clean
    ) AS P95,
    (
        SELECT DISTINCT
            PERCENTILE_CONT(0.99)
            WITHIN GROUP (ORDER BY CAST(DowntimeMin AS FLOAT))
            OVER ()
        FROM Metrics_Clean
    ) AS P99
FROM Metrics_Clean

UNION ALL

SELECT
    'DefectQty' AS Metric,
    AVG(CAST(DefectQty AS FLOAT)) AS Mean,
    STDEV(CAST(DefectQty AS FLOAT)) AS StDev,
    MIN(DefectQty) AS MinVal,
    MAX(DefectQty) AS MaxVal,
    (
        SELECT DISTINCT
            PERCENTILE_CONT(0.5)
            WITHIN GROUP (ORDER BY CAST(DefectQty AS FLOAT))
            OVER ()
        FROM Metrics_Clean
    ) AS Median,
    (
        SELECT DISTINCT
            PERCENTILE_CONT(0.95)
            WITHIN GROUP (ORDER BY CAST(DefectQty AS FLOAT))
            OVER ()
        FROM Metrics_Clean
    ) AS P95,
    (
        SELECT DISTINCT
            PERCENTILE_CONT(0.99)
            WITHIN GROUP (ORDER BY CAST(DefectQty AS FLOAT))
            OVER ()
        FROM Metrics_Clean
    ) AS P99
FROM Metrics_Clean;


/* =====================================================
RESULT (CONFIRMED VIA LIVE QUERY)

Metric        Mean        StDev        Min   Max     Median   P95      P99
---------------------------------------------------------------------------
DowntimeMin   23.24       76.34         0     999      0      100      360
DefectQty     9166.46     30585.98      0   487,008    445   42,582   139,439.86


KEY FINDINGS

1. Both variables show strong right-skewed distributions.
   The mean is significantly higher than the median, indicating
   the presence of extreme high-value observations.

2. DowntimeMin:
   - Median = 0 minutes → most production events had no downtime
   - P95 = 100 minutes → 5% of events exceed 100 minutes downtime
   - Max = 999 minutes → extreme operational disruption cases exist

3. DefectQty:
   - Median = 445 units → typical defect volume is relatively low
   - P95 = 42,582 units → heavy tail behavior in defect distribution
   - Max = 487,008 units → rare but extreme defect events

4. High standard deviations confirm extreme variability in both metrics.

EDA IMPLICATIONS

• Median is more representative than mean due to skewness.

• Extreme values are not errors by default — they may represent
  real catastrophic production failures.

• Strong skewness supports later use of:
  - Outlier detection
  - Log transformation (especially for DefectQty)
  - Robust modeling techniques
===================================================== */


/* =====================================================
SECTION 1 —  Outlier & Distribution Analysis
===================================================== */

/* =====================================================
SECTION 1A: DefectQty Outlier Audit

Purpose:
Identify extreme values in DefectQty to understand the
upper-tail behavior of the distribution.

This analysis supports:
- Outlier detection and assessment of skewness
- Feature engineering decisions (e.g., IsExtremeEvent flag)
- Transformation strategies (e.g., log scaling)
- Understanding variability in production defect volumes

Important:
This section only explores extreme values. It does NOT
modify, remove, or validate data quality beyond magnitude
inspection.
===================================================== */

SELECT TOP 10 
    RecordID,
    DateKey,
    PlantID,
    VendorID,
    DefectID,
    DefectQty
FROM Metrics_Clean
ORDER BY DefectQty DESC;


/* =====================================================
RESULT (CONFIRMED VIA LIVE QUERY)

Top 10 High-Volume Defect Observations:

RecordID | DateKey     | PlantID | VendorID | DefectID | DefectQty
--------------------------------------------------------------------
14962    | 2014-07-13  | 6       | 70       | 25       | 487,008
18278    | 2013-04-24  | 3       | 2        | 29       | 445,000
15191    | 2014-06-12  | 7       | 53       | 109      | 439,660
15290    | 2014-06-03  | 13      | 19       | 166      | 436,791
14431    | 2014-09-14  | 23      | 11       | 25       | 427,200
15059    | 2014-06-30  | 20      | 182      | 151      | 406,011
14384    | 2014-09-16  | 21      | 104      | 265      | 399,860
14664    | 2014-08-30  | 18      | 118      | 227      | 384,480
16294    | 2014-01-29  | 11      | 4        | 25       | 378,250
13448    | 2014-11-24  | 22      | 36       | 53       | 365,612


KEY INTERPRETATION

1. These observations represent extreme upper-tail values in
   the DefectQty distribution and are significantly higher than
   the dataset median (~445), consistent with the skewness observed in Section 0.

2. The magnitude gap between typical values and these extreme
   values indicates high variability in production defect severity.

3. Each record in this top 10 sample is unique based on RecordID.
   No duplicate records are observed within this subset.

4. These observations are retained for analysis because they:
   - Represent rare high-impact production events
   - Contain important signal for predictive modeling
   - Influence variance and overall distribution behavior


MODEL IMPLICATIONS

- Upper-tail observations may be flagged using percentile-based
  thresholds (e.g., P95 or P99) for potential feature engineering.

- Log transformation (e.g., log(DefectQty + 1)) may be considered
  during modeling to reduce the impact of extreme skewness.

- Robust modeling approaches (e.g., tree-based models or models
  less sensitive to outliers) are recommended due to high variance
  in the target distribution.
===================================================== */


/* =====================================================
SECTION 1B: Downtime Anomaly Detection (3-sigma rule)

Purpose:
Identify extreme downtime events using a statistical
threshold (Mean + 3 Standard Deviations) on the cleaned dataset.

This helps to:
- Detect rare high-severity downtime incidents
- Validate tail behavior in operational disruptions
- Support feature engineering (e.g., IsExtremeDowntime flag)
- Compare against distribution-based thresholds (P95/P99)

Method:
- Uses 3-sigma rule (Mean + 3*StdDev)
- Applied consistently on Metrics_Clean
===================================================== */

SELECT *
FROM Metrics_Clean
WHERE DowntimeMin > (
    SELECT 
        AVG(CAST(DowntimeMin AS FLOAT)) 
        + (3 * STDEV(CAST(DowntimeMin AS FLOAT)))
    FROM Metrics_Clean
)
ORDER BY DowntimeMin DESC;


/* =====================================================
RESULT (EXTREME DOWNTIME EVENTS)

Observations:
- Multiple records with DowntimeMin = 999 (maximum observed value)
- Additional high values: 960, 840, 748, 724, etc.

These represent the extreme upper tail of the distribution.

KEY INTERPRETATION

1. These are statistically rare events under the 3-sigma rule.

2. The presence of multiple 999 values suggests:
   - either capped reporting values, OR
   - true maximum downtime recording system limit

3. The distribution is highly right-skewed, meaning:
   - Mean is not representative of typical downtime
   - Median or P95 is more reliable for baseline operations

4. These observations are NOT removed because:
   - They may reflect real production failures
   - They carry important operational risk information
   - They are useful for predictive maintenance models

EDA IMPLICATIONS

• Create feature: IsExtremeDowntime (0/1)
• Consider log transformation for modeling
• Compare against P95/P99 thresholds for validation
===================================================== */


/* =====================================================
SECTION 2: EDA SUMMARY TRANSITION (FROM STATISTICS TO DRIVERS)


Purpose:
Having established that the dataset is highly skewed and contains
significant outliers (Sections 0–1), we now shift from statistical
characterization to business-driven analysis.

This section does NOT contain analytical queries.
We now move into:
- Material risk
- Plant performance
- Vendor risk
- Defect impact

This moves the analysis from "data behavior" to "business drivers".
===================================================== */

/* =====================================================
DATA MODEL NOTE (GLOBAL CONTEXT)

Metrics table operates at event-level grain
(1 row = 1 defect event)

This ensures:
- COUNT(*) = number of incidents
- SUM(DefectQty) = total affected units
- SUM(DowntimeMin) = total operational loss
===================================================== */


/* =====================================================
GRANULARITY CLARIFICATION

Metrics table is not pre-aggregated at plant, vendor,
or material level.

All KPIs are derived dynamically using GROUP BY logic
at query time.
===================================================== */


/* =====================================================
SECTION 3: OPERATIONAL RISK DRIVERS (MAIN BUSINESS SECTION)
===================================================== */


/* =====================================================
SECTION 3A: EXECUTIVE KPI OVERVIEW (SYSTEM HEALTH SNAPSHOT)

Business Purpose:
Provides a high-level operational summary of system-wide
defect activity, production loss, and severity intensity.
===================================================== */

SELECT 
    COUNT(*) AS Total_Events,
    SUM(DefectQty) AS Total_Defects,
    SUM(DowntimeMin) AS Total_Downtime_Minutes,
    
    ROUND(AVG(CAST(DowntimeMin AS FLOAT)), 2) AS Avg_Downtime_Minutes,
    ROUND(AVG(CAST(DefectQty AS FLOAT)), 2) AS Avg_Defects_Per_Event

FROM Metrics_Clean;


/* =====================================================
SYSTEM-WIDE KPI RESULT SUMMARY

- Total Events: 5,952
- Total Defects: 54,558,796
- Total Downtime: 138,341 minutes
- Average Downtime per Event: 23 minutes
- Average Defects per Event: 9,166 units
===================================================== */


/* =====================================================
SYSTEM-WIDE KPI INTERPRETATION (BUSINESS INSIGHT)

These results represent the cleaned operational dataset
after data quality processing and deduplication.

Key Insights:

- 5,952 defect events were recorded, indicating a slight
  reduction from the raw dataset. This confirms that
  duplicate or invalid records were successfully removed.

- Over 54.5 million defect units were impacted, showing that
  defects still occur at large batch scale even after cleaning.

- Total downtime of 138,341 minutes confirms sustained
  operational disruption across the system.

- Average downtime per event (~23 minutes) suggests that
  most incidents are relatively short-lived, indicating
  effective recovery or containment processes.

- Average defect size (~9,166 units per event) confirms that
  failures typically affect large production batches rather
  than isolated units.

Overall Insight:
Data cleaning reduced noise in event frequency but did NOT
change the underlying operational risk profile of the system.
===================================================== */

/* =====================================================
SECTION 3B: MATERIAL RISK ANALYSIS
(Operational Impact by Material Category)

Business Question:
Which material categories contribute the most downtime,
and how does defect volume compare to downtime impact?

Purpose:
Identify high-risk material types driving production loss
and distinguish between frequency vs severity effects.

DATA NOTE:
All analysis uses Metrics_Clean to ensure:
- Deduplicated event-level records
- Validated defect and downtime values
===================================================== */


/* =====================================================
1. MATERIAL CATEGORY ANALYSIS
===================================================== */

SELECT
    mt.MaterialTypeName,
    SUM(m.DowntimeMin) AS Total_Downtime,
    SUM(m.DefectQty) AS Total_Defect_Quantity
FROM Metrics_Clean m
JOIN MaterialType mt 
    ON m.MaterialTypeID = mt.MaterialTypeID
GROUP BY mt.MaterialTypeName
ORDER BY Total_Downtime DESC;


/* =====================================================
RESULT SUMMARY (INTERPRETED OUTPUT)

Top Material Categories by Downtime:

1. Corrugate        → 52,726 mins | 2,208,438 defects
2. Raw Materials    → 23,568 mins | 13,218,621 defects
3. Carton           → 12,869 mins | 7,923,317 defects
4. Film             → 8,608 mins  | 7,017,127 defects
5. Controllers      → 8,555 mins  | 4,171,910 defects

Lower Impact Categories:
- Valves, Wires, Crates, Packaging, Printed Materials → ~0 downtime

/* =====================================================
BUSINESS INSIGHT (KEY TAKEAWAY)

The analysis highlights an important relationship between
defect quantity and production downtime.

Key Findings:

- Raw Materials recorded the highest defect quantity
  (13.2 million units), but did not generate the highest
  production downtime.

- Corrugate generated the greatest downtime
  (52,726 minutes), despite having substantially fewer
  defective units than Raw Materials.

This indicates that a larger number of defects does not
necessarily result in greater production disruption.

Instead, the operational impact of a material depends on
both:
- the number of defects that occur, and
- how much downtime each defect event creates.

Additional Observation:

Several material categories (Valves, Wires, Crates,
Packaging, and Printed Materials) recorded little or no
downtime, suggesting these materials either have minimal
operational impact or that defects are typically resolved
before they interrupt production.

Management Implication:

Reducing overall defect volume is important, but the
greatest operational improvements are likely to come from
addressing material categories that cause the longest
production interruptions, such as Corrugate.
===================================================== */

//* -----------------------------------------------------
2. MATERIAL ID RISK RANKING

Business Question:
Which specific material IDs create the highest operational risk?

Purpose:
Identify individual materials that contribute the greatest
production disruption by evaluating three dimensions of risk:

- Frequency (number of breakdown events)
- Total operational impact (total downtime)
- Severity (average downtime per breakdown)
----------------------------------------------------- */

SELECT TOP 5
    m.MaterialID,
    mt.MaterialTypeName,
    COUNT(*) AS Times_Broken,
    SUM(m.DowntimeMin) AS Total_Minutes_Lost,
    ROUND(AVG(CAST(m.DowntimeMin AS FLOAT)), 2) AS Avg_Minutes_Per_Break
FROM Metrics_Clean m
JOIN MaterialType mt
    ON m.MaterialTypeID = mt.MaterialTypeID
GROUP BY
    m.MaterialID,
    mt.MaterialTypeName
HAVING COUNT(*) > 5
ORDER BY Total_Minutes_Lost DESC;


/* =====================================================
RESULT SUMMARY

Top 5 Highest-Risk Material IDs

1. Material 456  (Corrugate)
   - 46 breakdowns
   - 2,369 minutes lost
   - Average: 51.50 minutes per breakdown

2. Material 935 (Raw Materials)
   - 12 breakdowns
   - 2,023 minutes lost
   - Average: 168.58 minutes per breakdown

3. Material 185 (Raw Materials)
   - 17 breakdowns
   - 1,982 minutes lost
   - Average: 116.59 minutes per breakdown

4. Material 1041 (Corrugate)
   - 30 breakdowns
   - 1,872 minutes lost
   - Average: 62.40 minutes per breakdown

5. Material 346 (Carton)
   - 19 breakdowns
   - 1,792 minutes lost
   - Average: 94.32 minutes per breakdown
===================================================== */


/* =====================================================
BUSINESS INSIGHT (KEY TAKEAWAY)

The analysis shows that operational risk is driven by
different failure patterns.

High-Frequency Risk
-------------------
Material 456 (Corrugate) experienced the highest number
of breakdowns (46), creating recurring production
interruptions that accumulated the greatest total downtime.

High-Severity Risk
------------------
Material 935 (Raw Materials) failed much less frequently
(12 events), but each failure caused an average of
168.58 minutes of downtime—the highest among the top
materials.

This demonstrates that operational risk cannot be measured
using a single metric.

Some materials create risk because they fail often,
while others create risk because each individual failure
is extremely disruptive.

Operational decisions should therefore consider:

• Breakdown frequency
• Total downtime generated
• Average downtime per breakdown

rather than relying on incident counts alone.
===================================================== */


/* =====================================================
PORTFOLIO TAKEAWAY

This analysis illustrates a multi-dimensional approach to
risk assessment commonly used in manufacturing and supply
chain analytics.

Rather than ranking materials solely by defect frequency,
the analysis combines frequency, cumulative impact, and
failure severity to identify the most critical operational
risks.

This enables maintenance and supply chain teams to
prioritize:

• High-frequency materials for process improvement and
  preventive quality initiatives.

• High-severity materials for engineering investigation,
  supplier review, and preventive maintenance.

Using multiple KPIs provides a more complete picture of
operational risk and supports better resource allocation.
===================================================== */



/* -----------------------------------------------------
SECTION 3C: PLANT PERFORMANCE & QUALITY CONTROL

1. PLANT DOWNTIME ANALYSIS

Business Question:
Which manufacturing plants contribute the most production
downtime?

Purpose:
Evaluate operational performance across manufacturing
facilities by comparing:

- Event frequency
- Total downtime
- Average downtime per event

This helps identify plants that should be prioritized for
process improvement, maintenance, or quality initiatives.
----------------------------------------------------- */

SELECT
    p.PlantLocation,
    COUNT(*) AS Total_Events,
    SUM(m.DowntimeMin) AS Total_Downtime,
    ROUND(AVG(CAST(m.DowntimeMin AS FLOAT)), 2) AS Avg_Downtime
FROM Metrics_Clean m
JOIN Plant p
    ON m.PlantID = p.PlantID
GROUP BY
    p.PlantLocation
ORDER BY
    Total_Downtime DESC;


/* =====================================================
RESULT SUMMARY

The cleaned dataset ranked all manufacturing facilities
using three operational performance indicators:

• Total Events
• Total Downtime
• Average Downtime per Event

Top Operational Findings

Highest Total Downtime
----------------------
1. Springfield, IL
   - 385 events
   - 17,296 minutes lost
   - Average: 44.92 minutes per event

2. Cincinnati, OH
   - 316 events
   - 14,805 minutes lost
   - Average: 46.85 minutes per event

3. Monon, IN
   - 420 events
   - 11,964 minutes lost
   - Average: 28.49 minutes per event


Highest Event Frequency
-----------------------
1. Indianapolis, IN
   - 877 events
   - 11,305 minutes lost
   - Average: 12.89 minutes per event

2. Chicago, IL
   - 867 events
   - 4,946 minutes lost
   - Average: 5.70 minutes per event

3. Detroit, MI
   - 422 events
   - 11,458 minutes lost
   - Average: 27.15 minutes per event


Highest Average Downtime per Event
----------------------------------
1. Joliet, IL
   - 34 events
   - Average: 115.41 minutes per event

2. Skokie, IL
   - 130 events
   - Average: 69.63 minutes per event

3. Kalamazoo, MI
   - 49 events
   - Average: 65.27 minutes per event
===================================================== */


/* =====================================================
BUSINESS INSIGHT (KEY TAKEAWAY)

The analysis reveals that manufacturing plants exhibit
different operational risk profiles.

High-Frequency / Low-Severity Plants
------------------------------------
Plants such as Indianapolis and Chicago experience a high
number of production incidents, but each incident results
in relatively short downtime.

This pattern may indicate:
- frequent minor process interruptions,
- routine quality issues,
- or equipment problems that are resolved quickly.


Low-Frequency / High-Severity Plants
------------------------------------
Facilities such as Joliet, Skokie, and Kalamazoo report
far fewer incidents, but each event results in substantial
production downtime.

This pattern may indicate:
- major equipment failures,
- extended maintenance activities,
- complex production recovery,
- or critical process bottlenecks.


High Overall Operational Risk
-----------------------------
Springfield represents the greatest overall operational
risk because it combines:

• a relatively high number of incidents (385), and
• the highest total downtime (17,296 minutes).

Unlike plants that perform poorly on only one metric,
Springfield experiences both frequent and costly
production disruptions, making it the highest priority
candidate for operational improvement.
===================================================== */


/* =====================================================
PORTFOLIO TAKEAWAY

Plant performance should be evaluated using multiple
operational KPIs rather than a single measurement.

A comprehensive assessment combines:

• Event frequency
• Total downtime
• Average downtime per event

Together, these metrics distinguish facilities with
recurring operational inefficiencies from those that
experience infrequent but highly disruptive failures.

This multi-dimensional approach supports better
maintenance planning, resource allocation, and continuous
improvement across manufacturing operations.
===================================================== */


/* -----------------------------------------------------
2. PLANT DETECTION RATE KPI

Business Question:
Which manufacturing plants successfully identify quality
issues before they result in production stoppages?

Purpose:
Measure the effectiveness of each facility's quality
control and early detection processes.

KPI Definition:
Detection Rate (%) =
(Early Catches / Total Issues) × 100

Interpretation:
- Higher Detection Rate = More issues identified before
  production is disrupted.
- Lower Detection Rate = More issues escalate into
  production stoppages.
----------------------------------------------------- */

SELECT
    p.PlantLocation,
    COUNT(*) AS Total_Issues,
    SUM(CASE WHEN m.DowntimeMin = 0 THEN 1 ELSE 0 END) AS Early_Catches,
    SUM(CASE WHEN m.DowntimeMin > 0 THEN 1 ELSE 0 END) AS Production_Stops,
    ROUND(
        CAST(SUM(CASE WHEN m.DowntimeMin = 0 THEN 1 ELSE 0 END) AS FLOAT)
        / COUNT(*) * 100,
        2
    ) AS Detection_Rate_Percentage
FROM Metrics_Clean m
JOIN Plant p
    ON m.PlantID = p.PlantID
GROUP BY
    p.PlantLocation
ORDER BY
    Detection_Rate_Percentage DESC;


/* =====================================================
RESULT SUMMARY

The Detection Rate KPI measures how effectively each plant
identifies defects before they cause production downtime.

Top Performing Plants
---------------------

Appleton, WI
- 19 Issues
- 19 Early Catches
- 0 Production Stops
- Detection Rate: 100.00%

Lansing, MI
- 99 Issues
- 97 Early Catches
- 2 Production Stops
- Detection Rate: 97.98%

Grand Rapids, MI
- 203 Issues
- 193 Early Catches
- 10 Production Stops
- Detection Rate: 95.07%

These facilities successfully prevent the vast majority of
quality issues from escalating into production downtime.


Lowest Performing Plants
-------------------------

Springfield, IL
- 385 Issues
- 79 Early Catches
- 306 Production Stops
- Detection Rate: 20.52%

Rockford, IL
- 262 Issues
- 57 Early Catches
- 205 Production Stops
- Detection Rate: 21.76%

Detroit, MI
- 422 Issues
- 111 Early Catches
- 311 Production Stops
- Detection Rate: 26.30%

These facilities allow most quality issues to progress
into production interruptions before they are detected.
===================================================== */


/* =====================================================
BUSINESS INSIGHT (KEY TAKEAWAY)

The Detection Rate KPI highlights substantial differences
in quality control effectiveness across manufacturing
plants.

High-Performing Facilities
--------------------------
Plants such as Appleton, Lansing, and Grand Rapids detect
more than 95% of quality issues before production is
affected.

This suggests strong:

• inspection procedures
• preventive maintenance
• process monitoring
• quality assurance practices

Low-Performing Facilities
-------------------------
Springfield, Rockford, and Detroit detect fewer than
30% of issues before production stoppages occur.

In these plants, more than 70% of reported issues result
in production downtime, indicating reactive rather than
preventive quality management.

The contrast between the highest- and lowest-performing
plants demonstrates that operational performance depends
not only on defect frequency but also on how quickly
quality issues are identified and contained.
===================================================== */


/* =====================================================
RECOMMENDATION

Rather than applying broad corporate quality initiatives,
management should prioritize targeted knowledge transfer.

Recommended actions include:

• Benchmark the inspection and quality-control practices
  used by Appleton, Lansing, and Grand Rapids.

• Replicate successful preventive maintenance and
  early-detection processes at Springfield, Rockford,
  and Detroit.

• Monitor Detection Rate over time as a key operational
  KPI to evaluate continuous improvement initiatives.

Improving early detection can reduce production downtime,
increase manufacturing efficiency, and lower operational
costs.
===================================================== */


/* =====================================================
SECTION 3D: VENDOR RISK ANALYSIS (FREQUENCY VS SEVERITY RANKING)

Business Question:
Which vendors create the highest operational impact through
either frequent quality issues or severe production disruptions?

Logic:
This analysis evaluates vendor risk using two dimensions:
1. Frequency Risk → Total number of defect events
2. Severity Risk → Average downtime per defect event

Why this matters:
A vendor may appear “low risk” by volume but still cause
major operational disruption when failures occur.
===================================================== */


/* =====================================================
VENDOR RISK MODEL (FREQUENCY + SEVERITY SCORING)
===================================================== */

WITH VendorRankings AS (
    SELECT 
        v.VendorID,
        v.VendorName,

        COUNT(*) AS Total_Defects,

        ROUND(AVG(CAST(m.DowntimeMin AS FLOAT)), 2) AS Avg_Damage_Minutes,

        RANK() OVER (ORDER BY COUNT(*) DESC) AS Volume_Rank,
        RANK() OVER (ORDER BY AVG(CAST(m.DowntimeMin AS FLOAT)) DESC) AS Damage_Rank

    FROM Metrics_Clean m
    JOIN Vendor v 
        ON m.VendorID = v.VendorID

    GROUP BY 
        v.VendorID, 
        v.VendorName
)


SELECT *
FROM VendorRankings
WHERE Volume_Rank <= 5 
   OR Damage_Rank <= 5
ORDER BY Avg_Damage_Minutes DESC;


/* =====================================================
RESULT INTERPRETATION (UPDATED CLEAN DATASET)

High-Severity Vendors (Operationally Critical Failures):
- O-ace (Vendor 256): Avg 720 mins/break (Rank 1 severity)
- Donware (Vendor 320): Avg 375 mins/break (Rank 2 severity)
- White-high (Vendor 234): Avg 360 mins/break (Rank 3 severity)

Insight:
These vendors are associated with rare but extremely disruptive failures.
Even with very low incident counts, their impact per failure is extremely high.

High-Frequency Vendors (Recurring Quality Issues):
- Reddoit (Vendor 1): 706 incidents (Rank 1 volume)
- Xx-way (Vendor 9): 402 incidents (Rank 2 volume)
- Quotelane (Vendor 4): 380 incidents (Rank 3 volume)
- Plustax (Vendor 2): 308 incidents
- Subdrill (Vendor 14): 251 incidents

Insight:
These vendors contribute to continuous operational friction
through repeated defects, increasing maintenance load and inefficiency.

=====================================================

BUSINESS INTERPRETATION

Two distinct supplier risk profiles emerge:

1. Severity-Risk Vendors
   - Low frequency, extremely high downtime per incident
   - Represent catastrophic failure risk
   - Require engineering review + supplier audits

2. Frequency-Risk Vendors
   - High recurrence of defects
   - Cause cumulative operational inefficiency
   - Require process standardization and quality enforcement

=====================================================

PORTFOLIO TAKEAWAY

A balanced supplier strategy should:
- Reduce catastrophic failures (severity risk)
- Reduce recurring defects (frequency risk)

Both are equally important:
Frequency affects cost efficiency,
Severity affects production continuity.
===================================================== */

/* -----------------------------------------------------
SECTION 3E: DEFECT IMPACT ANALYSIS (DEFECT CATEGORY DRIVERS)

Business Question:
Which defect categories are the primary drivers of production downtime?

Logic:
This analysis aggregates production incidents by defect category and evaluates operational impact using:
- Total downtime (sum of minutes lost)
- Average downtime per incident
- Maximum single-event downtime

Context Note:
Defect categories in this dataset are stored at the source level and are not further consolidated in this analysis layer.

This means:
- Some duplication or naming variation may still exist
- Results represent operational reality at the recorded granularity
- Interpretation should focus on patterns, not exact label precision
----------------------------------------------------- */

SELECT 
    d.DefectName,
    COUNT(*) AS Incident_Count,
    SUM(m.DowntimeMin) AS Total_Minutes_Lost,
    ROUND(AVG(CAST(m.DowntimeMin AS FLOAT)), 2) AS Avg_Downtime,
    MAX(m.DowntimeMin) AS Longest_Single_Shutdown
FROM Metrics_Clean m
JOIN Defect d 
    ON m.DefectID = d.DefectID
GROUP BY d.DefectName
HAVING COUNT(*) > 5
ORDER BY Total_Minutes_Lost DESC;

/*
RESULT INTERPRETATION SUMMARY

Top Operational Downtime Drivers:
1. Bad Seams              - 16,278 mins (433 incidents)
2. Warped                 - 7,050 mins (160 incidents)
3. Misc                   - 5,881 mins (288 incidents)
4. Foreign Material       - 5,035 mins (203 incidents)
5. Gap Variation          - 4,800 mins (97 incidents)

Key Severity Observations (High Avg Downtime per Incident):
- Inside Scoring          - 271.25 mins/incident
- Odor                    - 249.75 mins/incident
- Defective Rims          - 214.50 mins/incident
- Film Not Intact         - 155.82 mins/incident
- Wrong material          - 122.89 mins/incident
- Contamination           - 100.36 mins/incident

Key Pattern Insight:

The analysis reveals two distinct operational risk patterns:

1. High-Frequency Defects
   - Examples: Bad Seams, Misc, Foreign Material
   - These generate large total downtime due to repeated occurrences
   - Represent systemic process or material quality issues

2. High-Severity Defects
   - Examples: Inside Scoring, Contamination, Wrong Material, Odor
   - Fewer incidents, but extremely high downtime per event
   - Indicate critical failures requiring deep root-cause analysis

Operational Insight:
Downtime impact is driven by BOTH frequency and severity.
Focusing only on incident count would underestimate rare but catastrophic failures.

Portfolio Takeaway:
A dual strategy is required:
- Reduce high-frequency defects through process control and standardization
- Mitigate high-severity defects through engineering fixes and material redesign

Expected Outcome:
Lower total downtime, improved production stability, and reduced risk of catastrophic line stoppages.
*/


/* =====================================================
SECTION 3F: RELATIONSHIP ANALYSIS (DEFECT vs DOWNTIME)
===================================================== */

-- Purpose:
-- This analysis explores the relationship between defect
-- quantity and production downtime at the transaction/event
-- level. Each row represents one cleaned production record
-- from the operational dataset.

SELECT
    DefectQty,
    DowntimeMin
FROM Metrics_Clean;

/*
-----------------------------------------------------
INTERPRETATION OF RESULTS (BASED ON FULL OUTPUT)
-----------------------------------------------------

1. Most records show ZERO downtime
-----------------------------------------------------
A large proportion of production records have
DowntimeMin = 0, indicating that many defect events do
not result in production stoppages. This suggests defects
are often resolved without interrupting operations,
possibly due to early detection, routine quality control,
or non-critical production issues.

2. High defect quantity does NOT guarantee downtime
-----------------------------------------------------
Examples observed in the dataset include records where:

- DefectQty = 131720 with 0 minutes of downtime
- DefectQty = 327520 with 0 minutes of downtime
- DefectQty = 59329 with both 0 and 420 minutes of downtime
- DefectQty = 53400 with downtime ranging from 0 to 60 minutes

These examples illustrate that even large defect quantities 
can be associated with little or no downtime, 
while similar defect quantities may also experience production interruptions.
This indicates that defect quantity alone does not consistently explain downtime.


3. Low or moderate defect quantities can cause significant downtime
-----------------------------------------------------

Examples observed in the dataset include records where:

- DefectQty = 15764 with 540 minutes of downtime
- DefectQty = 3293 with 240 minutes of downtime
- DefectQty = 227 with 180 minutes of downtime
- DefectQty = 1335 with downtime ranging from 0 to 480 minutes

These observations show that relatively small or moderate defect quantities
can be associated with substantial production interruptions.
This suggests that downtime severity is influenced by additional operational factors beyond defect volume,
 such as defect type, material category, plant conditions, or supplier characteristics.

/*

4. Downtime distribution is highly skewed
-----------------------------------------------------

Most production records report little or no downtime,
with the majority falling between 0 and 20 minutes.
Relatively few observations exceed 60 minutes, while
only a small number represent extreme production
interruptions ranging from approximately 480 to
999 minutes.

This distribution suggests that production operations
are generally stable for most events, with the majority
of issues resulting in limited operational impact.
However, the presence of a small number of extreme
downtime events highlights occasional high-impact
production disruptions that require further investigation.

EDA IMPLICATION:

The highly skewed downtime distribution suggests that
future modeling should account for rare but severe events.
Extreme downtime observations should be retained because
they may contain important predictive signals for
identifying operational failures.
-----------------------------------------------------
*/


-----------------------------------------------------
FINAL INSIGHT
-----------------------------------------------------
The transaction-level analysis does not show a strong
direct relationship between defect quantity and
production downtime. Both high- and low-volume defect
events are associated with a wide range of downtime
outcomes, suggesting that additional operational factors
influence production interruptions.

These findings indicate that defect quantity alone is
insufficient for predicting downtime severity. Additional
variables such as defect category, material type, plant
performance, and vendor history should be incorporated
during feature engineering and predictive modeling to
better identify operational risk drivers.

NOTE:
The conclusions presented above are based on exploratory
analysis of transaction-level observations. Formal
statistical testing, correlation analysis, or predictive
modeling would provide additional evidence regarding the
strength and importance of these relationships.

-----------------------------------------------------
*/

/* =====================================================
SECTION 3G: HIERARCHICAL RISK AGGREGATION (CATEGORY → SUBCATEGORY)
===================================================== */

-- Purpose:
-- This analysis aggregates operational risk across hierarchical levels
-- (Category → SubCategory) to identify where downtime and defects are concentrated.

SELECT 
    s.Category,
    s.SubCategoryName,
    SUM(m.DowntimeMin) AS Total_Downtime,
    SUM(m.DefectQty) AS Total_Defects
FROM Metrics_Clean m
JOIN SubCategory s 
    ON m.SubCategoryID = s.SubCategoryID
GROUP BY 
    s.Category, 
    s.SubCategoryName
ORDER BY 
    Total_Downtime DESC;

/*
-----------------------------------------------------
RESULT SUMMARY (AGGREGATED OUTPUT)

Category                 SubCategoryName               Total_Downtime   Total_Defects
--------------------------------------------------------------------------------------
Logistics                Logistics                    55,909           13,122,995
Mechanicals              Mechanicals                  34,208           16,989,072
Packaging                Packaging                    29,356           15,725,196
Goods & Services         Goods & Services             11,964           3,356,864
Materials & Components   Materials & Components        4,946           3,714,589
Electrical               Electrical                   1,958           1,650,080

-----------------------------------------------------

INTERPRETATION:

1. Logistics is the highest downtime driver
-----------------------------------------------------
- Highest total downtime (55,909 minutes)
- Indicates major operational disruption in movement, handling,
  or supply chain coordination activities.

2. Mechanicals has highest defect volume but lower downtime than Logistics
-----------------------------------------------------
- Very high defect count (16.9M)
- Suggests frequent issues, but lower per-event severity
- Indicates recurring but manageable mechanical inefficiencies

3. Packaging is a major dual-risk category
-----------------------------------------------------
- High defects (15.7M) and high downtime (29,356)
- Suggests both frequency and severity issues
- Likely a structural quality control weakness

4. Electrical is lowest contributor
-----------------------------------------------------
- Lowest downtime and defect totals
- Indicates relatively stable system performance

-----------------------------------------------------
FINAL INSIGHT
-----------------------------------------------------
Operational risk is not evenly distributed across categories.
Downtime impact is concentrated in Logistics and Packaging,
while Mechanicals drives high defect frequency with lower severity.
This suggests different mitigation strategies are required per category:
- Logistics → process reliability improvements
- Packaging → quality control strengthening
- Mechanicals → defect reduction efficiency focus
-----------------------------------------------------
*/

/* =====================================================
SECTION 4: TEMPORAL / TIME TREND ANALYSIS
===================================================== */

-- Purpose:
-- Identify trends in downtime over time and smooth volatility
-- using a 3-month rolling average.

SELECT 
    Year, 
    Month, 
    Monthly_Downtime,

    AVG(Monthly_Downtime) OVER (
        ORDER BY Year, Month 
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS Rolling_3Mo_Avg

FROM (
    SELECT 
        YEAR(DateKey) AS Year, 
        MONTH(DateKey) AS Month, 
        SUM(DowntimeMin) AS Monthly_Downtime
    FROM Metrics_Clean
    GROUP BY YEAR(DateKey), MONTH(DateKey)
) AS TrendData

ORDER BY Year, Month;

/*
RESULT (SUMMARY VIEW ONLY)

Key Monthly Downtime Range:
- Minimum observed monthly downtime: ~2,138 minutes
- Maximum observed monthly downtime: ~12,322 minutes

Key Pattern Observations:

1. 2013 (Baseline Stability Phase)
- Monthly downtime fluctuates within a moderate range (~2.1K to ~7.4K)
- Rolling average remains relatively stable with no sustained upward or downward trend
- Indicates a stable operational system with recurring variability but no structural degradation

2. Early 2014 (Volatile Transition Phase)
- Downtime becomes more inconsistent, alternating between dips (~3.5K–4.4K) and spikes (~6.5K–8.2K)
- Rolling average shows mild instability, reflecting inconsistent operational performance

3. Late 2014 (High Volatility + Stress Phase)
- Sharp spike in October (~12,322 minutes), the highest monthly downtime in the dataset
- Rolling average rises significantly, confirming sustained elevated system stress
- November–December remain high, indicating no full recovery by year-end

Final Insight:

- The system does NOT show a smooth seasonal pattern.
- Instead, it exhibits three behavioral phases:
  1. Stable baseline (2013)
  2. Transition instability (early 2014)
  3. High volatility and peak stress (late 2014)

- The rolling average clearly confirms that downtime pressure increases in late 2014,
  indicating emerging systemic or operational strain rather than random fluctuation.
*/

/* =====================================================
FINAL INSIGHT SUMMARY (BUSINESS TAKEAWAY)

Purpose:
Summarize the key findings from the exploratory data
analysis (EDA) and establish the analytical foundation
for feature engineering and predictive modeling.

This section consolidates insights from data profiling,
outlier analysis, operational risk assessment, and
time-trend analysis into a unified business perspective.
===================================================== */

/*
1. Data Distribution & Outliers
-----------------------------------------------------
Both DowntimeMin and DefectQty exhibit highly right-skewed
distributions with substantial variability and extreme
upper-tail values. Median values are more representative
than means, while the identified outliers appear to
represent genuine high-impact production events rather
than data quality issues.

These findings support retaining extreme observations
for subsequent predictive modeling.


2. Relationship Between Defects and Downtime
-----------------------------------------------------
Transaction-level analysis does not show a strong direct
relationship between defect quantity and production
downtime. High defect quantities may occur with little
or no downtime, while relatively small defect quantities
can still result in substantial production interruptions.

This suggests that production downtime is influenced by
multiple operational factors rather than defect volume
alone.


3. Material and Defect Risk
-----------------------------------------------------
Operational impact varies considerably across material
categories and defect types.

Corrugate contributes the greatest production downtime,
despite generating fewer defective units than Raw
Materials, while several defect categories create high
operational impact through either frequent occurrence or
high downtime severity.

These findings demonstrate that operational risk should
be evaluated using both frequency and severity metrics.


4. Plant Performance
-----------------------------------------------------
Manufacturing plants exhibit distinct operational risk
profiles.

Springfield, IL records the highest overall operational
impact due to its combination of high event frequency and
high total downtime, while detection-rate analysis
reveals substantial differences in quality-control
effectiveness across facilities.

These results support targeted operational improvements
at plant level rather than organization-wide interventions.


5. Vendor Risk Patterns
-----------------------------------------------------
Supplier risk follows two distinct operational patterns.

Some vendors generate frequent recurring quality issues
that contribute to cumulative operational inefficiency,
whereas others produce relatively few incidents but are
associated with severe production downtime when failures
occur.

Both frequency and severity should therefore be
considered when evaluating supplier performance.


6. Category-Level Operational Risk
-----------------------------------------------------
Operational risk is not evenly distributed across
business categories.

Logistics contributes the highest total production
downtime, Packaging exhibits both high downtime and
high defect volume, while Mechanicals generates large
defect volumes with comparatively lower downtime impact.

These findings indicate that different operational
categories require different improvement strategies.


7. Operational Trends
-----------------------------------------------------
Monthly downtime remains relatively stable throughout
2013, becomes more variable during early 2014, and
reaches its highest levels in late 2014.

The rolling three-month average confirms a period of
elevated operational stress rather than a consistent
seasonal pattern or steady long-term deterioration.


8. Overall System Behavior
-----------------------------------------------------
Production operations are generally stable for most
events, with the majority of production records
experiencing little or no downtime.

However, a relatively small number of extreme production
failures contributes disproportionately to total
operational loss, highlighting the importance of
identifying and managing rare but high-impact events.

/*
-----------------------------------------------------
FINAL BUSINESS TAKEAWAY
-----------------------------------------------------

Manufacturing performance is influenced by multiple
interacting factors, including material characteristics,
defect types, supplier behavior, plant operations,
business categories, and rare high-impact production
events rather than defect quantity alone.

The analysis demonstrates that operational risk is
concentrated in a relatively small number of severe
failures. Therefore, improving performance requires a
risk-based approach that prioritizes:

• High-frequency issues requiring process improvement
  and quality control actions.

• High-severity events requiring engineering
  investigation, supplier review, and preventive
  maintenance.

• High-risk suppliers, plants, and operational
  categories requiring targeted intervention.

These findings provide the analytical foundation for
feature engineering and predictive modeling by
identifying the key operational drivers associated with
production downtime and quality risk.
=====================================================
*/

/* =====================================================
SECTION 5: EDA CONCLUSION & FEATURE ENGINEERING READINESS

Purpose:
Summarize how the exploratory findings inform feature
engineering and predictive modeling.
===================================================== */

/*
The exploratory findings will now be translated into
machine learning-ready features.

The analysis identified several characteristics that
must be addressed during feature engineering:

• Highly skewed numerical variables requiring
  transformation.

• Extreme production events requiring severity indicators.

• Supplier, plant, material, and defect-level risk
  patterns requiring aggregated historical features.

• Nonlinear relationships between operational variables
  requiring models capable of capturing complex patterns.

Based on these findings, the following feature
engineering strategies will be implemented:

• Historical supplier performance features
• Plant-level operational metrics
• Material and defect category indicators
• Rolling downtime statistics
• Severity flags for extreme events
• Log-transformed variables
• Interaction features capturing combined operational risk

These engineered features convert the business insights
identified during EDA into measurable variables that can
be used for predictive modeling.

-----------------------------------------------------
TRANSITION TO NEXT PHASE
-----------------------------------------------------

The next phase creates the model-ready feature dataset
through the `vw_ML_Features` view, which will support
Power BI reporting, Python-based machine learning,
and Azure Machine Learning benchmarking.
=====================================================
*/