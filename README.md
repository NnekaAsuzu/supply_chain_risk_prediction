# Supply Chain Risk Prediction & Inventory Optimization

## Table of Contents
- [Supply Chain Risk Prediction \& Inventory Optimization](#supply-chain-risk-prediction--inventory-optimization)
  - [Table of Contents](#table-of-contents)
  - [Objective](#objective)
  - [Business Problem](#business-problem)
  - [Dataset](#dataset)
  - [Methodology](#methodology)
    - [Data Engineering \& ETL](#data-engineering--etl)
    - [Feature Engineering](#feature-engineering)
    - [Problem Formulation](#problem-formulation)
  - [Pipeline / Architecture](#pipeline--architecture)
  - [Modeling Strategy](#modeling-strategy)
    - [Baseline Model](#baseline-model)
    - [Primary Model](#primary-model)
    - [Benchmarking \& Model Comparison (AutoML vs Manual Modeling)](#benchmarking--model-comparison-automl-vs-manual-modeling)
    - [Model Selection](#model-selection)
  - [Deployment](#deployment)
  - [Tech Stack](#tech-stack)
  - [Project Workflow](#project-workflow)
  - [Deliverables](#deliverables)
  - [Results \& Impact](#results--impact)
  - [Current Status](#current-status)
  - [Limitations](#limitations)
  - [Next Steps](#next-steps)
  - [📂 Folder Structure](#-folder-structure)

---

## Objective
Develop an end-to-end machine learning system to predict high-risk supplier delays and enable proactive inventory optimization through real-time decision support.

---

## Business Problem
Supply chain disruptions and supplier delays lead to stockouts, increased costs, and operational inefficiencies.

**Key questions addressed:**
- Which suppliers are most likely to cause delivery delays?
- How can supplier risk be quantified using historical performance data?
- How can predictive insights improve inventory planning decisions?
- Can machine learning models reliably identify high-risk shipments in advance?

---

## Dataset

- **Source:** Microsoft Power BI Supplier Quality Sample dataset  
- **Data Type:** Supplier performance, defect logs, and production downtime metrics  
- **Size:** 6,145 raw records → 5,952 cleaned records after data quality processing  

**Data Preparation Highlights:**
- Designed a cloud-based relational data model (fact + dimension tables) in Azure SQL  
- Ingested data in controlled batches to handle platform constraints  
- Performed data quality audit:
  - Removed 1,000+ duplicate records (~16% of dataset) using CTE + ROW_NUMBER()
  - Validated zero null values in critical fields
  - Verified no invalid negative values in downtime or defect quantities  

**Result:** High-quality, analysis-ready dataset ensuring accurate downstream modeling and insights  




---

## Methodology

### Data Engineering & ETL
- Integrated multi-source supply chain data into Azure SQL  
- Performed data validation (null checks, duplicate removal, anomaly detection)  
- Created reusable SQL views for ML pipelines  

### Feature Engineering
- Historical Lead Time Variance  
- Supplier Reliability Index  
- Average delay per supplier  
- Late delivery frequency  
- Aggregated supplier performance metrics  

### Problem Formulation
- Binary classification: High-risk vs Low-risk supplier delay  
- Target variable defined using business threshold on delay duration  

---

## Pipeline / Architecture
Azure SQL → Data Validation & Feature Engineering → Python ML Pipeline → Logistic Regression (Baseline) → XGBoost Model → Azure AutoML Benchmark → Model Selection → Azure ML Deployment → Power BI Dashboard

---

## Modeling Strategy

### Baseline Model
- Logistic Regression for initial benchmark performance  

### Primary Model
- XGBoost classifier to capture non-linear relationships  
- Tuned for precision-recall trade-offs to prioritize high-risk detection  

### Benchmarking & Model Comparison (AutoML vs Manual Modeling)

- Developed manual models in Python (Logistic Regression and XGBoost) to establish baseline and optimized performance  
- Used Azure AutoML to benchmark multiple algorithms and automated hyperparameter tuning  

**Comparison Approach:**
- Evaluated Logistic Regression (baseline), XGBoost (manual), and AutoML-selected models  
- Compared performance using:
  - F1-score  
  - AUC  
  - Recall (priority metric for high-risk detection)

**Key Insight:**
- AutoML served as a validation layer to ensure the manually developed XGBoost model was not suboptimal  
- Final model selection balanced performance, interpretability, and business relevance  

### Model Selection
- Selected the best-performing model based on evaluation metrics and operational requirements  
- Ensured robustness through iterative testing and validation  

---

## Deployment

- Trained and managed models using Azure Machine Learning  
- Deployed via **Azure ML Managed Endpoints** for real-time predictions  
- Integrated outputs into Power BI dashboards  

**Output:**
- Supplier risk probability score (0–1)  
- Real-time high-risk supplier identification  

---

## Tech Stack
Python, Scikit-learn, XGBoost, Azure SQL, Azure Machine Learning, Power BI, Git/GitHub  

---

## Project Workflow

| Phase | Task | Status | Deliverable |
|------|------|--------|-------------|
| Phase 1 | Data engineering & validation | Completed | Clean SQL dataset |
| Phase 2 | Feature engineering | Completed | ML-ready dataset |
| Phase 3 | Model development | Completed | Logistic + XGBoost |
| Phase 4 | AutoML benchmarking | Completed | Model comparison |
| Phase 5 | Deployment | In Progress | Azure endpoint |
| Phase 6 | Dashboard integration | In Progress | Power BI dashboard |

---

## Deliverables
- Supplier risk classification model  
- Feature-engineered supply chain dataset  
- Azure ML deployed endpoint  
- Power BI “Risk Command Center” dashboard  

---

## Results & Impact
- Enabled early identification of high-risk supplier delays  
- Improved inventory planning through predictive insights  
- Reduced stockout risk via proactive decision-making  
- Provided centralized visibility into supplier performance  

---

## Current Status
Phase 5 – Deployment & Dashboard Integration (In Progress)

---

## Limitations
- Model performance depends on data quality and feature completeness  
- External disruptions (e.g., global supply shocks) not explicitly modeled  
- Threshold definition for “high-risk” may require business tuning  

---

## Next Steps
1. Improve model recall for high-risk supplier detection  
2. Integrate real-time data pipelines  
3. Enhance Power BI dashboard with alerting system  
4. Incorporate cost-based optimization for inventory decisions  

---

## 📂 Folder Structure

```text
supply_chain_risk_prediction/
│
├── 📁 data/           # Raw and processed supply chain datasets
├── 📁 notebooks/      # EDA, modeling, and experimentation
├── 📁 scripts/        # Data processing and ML pipelines
├── 📁 models/         # Trained and exported models
├── 📁 deployment/     # Azure ML deployment scripts
├── 📁 dashboard/      # Power BI files and reports
├── 📁 diagrams/       # Architecture diagrams
├── README.md          # Project documentation
└── requirements.txt   # Dependencies