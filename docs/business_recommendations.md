# Business Recommendations

## Executive Summary

The purchase prediction model developed in this project is intended to support business decision-making rather than simply maximise predictive accuracy. Instead of treating every visitor equally, the model enables organisations to prioritise visitors according to their estimated purchase propensity and allocate marketing resources where they are expected to have the greatest impact.

The HistGradientBoosting model achieved excellent ranking performance, allowing the business to identify a small proportion of visitors that account for the majority of historical purchasers.

---

# Objectives

The model can support several business functions:

- Targeted marketing campaigns
- Customer relationship management (CRM)
- Checkout recovery
- Product recommendation systems
- Budget allocation
- Campaign prioritisation

Rather than replacing marketing expertise, the model acts as a decision-support tool that helps marketers determine whom to contact first.

---

# Recommended Targeting Strategy

The model should be used as a ranking system rather than a binary classifier.

Recommended operating tiers are shown below.

| Tier | Population | Recommended Action |
|------|-----------:|--------------------|
| Tier 1 | Top 0.5% | Premium personalised campaigns |
| Tier 2 | Top 1% | Core marketing audience |
| Tier 3 | Top 2% | Broader promotional campaigns |
| Tier 4 | Top 5% | Low-cost automated communication |
| Remaining Visitors | Bottom 95% | No targeted intervention unless triggered by another business rule |

The **Top 1%** represents the preferred default operating point.

It captures over **91% of purchasers** while requiring communication with only a very small proportion of visitors.

---

# Behaviour-Based Marketing Actions

Different behavioural patterns require different interventions.

## High Engagement Visitors

Characteristics

- Many browsing sessions
- Long session duration
- High interaction intensity

Recommended actions

- Personalised product recommendations
- Exclusive offers
- Premium promotions

---

## Cart-Oriented Visitors

Characteristics

- Strong view-to-cart progression
- Multiple cart events
- No completed purchase

Recommended actions

- Cart reminders
- Checkout incentives
- Inventory notifications

---

## Browsers

Characteristics

- High browsing activity
- Weak purchase intent

Recommended actions

- Improve product discovery
- Better recommendations
- Educational content

---

## Repeat Visitors

Characteristics

- Frequent return visits
- Long observation history

Recommended actions

- Loyalty programmes
- Membership offers
- Personalised discounts

---

# Campaign Capacity Planning

Model evaluation demonstrates that campaign size should be chosen according to business capacity rather than purely statistical thresholds.

Illustrative results:

| Target Size | Purchasers Captured |
|-------------|--------------------:|
| Top 0.5% | 59.8% |
| Top 1% | 91.6% |
| Top 2% | 99.1% |
| Top 5% | ~100% |

Increasing campaign size beyond the Top 1% produces diminishing returns.

---

# Deployment Workflow

A production deployment could follow the workflow below.

1. Refresh behavioural features daily or weekly.
2. Score every visitor.
3. Rank visitors by purchase propensity.
4. Assign visitors to campaign tiers.
5. Execute behavioural interventions.
6. Measure campaign outcomes.
7. Retrain the model periodically.

---

# A/B Testing

Model predictions alone cannot establish causal impact.

Every marketing intervention should be validated using controlled experiments.

Recommended experiment:

Treatment group

- receives campaign

Control group

- receives no campaign

Primary KPI

- Incremental conversion rate

Secondary KPIs

- Revenue per visitor
- Return on investment
- Customer retention
- Campaign cost

Only interventions producing positive incremental profit should be rolled out.

---

# Monitoring

A production system should continuously monitor:

- Missing data
- Feature drift
- Prediction drift
- Calibration
- PR-AUC
- Top-k capture
- Campaign ROI

Declining business performance should trigger model retraining.

---

# Practical Impact

This project illustrates how behavioural analytics can support practical business decisions.

Instead of contacting every visitor equally, organisations can prioritise the highest-value opportunities, reduce campaign costs, and improve customer engagement while maintaining interpretable decision-making.