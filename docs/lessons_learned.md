# Lessons Learned

## Overview

This project was designed not only to build a machine learning model but also to understand the complete lifecycle of a modern analytics project—from raw data ingestion to business recommendations.

Several important technical and practical lessons emerged during development.

---

# 1. Data Engineering Matters More Than Algorithms

The largest proportion of project effort was spent preparing data rather than training models.

Tasks included:

- SQL warehouse design
- Cleaning
- Aggregation
- Feature engineering
- Data validation

Model development became substantially easier once reliable analytical datasets had been created.

---

# 2. Feature Engineering Drives Performance

The greatest improvements came from behavioural feature engineering rather than increasingly complex algorithms.

Features describing:

- browsing intensity
- session structure
- repeat engagement
- cart progression

proved considerably more informative than raw event counts.

---

# 3. Class Imbalance Changes Model Evaluation

The purchase rate was below 1%.

Consequently:

Accuracy alone was misleading.

Precision-Recall AUC became a much more informative evaluation metric than ROC-AUC.

This project reinforced the importance of choosing evaluation metrics that align with business objectives.

---

# 4. Business Value Is Different from Statistical Performance

The highest-scoring model is not necessarily the most useful operational model.

Campaign simulations demonstrated that business constraints such as marketing budget, campaign capacity, and customer contact costs strongly influence deployment decisions.

Machine learning should therefore optimise business outcomes rather than predictive metrics alone.

---

# 5. Explainability Builds Trust

SHAP and permutation importance demonstrated that the model relied on intuitive behavioural signals rather than arbitrary patterns.

Explainability increases confidence in model deployment and facilitates communication with non-technical stakeholders.

---

# 6. Production Thinking Changes Project Design

Building the project as a production-inspired system influenced decisions throughout development.

Instead of isolated notebooks, the project included:

- SQL warehouse
- Feature store
- Documentation
- Model persistence
- Reproducible pipelines

This approach more closely reflects industrial data science workflows.

---

# 7. Documentation Is Part of the Product

Technical work has little impact if it cannot be understood.

Writing architecture documentation, feature engineering guides, and business recommendations significantly improved the overall quality of the repository.

Good documentation transforms a notebook into a portfolio project.

---

# 8. Every Model Has Limitations

The project also highlighted several limitations.

Most importantly:

The behavioural features and purchase labels originate from the same historical observation window.

Therefore, the current model should be interpreted as identifying purchaser-like behavioural patterns rather than predicting future purchases in a strictly temporal setting.

Understanding these limitations is essential for responsible deployment.

---

# Final Reflection

This project provided practical experience across the complete data science lifecycle:

- Data engineering
- Feature engineering
- Machine learning
- Explainable AI
- Business analytics
- Technical documentation

More importantly, it reinforced that successful data science projects combine technical rigour with clear communication and business relevance.

The resulting repository represents not only a predictive modelling exercise but also a production-inspired analytics platform suitable for demonstrating industry-ready data science skills.