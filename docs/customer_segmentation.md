\# Customer Segmentation



\## Overview



Customer segmentation is a fundamental technique in product analytics that groups users with similar behavioural characteristics into meaningful customer personas. Rather than treating every visitor identically, segmentation enables organisations to understand how different customer groups interact with their platform and to design targeted business strategies for each audience.



The objective of this analysis was to identify naturally occurring customer segments within the RetailRocket e-commerce dataset using unsupervised machine learning. The segmentation was based exclusively on behavioural features engineered from customer interactions, without using any predefined customer labels.



The resulting customer personas provide actionable insights for marketing, product management, customer retention, and conversion optimisation.



\---



\# Problem Statement



E-commerce platforms collect millions of customer interactions each day. While these interactions provide valuable information about customer behaviour, the sheer volume and granularity of clickstream data make it difficult to identify meaningful behavioural patterns.



This project aims to answer the following questions:



\- Are there naturally occurring customer groups within the visitor population?

\- Which visitors demonstrate high purchase intent?

\- Which behavioural characteristics distinguish different customer types?

\- How can these customer groups support personalised business strategies?



By identifying behavioural segments, organisations can allocate marketing resources more effectively and improve customer engagement throughout the purchasing journey.



\---



\# Dataset



The segmentation model was built using the visitor feature store created during the feature engineering stage.



The analytical dataset contains:



| Metric | Value |

|---------|------:|

| Visitors | 1,407,580 |

| Engineered Features | 31 |

| Selected Features | 9 |

| Data Format | Parquet |

| Total Memory | \~333 MB |



Each row represents a unique visitor and summarises their historical behaviour on the platform.



\---



\# Feature Selection



Although the feature store contains 31 behavioural variables, not every feature contributes useful information during clustering.



Highly correlated variables may dominate distance calculations and reduce cluster interpretability. Therefore, a subset of representative variables was selected to capture the major dimensions of customer behaviour while minimising redundancy.



The final clustering model used the following features:



| Feature | Behaviour Captured |

|----------|-------------------|

| total\_sessions | Repeat visitation |

| observed\_lifetime\_days | Customer longevity |

| total\_views | Browsing intensity |

| unique\_products\_viewed | Product exploration |

| unique\_categories\_viewed | Shopping diversity |

| total\_cart\_events | Purchase intent |

| total\_purchase\_events | Completed purchases |

| avg\_events\_per\_session | Session engagement |

| recency\_days | Recent activity |



These variables collectively represent customer frequency, engagement, breadth of exploration, purchasing behaviour, and temporal activity.



\---



\# Data Quality Assessment



Prior to modelling, the analytical dataset was inspected for potential quality issues.



Validation included:



\- Missing value analysis

\- Duplicate detection

\- Distribution inspection

\- Outlier assessment

\- Correlation analysis



Most missing values occurred naturally due to customer behaviour rather than data quality issues.



For example:



\- Visitors without cart activity have undefined cart-to-purchase rates.

\- Visitors without purchases naturally have missing conversion metrics.



These missing values were considered informative behavioural signals rather than errors.



\---



\# Preprocessing



Behavioural data is typically characterised by heavy skewness and extreme outliers. Appropriate preprocessing improves both clustering performance and interpretability.



\## Winsorization



Extreme observations above the 99.5th percentile were capped.



This reduced the influence of unusually active visitors while preserving the majority of behavioural variation.



\---



\## Log Transformation



Most behavioural variables exhibited strong right-skewed distributions.



Logarithmic transformation substantially reduced skewness.



For example:



| Variable | Skewness Before | Skewness After |

|-----------|---------------:|---------------:|

| total\_views | \~247 | \~2.4 |



This transformation improved the suitability of distance-based clustering.



\---



\## Standardization



Since behavioural variables are measured on different scales, all selected features were standardised using StandardScaler.



Standardisation ensures that each variable contributes equally to the Euclidean distance calculations used by K-Means.



\---



\# Exploratory Analysis



Exploratory analysis revealed several important characteristics of the dataset.



Most visitors:



\- completed only one session,

\- viewed very few products,

\- never added products to their cart,

\- never completed a purchase.



This long-tailed behavioural distribution is typical of large-scale e-commerce platforms.



The analysis also demonstrated that customer behaviour forms a continuous spectrum rather than clearly separated groups, motivating the use of dimensionality reduction for visual exploration.



\---



\# Principal Component Analysis



Principal Component Analysis (PCA) was performed to visualise behavioural structure and assess the suitability of clustering.



A random sample of 100,000 visitors was used for computational efficiency.



The first two principal components explained approximately:



| Component | Explained Variance |

|------------|------------------:|

| PC1 | 40.5% |

| PC2 | 19.3% |

| Total | 59.8% |



The PCA projection suggested the presence of meaningful behavioural variation while indicating that customer behaviour exists on a continuum rather than as perfectly separated groups.



\---



\# Cluster Selection



