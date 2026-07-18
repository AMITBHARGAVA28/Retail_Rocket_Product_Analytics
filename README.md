![Python](https://img.shields.io/badge/Python-3.11-blue)
![scikit-learn](https://img.shields.io/badge/scikit--learn-1.5-orange)
![XGBoost](https://img.shields.io/badge/XGBoost-2.1-green)
![MySQL](https://img.shields.io/badge/MySQL-Database-blue)
![SHAP](https://img.shields.io/badge/Explainability-SHAP-red)
![License](https://img.shields.io/badge/License-MIT-lightgrey)

# RetailRocket Product Analytics & Purchase Prediction Platform

> An end-to-end product analytics and machine learning pipeline built on **2.76 million e-commerce clickstream events**, demonstrating production-style data engineering, customer analytics, purchase prediction, explainable AI, and business decision support.

---

## Project Overview

Modern e-commerce platforms generate millions of customer interactions every day. Turning this behavioural data into actionable business intelligence requires much more than training a machine learning model.

This project demonstrates a complete analytics workflow inspired by real-world product analytics and data science teams.

Starting from raw clickstream events, the project builds a scalable visitor-level feature store, segments customers based on behavioural patterns, predicts purchase propensity using multiple machine learning models, explains model decisions using SHAP, and translates predictions into campaign optimisation strategies with measurable business impact.

The objective is not only to predict purchases accurately, but to demonstrate how machine learning can support business decision-making in production environments.

---

# Dataset

**RetailRocket E-commerce Dataset**

- **2,756,101 clickstream events**
- **1,407,580 unique visitors**
- **~417,000 products**
- Approximately **4 months** of browsing history

Event types:

- Product View
- Add to Cart
- Transaction

The raw clickstream data was transformed into a visitor-level analytical feature store through SQL-based aggregation pipelines.

---

# Project Architecture

```
Raw Clickstream Events
        │
        ▼
MySQL Data Warehouse
        │
        ▼
Feature Engineering Pipeline
        │
        ▼
Visitor Feature Store
        │
 ┌──────┴────────┐
 ▼               ▼
Customer      Purchase
Segmentation  Prediction
 │               │
 └──────┬────────┘
        ▼
Business Intelligence
        │
        ▼
Campaign Decision Support
```

---

# Project Workflow

## 1. Data Engineering

Designed a production-inspired analytics warehouse using MySQL.

Built:

- Raw tables
- Staging tables
- Dimension tables
- Fact tables
- Analytics marts

Generated a visitor-level behavioural feature store containing **31 engineered features**.

---

## 2. Customer Segmentation

Behavioural clustering was performed using MiniBatch K-Means.

Final solution:

**5 customer personas**

- Casual Visitors
- Loyal Browsers
- High-Intent Explorers
- Purchasers
- Bounce Visitors

The resulting segments provide interpretable behavioural groups suitable for CRM and marketing applications.

---

## 3. Purchase Prediction

Multiple machine learning algorithms were evaluated.

Models compared:

- Dummy Classifier
- Weighted Logistic Regression
- Logistic Regression
- Decision Tree
- HistGradientBoosting
- XGBoost

Evaluation focused on imbalanced classification using:

- ROC-AUC
- PR-AUC
- Precision
- Recall
- F1-score
- Brier Score

---

# Final Model Performance

**Selected Model**

HistGradientBoostingClassifier

| Metric | Value |
|---------|------:|
| ROC-AUC | **0.9992** |
| PR-AUC | **0.9355** |
| Precision | **87.1%** |
| Recall | **79.5%** |
| F1-score | **83.1%** |
| Brier Score | **0.0018** |

The HistGradientBoosting model achieved the strongest balance between ranking performance, calibration, and business utility.

---

# Business Impact

The model was evaluated as a ranking engine for targeted marketing campaigns.

### Top-ranked visitors

| Visitors Targeted | Purchasers Captured | Lift |
|------------------:|-------------------:|------:|
| Top 0.5% | 59.8% | 119.6× |
| Top 1% | **91.6%** | **91.6×** |
| Top 2% | 99.1% | 49.5× |
| Top 5% | 100% | 20× |

Instead of contacting every visitor, organisations can focus on a very small proportion of high-value visitors while capturing nearly all potential purchasers.

Illustrative campaign simulations further demonstrated that targeting the **top 1%** of visitors produced the highest expected profit under the assumed campaign economics.

---

# Explainable AI

Model predictions were interpreted using multiple explainability techniques.

Global explanations:

- Permutation Importance
- SHAP Feature Importance
- Partial Dependence Analysis

Local explanations:

- SHAP Waterfall Plots
- Visitor-level Prediction Analysis

Permutation importance and SHAP rankings showed strong agreement (**Spearman correlation = 0.756**), increasing confidence in the behavioural signals identified by the model.

The dominant predictors included:

- Total Views
- Average Events per Session
- Total Sessions
- Maximum Session Duration

---

# Repository Structure

```
RetailRocket-Product-Analytics/

README.md

docs/
│
├── architecture.md
├── feature_engineering.md
├── customer_segmentation.md
├── purchase_prediction.md
├── business_recommendations.md
├── lessons_learned.md
└── future_work.md

images/

models/

notebooks/
│
├── 01_data_engineering.ipynb
├── 02_feature_store.ipynb
├── 03_customer_segmentation.ipynb
└── 04_purchase_prediction.ipynb

sql/

src/

requirements.txt
```

---

# Technologies

### Data Engineering

- MySQL
- SQL
- Pandas
- PyArrow

### Machine Learning

- Scikit-Learn
- HistGradientBoosting
- XGBoost

### Explainability

- SHAP
- Permutation Importance
- Partial Dependence

### Visualisation

- Matplotlib

---

# Documentation

Detailed documentation is available in the **docs/** directory.

| Document | Description |
|-----------|-------------|
| architecture.md | End-to-end system architecture |
| feature_engineering.md | Visitor feature engineering pipeline |
| customer_segmentation.md | Behavioural clustering methodology |
| purchase_prediction.md | Machine learning workflow |
| business_recommendations.md | Campaign optimisation strategy |
| lessons_learned.md | Technical reflections |
| future_work.md | Planned project extensions |

---

# Key Learnings

This project demonstrates how to build an end-to-end analytics system that combines:

- Data Engineering
- Feature Engineering
- Customer Analytics
- Machine Learning
- Explainable AI
- Campaign Optimisation
- Business Decision Support

Rather than focusing solely on predictive performance, the project emphasises translating behavioural data into actionable business insights.

---

# Future Improvements

Potential extensions include:

- Real-time feature engineering
- Streaming inference
- Customer Lifetime Value prediction
- Recommendation systems
- Uplift modelling
- Time-based purchase forecasting
- Online learning
- Production deployment with APIs

---

# License

This repository is intended for educational and portfolio purposes.