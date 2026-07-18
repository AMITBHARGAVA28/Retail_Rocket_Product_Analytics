\# Architecture

```mermaid
flowchart TD
    A[RetailRocket CSV Files] --> B[MySQL Raw Tables]
    B --> C[Staging and Validation]
    C --> D[Fact and Dimension Tables]
    D --> E[Analytics Marts]
    E --> F[Visitor Feature Store<br/>1.41M Visitors · 31 Features]
    F --> G[Python Export Pipeline]
    G --> H[29 Parquet Partitions<br/>47.3 MB]
    H --> I[Python Analytics]
    I --> J[Customer Segmentation]
    I --> K[Purchase Prediction]
    J --> L[Business Recommendations]
    K --> L
    L --> M[Power BI Dashboard]
```

\## Project Overview



This project demonstrates an end-to-end Product Analytics workflow built on the RetailRocket e-commerce clickstream dataset. Rather than focusing solely on machine learning, the project replicates the complete lifecycle of a real-world analytics solution—from raw event data ingestion to business-ready insights.



The objective was to design a scalable analytics pipeline capable of transforming millions of user interaction records into structured behavioural features that support customer segmentation, predictive modelling, and business decision-making.



The project combines principles from data engineering, analytics engineering, machine learning, and business intelligence to create a production-inspired analytics workflow.



\---



\# Business Problem



E-commerce platforms collect millions of customer interactions every day, including page views, cart additions, purchases, and browsing behaviour. While this raw clickstream data contains valuable information about customer intent, it is often too granular and unstructured to directly support business decisions.



This project aims to answer several key business questions:



\- Who are the different types of customers visiting the platform?

\- Which visitors demonstrate high purchase intent?

\- What behavioural patterns distinguish purchasers from non-purchasers?

\- How can customer segments be targeted with personalised business strategies?

\- How can raw event data be transformed into an analytical asset suitable for downstream machine learning tasks?



Answering these questions enables organisations to improve customer engagement, personalise marketing efforts, optimise product recommendations, and increase conversion rates.



\---



\# System Architecture



The project follows a layered analytics architecture inspired by modern data platforms.



```

&#x20;                       RetailRocket Dataset

&#x20;                                │

&#x20;                                ▼

&#x20;                    Raw Event \& Metadata Files

&#x20;                                │

&#x20;                                ▼

&#x20;                    MySQL Data Warehouse

&#x20;         ┌──────────────────────────────────────┐

&#x20;         │ Raw Tables                           │

&#x20;         │ Staging Tables                       │

&#x20;         │ Dimension Tables                     │

&#x20;         │ Fact Tables                          │

&#x20;         │ Analytics Mart                       │

&#x20;         └──────────────────────────────────────┘

&#x20;                                │

&#x20;                                ▼

&#x20;                   Feature Engineering Pipeline

&#x20;                                │

&#x20;                                ▼

&#x20;                Visitor Feature Store (31 Features)

&#x20;                                │

&#x20;                                ▼

&#x20;                Automated Parquet Export Pipeline

&#x20;                                │

&#x20;                                ▼

&#x20;                    Python Analytics Environment

&#x20;                 ┌─────────────────────────────┐

&#x20;                 │ Exploratory Data Analysis   │

&#x20;                 │ Customer Segmentation       │

&#x20;                 │ Purchase Prediction         │

&#x20;                 └─────────────────────────────┘

&#x20;                                │

&#x20;                                ▼

&#x20;                     Power BI Dashboard

&#x20;                                │

&#x20;                                ▼

&#x20;                    Business Recommendations

```



\---



\# Data Pipeline



The analytical workflow consists of six major stages.



\## 1. Data Ingestion



The RetailRocket dataset contains three primary data sources:



\- User interaction events

\- Product properties

\- Product category hierarchy



These datasets were imported into MySQL to establish a structured analytical environment.



\---



\## 2. Data Warehousing



Rather than analysing raw CSV files directly, the project first constructs a relational data warehouse.



The warehouse contains:



\- Raw ingestion tables

\- Staging tables

\- Dimension tables

\- Fact tables

\- Analytical marts



This approach improves data quality, simplifies feature engineering, and separates storage from analytical logic.



\---



\## 3. Feature Engineering



Behavioural information is aggregated from millions of events into visitor-level features.



Examples include:



\- browsing frequency

\- session behaviour

\- purchasing behaviour

\- category diversity

\- recency

\- customer lifetime

\- engagement metrics



The resulting feature store contains over \*\*1.4 million visitors\*\* represented by \*\*31 engineered behavioural features\*\*.



\---



\## 4. Feature Store Export



The visitor feature store is exported directly from MySQL using an automated Python pipeline.



Instead of relying on manual exports, SQLAlchemy and Pandas are used to create compressed Parquet partitions.



Benefits include:



\- reduced storage requirements

\- faster loading times

\- reproducible exports

\- compatibility with analytical workflows



The final dataset occupies approximately \*\*47 MB\*\* while representing more than \*\*1.4 million visitors\*\*.



\---



\## 5. Machine Learning



The analytical feature store serves as the input for downstream machine learning tasks.



Current analyses include:



\- Exploratory Data Analysis

\- Customer Segmentation



Future analyses include:



\- Purchase Prediction

\- Customer Lifetime Value

\- Recommendation Systems



Separating feature engineering from modelling ensures that the same feature store can support multiple analytical applications.



\---



\## 6. Business Intelligence



The final stage translates analytical outputs into actionable business insights.



Results are visualised through Power BI dashboards and interpreted using business-oriented customer personas.



These insights can support:



\- customer targeting

\- marketing campaigns

\- product optimisation

\- retention strategies

\- conversion optimisation



\---



\# Design Decisions



Several architectural decisions were made to improve scalability, maintainability, and analytical flexibility.



\### Relational Data Warehouse



Instead of performing feature engineering directly in Python, data transformations were first implemented in SQL.



Advantages include:



\- reusable transformations

\- easier validation

\- improved transparency

\- production-oriented workflow



\---



\### Visitor-Level Feature Store



Machine learning models typically operate on feature matrices rather than raw events.



Aggregating user behaviour into visitor-level observations significantly reduces computational complexity while preserving meaningful behavioural information.



\---



\### Parquet Storage



Parquet was selected as the analytical storage format because it provides:



\- columnar compression

\- efficient memory usage

\- faster loading

\- compatibility with modern analytics tools



\---



\### Modular Pipeline



The workflow separates:



\- data engineering

\- feature engineering

\- machine learning

\- business intelligence



This modular design enables each stage to evolve independently without affecting downstream components.



\---



\# Scalability



The architecture was designed to efficiently process large behavioural datasets.



Current pipeline statistics:



| Component | Value |

|------------|------:|

| Raw Events | 2,756,101 |

| Visitors | 1,407,580 |

| Engineered Features | 31 |

| Parquet Partitions | 29 |

| Export Size | 47.3 MB |

| Export Time | \~1.4 minutes |



Although developed on a single-machine environment, the architecture closely mirrors workflows commonly used in production analytics teams.



\---



\# Key Takeaways



This project demonstrates that effective product analytics extends beyond machine learning models. Building a reliable analytical pipeline requires careful consideration of data modelling, feature engineering, storage formats, and business interpretation.



By separating data engineering from downstream analytics, the resulting architecture provides a scalable foundation that can support multiple analytical use cases, including customer segmentation, predictive modelling, recommendation systems, and business intelligence dashboards.

