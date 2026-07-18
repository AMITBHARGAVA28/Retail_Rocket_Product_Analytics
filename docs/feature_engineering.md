\# Feature Engineering

```mermaid
flowchart LR
    A[Raw Events] --> B[Session Construction]
    A --> C[Visitor Aggregation]
    D[Item Properties] --> C
    E[Category Hierarchy] --> C

    B --> F[Session Features]
    C --> G[Browsing Features]
    C --> H[Purchase Features]
    C --> I[Temporal Features]
    C --> J[Product and Category Features]

    F --> K[Visitor Feature Store]
    G --> K
    H --> K
    I --> K
    J --> K

    K --> L[31 Engineered Features]
```

\## Overview



Raw clickstream data captures every interaction between a visitor and an e-commerce platform. While this granular event data provides detailed information about customer activity, it is not directly suitable for machine learning algorithms.



The objective of the feature engineering pipeline is to transform millions of event-level records into a structured visitor-level feature store that captures meaningful behavioural characteristics while remaining computationally efficient.



The final feature store contains \*\*1,407,580 unique visitors\*\* represented by \*\*31 engineered behavioural features\*\*, serving as the foundation for customer segmentation, purchase prediction, and future analytical tasks.



\---



\# Engineering Philosophy



Rather than creating features arbitrarily, each variable was designed to quantify a specific aspect of customer behaviour.



The engineered features can be grouped into six behavioural dimensions:



\- Frequency

\- Breadth

\- Purchase Behaviour

\- Temporal Behaviour

\- Session Behaviour

\- Derived Behavioural Metrics



This structured approach improves interpretability while reducing redundancy between variables.



\---



\# Feature Engineering Pipeline



```

Raw Clickstream Events

&#x20;         │

&#x20;         ▼

Event Cleaning

&#x20;         │

&#x20;         ▼

Session Construction

&#x20;         │

&#x20;         ▼

Visitor Aggregation

&#x20;         │

&#x20;         ▼

Behavioural Feature Engineering

&#x20;         │

&#x20;         ▼

Feature Validation

&#x20;         │

&#x20;         ▼

Visitor Feature Store

```



\---



\# Frequency Features



Frequency features measure how often a visitor interacts with the platform.



These variables capture customer activity and repeat engagement.



| Feature | Description | Business Interpretation |

|----------|-------------|------------------------|

| total\_events | Total recorded interactions | Overall activity level |

| total\_sessions | Number of browsing sessions | Repeat visitation |

| active\_days | Number of unique active days | Customer consistency |

| observed\_lifetime\_days | Time between first and last activity | Customer lifespan |



Higher values generally indicate stronger customer engagement.



\---



\# Browsing Behaviour Features



Browsing features measure the diversity of customer exploration.



| Feature | Description | Business Interpretation |

|----------|-------------|------------------------|

| total\_views | Number of product views | Browsing intensity |

| unique\_products\_viewed | Unique products explored | Product discovery |

| unique\_categories\_viewed | Number of categories visited | Shopping diversity |



Visitors exploring many products and categories are often closer to purchase than visitors viewing only one or two items.



\---



\# Purchase Behaviour Features



Purchase-related variables describe how visitors progress through the purchasing funnel.



| Feature | Description | Business Interpretation |

|----------|-------------|------------------------|

| total\_cart\_events | Number of add-to-cart actions | Purchase intent |

| total\_purchase\_events | Completed purchases | Conversion |

| unique\_transactions | Distinct completed orders | Customer value |



Cart additions are considered one of the strongest behavioural indicators of purchase intent.



\---



\# Session Behaviour Features



These variables describe browsing intensity within individual visits.



| Feature | Description | Business Interpretation |

|----------|-------------|------------------------|

| avg\_events\_per\_session | Average activity per session | Session engagement |

| avg\_session\_duration\_minutes | Average browsing duration | Visitor interest |



Longer and more active sessions typically indicate stronger customer intent.