MiniBatch K-Means was selected due to its scalability for large datasets.



Several candidate values of K were evaluated.



| K | Silhouette Score |

|---|-----------------:|

| 2 | 0.614 |

| 3 | 0.334 |

| 4 | 0.302 |

| 5 | 0.420 |

| 6 | 0.384 |

| 7 | 0.446 |

| 8 | 0.447 |



Although K=7 and K=8 produced slightly higher silhouette scores, they generated smaller behavioural subdivisions with limited business value.



K=5 was selected because it achieved a strong balance between statistical performance, cluster stability, and business interpretability.



\---



\# Final Customer Segments



The final MiniBatch K-Means model identified five distinct customer personas.



| Persona | Visitors | Share |

|----------|---------:|------:|

| Casual Visitors | 874,461 | 62.13% |

| Loyal Browsers | 105,968 | 7.53% |

| High-Intent Explorers | 98,985 | 7.03% |

| Purchasers | 11,719 | 0.83% |

| Bounce Visitors | 316,447 | 22.48% |



\---



\# Persona Profiles



\## Casual Visitors



Casual Visitors represent the majority of platform traffic.



Characteristics:



\- Single browsing session

\- Very few products viewed

\- Minimal engagement

\- Rare cart activity

\- No purchases



Business Opportunity:



Improve first-time user experience and encourage deeper product exploration.



\---



\## Bounce Visitors



Bounce Visitors leave the platform with almost no meaningful interaction.



Characteristics:



\- Lowest engagement

\- Minimal browsing

\- Highest inactivity

\- Very limited exploration



Business Opportunity:



Reduce early-session friction through improved landing pages, navigation, and onboarding.



\---



\## Loyal Browsers



These visitors repeatedly return but never complete a purchase.



Characteristics:



\- Multiple sessions

\- Long customer lifetime

\- High repeat visitation

\- Moderate browsing activity

\- No purchases



Business Opportunity:



Retargeting campaigns, personalised recommendations, and promotional incentives may encourage conversion.



\---



\## High-Intent Explorers



These customers demonstrate strong purchase intent but fail to convert.



Characteristics:



\- Extensive browsing

\- Frequent cart additions

\- High engagement

\- No completed purchases



Business Opportunity:



Address purchase friction through abandoned cart campaigns, pricing strategies, and checkout optimisation.



\---



\## Purchasers



Purchasers represent the most valuable customer segment.



Characteristics:



\- Highest engagement

\- Deepest browsing

\- Frequent cart activity

\- Completed purchases



Business Opportunity:



Focus on customer retention, loyalty programmes, cross-selling, and upselling.



\---



\# Behavioural Funnel



The segmentation suggests a natural customer progression.



```

Bounce Visitors

&#x20;       │

&#x20;       ▼

Casual Visitors

&#x20;       │

&#x20;       ▼

Loyal Browsers

&#x20;       │

&#x20;       ▼

High-Intent Explorers

&#x20;       │

&#x20;       ▼

Purchasers

```



While customers do not necessarily move sequentially through every stage, this framework provides a useful conceptual model for understanding increasing customer engagement and purchase intent.



\---



\# Key Findings



Several important insights emerged from the analysis.



\### Behavioural features successfully identified purchasers



Without using purchase labels during training, the clustering algorithm naturally isolated every purchasing visitor into a distinct behavioural segment.



This validates the quality of the engineered feature set.



\---



\### Most visitors exhibit limited engagement



More than 80% of visitors belong to either the Bounce Visitor or Casual Visitor segments.



This suggests that improving the early customer experience could generate significant business impact.



\---



\### Purchase intent extends beyond completed transactions



High-Intent Explorers demonstrate strong purchasing behaviour despite never completing a purchase.



These visitors represent one of the highest-value opportunities for targeted marketing interventions.



\---



\### Customer behaviour exists on a continuum



Although five meaningful personas were identified, PCA visualisation indicates that customer behaviour varies continuously rather than forming perfectly separated groups.



This reinforces the importance of interpreting clusters as behavioural archetypes rather than rigid classifications.



\---



\# Limitations



Several limitations should be acknowledged.



\- Customer demographics were unavailable.

\- Behaviour was observed over a limited time period.

\- K-Means assumes approximately spherical clusters.

\- Behavioural patterns may evolve over time.

\- External factors such as pricing, promotions, and seasonality were not incorporated.



Future work could explore density-based clustering methods and temporal customer segmentation.



\---



\# Conclusion



The customer segmentation analysis demonstrates how large-scale clickstream data can be transformed into actionable behavioural insights through feature engineering and unsupervised learning.



The resulting personas provide a practical framework for customer targeting, product optimisation, and marketing strategy while also serving as the foundation for downstream predictive modelling.



In the next stage of the project, these behavioural features will be used to develop supervised machine learning models capable of predicting future purchasing behaviour, extending the analysis from descriptive customer understanding to predictive customer intelligence.

