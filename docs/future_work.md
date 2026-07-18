# Future Work

## Overview

Although the current project demonstrates a complete end-to-end analytics pipeline, several extensions could further improve its realism, predictive performance, and production readiness.

---

# 1. Time-Based Purchase Prediction

The current project predicts purchaser-like behaviour using features and labels aggregated over the same historical observation period.

A more realistic production approach would use:

Observation Window

↓

Feature Engineering

↓

Prediction Window

This would transform the task into genuine future purchase prediction.

---

# 2. Customer Lifetime Value

Instead of predicting only whether a visitor purchases, future work could estimate:

- Customer Lifetime Value (CLV)
- Expected future revenue
- Long-term profitability

Marketing decisions could then optimise expected value rather than conversion probability alone.

---

# 3. Recommendation Systems

Behavioural features could be combined with recommendation algorithms such as:

- Matrix factorisation
- Neural collaborative filtering
- Sequential recommendation models

This would enable personalised product recommendations.

---

# 4. Uplift Modelling

The current model predicts purchase likelihood.

A more advanced approach would predict:

Who will purchase because they receive a campaign?

rather than

Who is likely to purchase anyway?

Uplift modelling directly estimates incremental treatment effects.

---

# 5. Real-Time Feature Store

Current feature engineering is batch-oriented.

Future work could implement:

- Kafka
- Spark Streaming
- Feature Store
- Online inference

allowing visitors to be scored within seconds of new interactions.

---

# 6. Production Deployment

Potential deployment architecture:

Clickstream

↓

Streaming Pipeline

↓

Feature Store

↓

REST API

↓

Prediction Service

↓

CRM Platform

↓

Marketing Automation

---

# 7. Deep Learning

Future models could include:

- Deep Neural Networks
- Transformer architectures
- Sequence models
- Temporal attention models

These approaches could better capture complex browsing sequences.

---

# 8. Explainability

Additional explainability techniques could include:

- Counterfactual explanations
- Individual Conditional Expectation
- Local surrogate models
- Fairness auditing

---

# 9. Customer Journey Analytics

Future work could model complete customer journeys including:

- Session transitions
- Navigation paths
- Funnel progression
- Multi-touch attribution

---

# 10. Business Optimisation

Future optimisation objectives may include:

- Dynamic budget allocation
- Marketing mix optimisation
- Reinforcement learning
- Adaptive campaign scheduling

---

# Final Thoughts

This project establishes a strong production-inspired foundation while leaving numerous opportunities for future research and industrial deployment.

Many of these extensions represent active areas of research in product analytics and applied machine learning.