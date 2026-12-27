# 📊 Customer Lifetime Value (CLV) & Cohort Retention Financial Modeling

**Behavioral retention modeling (*Cohort Analysis*), RFM segmentation, and financial valuation (*Historical CLV & Pareto 80/20*) across ~100,000 Olist e-commerce transactions to optimize marketing budget allocation.**

📄 **[View Full Dashboard Report (PDF)](assets/Olist_Executive_Dashboard.pdf)** | 📓 **[Jupyter Notebook](notebooks/01_clv_and_financial_analysis.ipynb)** | 🗄️ **[SQL Queries](sql/)**

![Python](https://img.shields.io/badge/Python-3776AB?style=flat-square&logo=python&logoColor=white)
![SQLite](https://img.shields.io/badge/SQL-003B57?style=flat-square&logo=sqlite&logoColor=white)
![Pandas](https://img.shields.io/badge/Pandas-150458?style=flat-square&logo=pandas&logoColor=white)
![Power BI](https://img.shields.io/badge/Power_BI-F2C811?style=flat-square&logo=powerbi&logoColor=black)

---

## 🖼️ Executive Dashboard Preview

### 1. Executive Revenue & RFM Overview
![Executive Revenue Overview](assets/page1_executive_overview.png)

### 2. Monthly Cohort Retention & Decay Analysis
![Monthly Cohort Retention Analysis](assets/page2_cohort_retention.png)

---

## 💡 Key Business Findings & Recommendations

- **96%+ One-Time Buyers (*Post-Purchase Cliff*):** Customer retention drops sharply from 100% (Month 0) to **~0.45% in standard cohorts** (5.45% overall average including the Dec-2016 outlier), confirming a predominantly one-time buyer base → *Recommendation:* Trigger automated second-order discount vouchers 14–30 days post-delivery.
- **High Revenue Concentration (Pareto Principle):** A small share of **Champions & Loyal** customers drives the majority of net revenue with significantly higher AOV → *Recommendation:* Allocate a dedicated *free-shipping loyalty tier* for high-value customers in top regions (**SP, RJ, MG**).
- **Rapid Acquisition Growth & *At-Risk* Win-Back Opportunity:** Monthly cohort size grew steadily through late 2017 (peaking during Black Friday), while high-spending historical buyers turning inactive (`recency > 180 days`) represent a prime reactivation pool → *Recommendation:* Launch personalized product bundling campaigns targeting high-frequency repeat categories (`health_beauty`, `bed_bath_table`).

---

## ⚙️ End-to-End Data Pipeline & Key Features

| Stage | Tools & Scripts | Summary |
| :--- | :--- | :--- |
| **1. Data Cleaning** | `SQL` (`01_data_cleaning_and_modeling.sql`) | Joined 6 relational tables, filtered `delivered` orders, prevented Cartesian fan-out (`ROW_NUMBER`), & trimmed incomplete final month (`<= 2018-08-31`). |
| **2. Cohort & RFM** | `SQL` (`02_cohort_retention_analysis.sql`, `03_rfm_segmentation.sql`) | Computed *Cohort Index* (Months 0–12), *Net Revenue Retention*, & R, F, M scores (`NTILE(5)`). |
| **3. Financial Model** | `Python` (`01_clv_and_financial_analysis.ipynb`) | Mapped 5 business RFM segments, calculated *Historical CLV & AOV*, validated Pareto (80/20) curve, & exported clean tables to `data/processed/`. |
| **4. Visualization** | `Power BI` | 2-page executive dashboard featuring *KPI Summary Cards*, *RFM & Pareto Breakdown*, *Cohort Retention Heatmap*, *Retention Decay Curve*, and *Monthly Cohort Size Trend*. |

---

## 🚀 Quick Start

1. **Clone & Install:**
   ```bash
   git clone [https://github.com/ellaagatha/olist-clv-cohort-analysis.git](https://github.com/ellaagatha/olist-clv-cohort-analysis.git)
   cd olist-clv-cohort-analysis
   pip install -r requirements.txt
2. **Prepare Data:** Download the [Olist E-Commerce Dataset (Kaggle)](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and place the 6 CSV files (`orders`, `customers`, `order_items`, `order_payments`, `products`, `category_translation`) into `data/raw/`.
3. **Run Pipeline:** Open `notebooks/01_clv_and_financial_analysis.ipynb` in VS Code and click **Run All** to generate the 3 BI-ready CSV datasets in `data/processed/`.