\---



\# Temporal Features



Temporal variables describe when customer interactions occurred.



| Feature | Description | Business Interpretation |

|----------|-------------|------------------------|

| first\_activity | First recorded interaction | Customer acquisition |

| last\_activity | Most recent interaction | Customer freshness |

| recency\_days | Days since last interaction | Re-engagement likelihood |



Recency is widely recognised as one of the most informative predictors of customer behaviour.



\---



\# Product Metadata Features



Product metadata enriches behavioural information using product characteristics.



Examples include:



\- average product availability

\- average product diversity

\- category exposure



These variables provide additional context beyond simple browsing frequency.



\---



\# Derived Behavioural Metrics



Several composite metrics were engineered by combining multiple behavioural variables.



| Feature | Description |

|----------|-------------|

| view\_to\_cart\_rate | Percentage of viewed products added to cart |

| cart\_to\_purchase\_rate | Percentage of carts resulting in purchases |

| overall\_conversion\_rate | Overall purchase conversion |

| engagement\_score | Composite behavioural engagement metric |



These metrics summarise customer efficiency throughout the purchase funnel.



\---



\# Feature Validation



Before modelling, every engineered feature was validated.



Validation included:



\- missing value assessment

\- duplicate detection

\- logical consistency checks

\- distribution inspection

\- descriptive statistics

\- SQL verification against raw events



This ensured that engineered variables accurately represented customer behaviour.



\---



\# Handling Missing Values



Missing values were analysed individually rather than removed indiscriminately.



For example:



\- Missing \*\*cart-to-purchase rates\*\* occur naturally for visitors who never added products to their cart.

\- Missing \*\*conversion rates\*\* reflect customers without purchasing activity rather than data quality issues.



Such missing values therefore represent meaningful behavioural patterns rather than errors.



\---



\# Feature Selection



Although 31 behavioural variables were engineered, not every feature was used during clustering.



Highly correlated variables were removed to improve cluster stability and interpretability.



The final clustering model used the following nine features:



| Feature |

|----------|

| total\_sessions |

| observed\_lifetime\_days |

| total\_views |

| unique\_products\_viewed |

| unique\_categories\_viewed |

| total\_cart\_events |

| total\_purchase\_events |

| avg\_events\_per\_session |

| recency\_days |



This reduced redundancy while preserving the major dimensions of customer behaviour.



\---



\# Preprocessing



Several preprocessing steps were applied before clustering.



\### Winsorization



Extreme outliers above the 99.5th percentile were capped to reduce the influence of exceptionally active users.



\---



\### Log Transformation



Many behavioural variables exhibited heavy right skew.



A logarithmic transformation substantially improved the distribution of these variables.



For example, the skewness of \*\*total\_views\*\* decreased from approximately \*\*247\*\* to \*\*2.4\*\* after transformation.



\---



\### Standardization



All selected variables were standardised using StandardScaler.



This ensured that variables measured on different scales contributed equally during distance-based clustering.



\---



\# Why Feature Engineering Matters



The quality of customer segmentation depends far more on feature representation than on the choice of clustering algorithm.



Rather than relying solely on raw counts, the engineered feature store captures multiple complementary aspects of customer behaviour, including frequency, diversity, engagement, purchasing activity, and temporal dynamics.



These engineered variables enabled the clustering algorithm to naturally identify meaningful customer personas—including a distinct purchaser segment—without explicitly using purchase labels during training.



\---



\# Key Takeaways



The feature engineering pipeline transformed over \*\*2.7 million clickstream events\*\* into a compact behavioural representation of more than \*\*1.4 million visitors\*\*.



By combining SQL-based aggregation, behavioural domain knowledge, and rigorous validation, the resulting feature store provides a scalable foundation for customer segmentation, predictive modelling, recommendation systems, and business intelligence applications.



The feature store represents the central analytical asset of this project and is intentionally designed for reuse across multiple downstream machine learning tasks.

