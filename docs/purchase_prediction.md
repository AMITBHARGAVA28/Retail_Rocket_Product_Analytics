# Purchase Prediction using Clickstream Behaviour

## Executive Summary

This project develops an end-to-end machine learning system for predicting customer purchase propensity using behavioural clickstream data from the RetailRocket e-commerce dataset.

The objective is not simply to build a highly accurate classifier, but to demonstrate how historical behavioural data can be transformed into actionable business intelligence capable of supporting targeted marketing campaigns, customer prioritisation, and revenue optimisation.

The complete workflow includes:

- construction of a visitor-level analytical feature store,
- behavioural feature engineering,
- rigorous feature auditing,
- comparison of multiple machine learning algorithms,
- probability calibration,
- explainable AI using SHAP,
- campaign lift analysis,
- and deployment-oriented business recommendations.

More than **2.7 million clickstream events** were aggregated into behavioural profiles for **1.41 million visitors**, producing one of the largest projects in this portfolio.

The final HistGradientBoosting model achieved:

| Metric | Value |
|---------|-------|
| ROC-AUC | **0.9992** |
| PR-AUC | **0.9355** |
| Precision | **87.1%** |
| Recall | **79.5%** |
| Brier Score | **0.0018** |

Business evaluation demonstrated that targeting only the highest-ranked **1% of visitors captured over 91% of purchasers**, providing approximately **92× lift** compared with random targeting.

---

# 1. Business Problem

Most e-commerce websites have millions of visitors but only a small fraction complete purchases.

Marketing budgets are limited.

Sending promotions to every visitor is expensive and often ineffective.

The objective is therefore to identify visitors with the highest purchase propensity so that marketing resources can be allocated more efficiently.

Typical applications include:

- personalised promotions,
- checkout reminders,
- cart recovery,
- recommendation systems,
- prioritised customer outreach,
- CRM segmentation,
- lifecycle marketing.

Rather than predicting demand at product level, this project focuses on **visitor-level purchase propensity**.

---

# 2. Dataset

The project uses the publicly available RetailRocket clickstream dataset.

Dataset size:

- 2.76 million behavioural events
- 1.41 million unique visitors
- approximately 417,000 unique products
- 4 months of behavioural history

Each interaction belongs to one of three event types:

- view
- add-to-cart
- transaction

The original clickstream records were transformed into a visitor-level analytical feature store through SQL aggregation pipelines.

---

# 3. Feature Engineering

A production-style feature engineering pipeline was developed to convert raw clickstream events into behavioural descriptors.

The final feature store contains **31 engineered variables** covering multiple behavioural dimensions.

Feature groups include:

## Browsing behaviour

- total views
- unique products viewed
- unique categories viewed

## Session behaviour

- total sessions
- average events per session
- average session duration
- maximum session duration

## Purchase intent

- total cart events
- carts per active day
- view-to-cart rate

## Temporal behaviour

- active days
- observed lifetime
- recency

## Visitor characteristics

- repeat visitor
- average product availability
- missing availability indicator

Each feature was validated through automated quality checks including:

- missing-value assessment,
- leakage detection,
- datatype verification,
- distribution analysis.

Direct leakage variables such as completed purchases and transaction counts were removed before modelling.

---

# 4. Modelling Strategy

Purchase prediction is formulated as a binary classification problem.

Target variable:

```
1 = Visitor completed at least one purchase
0 = No purchase
```

The dataset is highly imbalanced.

Purchase rate:

0.83%

Approximately

1 purchaser per 119 non-purchasers.

To ensure fair model comparison:

- stratified train-test split,
- identical preprocessing,
- common evaluation metrics,
- probability calibration,
- identical random seed.

---

# 5. Model Development

Six models were evaluated.

| Model |
|---------|
| Dummy Classifier |
| Weighted Logistic Regression |
| Unweighted Logistic Regression |
| Decision Tree |
| HistGradientBoosting |
| XGBoost |

Evaluation metrics:

- Accuracy
- Precision
- Recall
- F1-score
- ROC-AUC
- PR-AUC
- Brier Score

Because of severe class imbalance, **PR-AUC** was treated as the primary evaluation metric.

---

# 6. Model Performance

| Model | PR-AUC |
|---------|---------|
| Dummy | 0.008 |
| Weighted Logistic Regression | 0.697 |
| Logistic Regression | 0.734 |
| Decision Tree | 0.739 |
| XGBoost | 0.918 |
| HistGradientBoosting | **0.936** |

HistGradientBoosting achieved the strongest overall performance.

Final metrics:

| Metric | Value |
|---------|---------|
| Accuracy | 99.73% |
| Precision | 87.06% |
| Recall | 79.52% |
| F1 | 83.12% |
| ROC-AUC | 0.9992 |
| PR-AUC | 0.9355 |
| Brier Score | 0.0018 |

The model substantially outperformed both logistic regression and decision-tree baselines while remaining computationally efficient.

---

# 7. Threshold Optimisation

Rather than relying on the default probability threshold of 0.5, threshold sensitivity was analysed to understand the precision-recall trade-off.

Lower thresholds maximise purchaser capture.

Higher thresholds improve campaign precision.

This enables organisations to choose operating points based on campaign objectives rather than purely statistical performance.

---

# 8. Lift and Campaign Analysis

Business value was evaluated using cumulative gains and lift curves.

Results demonstrate highly concentrated purchaser behaviour.

Key findings:

Top 0.5%

- captures nearly 60% of purchasers

Top 1%

- captures over 91% of purchasers

Top 2%

- captures over 99% of purchasers

Top 5%

- captures virtually every purchaser

Compared with random targeting:

Top 1%

≈92× lift

This indicates that marketing resources can be focused on a very small subset of visitors while still reaching the overwhelming majority of potential purchasers.

---

# 9. Campaign Economics

Illustrative campaign simulations were performed under different assumptions regarding campaign cost and incremental response.

The analysis shows diminishing returns as campaign size increases.

Under the illustrative assumptions:

Top 1% produced the highest expected profit.

Larger campaigns captured few additional purchasers while substantially increasing communication costs.

This demonstrates that campaign capacity should be optimised rather than maximised.

---

# 10. Model Explainability

Understanding why predictions are made is essential for operational deployment.

Two complementary explainability techniques were used.

## Permutation Importance

Measures the reduction in predictive performance when individual features are randomly shuffled.

Most influential variables:

- average events per session
- total views
- total sessions
- maximum session duration

## SHAP

SHAP provides visitor-level explanations for every prediction.

Global SHAP importance confirmed the same dominant behavioural signals identified through permutation importance.

The two importance rankings showed strong agreement (Spearman correlation = 0.756).

Local SHAP explanations demonstrated that purchaser predictions arise from combinations of behavioural signals rather than single variables.

---

# 11. Behavioural Insights

Several consistent behavioural patterns emerged.

Purchasers typically exhibit:

- multiple browsing sessions,
- higher within-session engagement,
- longer browsing sessions,
- stronger progression from viewing to cart activity.

Conversely, visitors with extensive browsing but weak engagement often resemble non-purchasers despite generating many page views.

These observations suggest that behavioural quality is more informative than raw browsing volume.

---

# 12. Business Recommendations

The model is intended to operate as a ranking engine rather than a binary classifier.

Recommended prioritisation:

| Tier | Visitors |
|---------|----------|
| Tier 1 | Top 0.5% |
| Tier 2 | Top 1% |
| Tier 3 | Top 2% |
| Tier 4 | Top 5% |

Example interventions include:

High engagement

→ personalised recommendations

Strong cart behaviour

→ checkout reminders

Long browsing sessions

→ proactive assistance

Repeated browsing without purchase

→ improved discovery and product recommendations

Campaign effectiveness should always be validated using randomised A/B testing.

---

# 13. Limitations

Several important limitations should be acknowledged.

The behavioural features and purchase labels originate from the same historical observation window.

Accordingly, the model identifies purchaser-like behavioural patterns rather than forecasting purchases in a strictly future prediction window.

The project also assumes simplified campaign economics because transaction margins, advertising costs, and customer lifetime value are unavailable.

Finally, the dataset represents a single historical e-commerce platform and may not generalise directly to all retail settings.

---

# 14. Future Work

Potential extensions include:

- temporal purchase forecasting,
- customer lifetime value prediction,
- recommendation systems,
- survival analysis for purchase timing,
- online learning,
- streaming feature stores,
- real-time inference APIs,
- uplift modelling for campaign optimisation.

---

# Conclusion

This project demonstrates a complete production-inspired machine learning workflow, beginning with raw clickstream data and ending with deployable business recommendations.

Across more than **2.7 million behavioural events**, the project integrates:

- SQL data engineering,
- behavioural feature engineering,
- customer analytics,
- predictive modelling,
- explainable AI,
- campaign optimisation,
- and decision support.

Rather than optimising predictive accuracy alone, the project focuses on translating machine learning into measurable business value through interpretable models and operational targeting strategies.

The resulting system provides a scalable framework for prioritising marketing resources, improving customer engagement, and supporting data-driven decision making in e-commerce environments.