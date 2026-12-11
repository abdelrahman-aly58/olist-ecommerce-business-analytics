
# Olist Brazilian E-Commerce | Business Analytics Case Study

### End-to-End Business Analytics Project | Google BigQuery SQL & Tableau

[View Interactive Tableau Dashboards](https://public.tableau.com/app/profile/abdelrahman.ahmed2052/viz/Olist_Business_Analytics/ExecutiveOverview)

## 1. Project Overview

This project analyzes the Olist Brazilian E-Commerce dataset to evaluate business performance, customer purchasing behavior, product category performance, delivery efficiency, customer satisfaction, and payment preferences.

Using Google BigQuery for data preparation and SQL analysis, and Tableau for interactive visualization, I developed four dashboards to identify business trends, operational challenges, and opportunities for improvement.

**Reporting Period:** January 2017 – August 2018  
**Scope:** Delivered orders only  
**Currency:** Brazilian Real (BRL)  
**Dataset:** [Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

## 2. Tools & Skills

- **Google BigQuery:** SQL querying, data cleaning, validation, and aggregation
- **SQL:** CTEs, joins, window functions, conditional aggregation, and KPI calculations
- **Tableau:** Interactive dashboards, calculated fields, filters, and visual analytics
- **Business Analytics:** Revenue analysis, customer behavior, category performance, delivery KPIs, and payment analysis
- **Data Quality:** Duplicate detection, null checks, reconciliation, and cross-dashboard validation

## 3. Business Questions

The analysis addresses six key questions:

1. How did revenue and order volume change over time?
2. Which product categories contributed the most revenue?
3. How many customers made repeat purchases?
4. How efficiently were orders delivered?
5. How was delivery performance associated with customer satisfaction?
6. Which payment methods and installment options did customers use?

## 4. Key Performance Indicators

| KPI | Result |
|---|---:|
| Delivered Orders | 96,211 |
| Merchandise Revenue | R$13,181,027.13 |
| Average Order Value | R$137.00 |
| Unique Customers | 93,104 |
| Repeat Purchase Rate | 3.00% |
| On-Time Delivery Rate | 93.21% |
| Average Delivery Time | 12.48 days |
| Average Review Score | 4.16 / 5 |
| Recorded Payment Value | R$15,375,875.44 |
| Credit Card Share of Payment Value | 78.45% |

Merchandise revenue excludes freight charges. Recorded payment value represents customer payments and is not directly interchangeable with merchandise revenue.

## 5. Interactive Tableau Dashboards

The project contains four dashboards covering complementary areas of business performance.

### Dashboard 1: Executive Overview

![Executive Overview](dashboards/executive_overview.png)

**Focus:**
- Total merchandise revenue
- Total delivered orders
- Average order value
- Monthly revenue trends
- Monthly order trends

### Dashboard 2: Sales & Customers

![Sales and Customers](dashboards/sales_customers.png)

**Focus:**
- Revenue and customer KPIs
- Repeat purchase behavior
- Monthly unique customer trends
- Top 10 product categories by revenue
- Revenue trends for the top five categories

### Dashboard 3: Delivery & Customer Satisfaction

![Delivery and Customer Satisfaction](dashboards/delivery_satisfaction.png)

**Focus:**
- On-time delivery performance
- Average delivery time
- Average customer review score
- Negative review rates by delivery status
- Geographic differences in late delivery performance

### Dashboard 4: Payment Behavior

![Payment Behavior](dashboards/payment_behavior.png)

**Focus:**
- Total payment value
- Payment method distribution
- Credit card share of payment value
- Average credit card installments
- Monthly payment trends
- Credit card installment distribution

**[Explore All Four Interactive Dashboards on Tableau Public](https://public.tableau.com/app/profile/abdelrahman.ahmed2052/viz/Olist_Business_Analytics/ExecutiveOverview)**

## 6. Key Business Findings

### Finding 1: Revenue Performance

The analyzed dataset generated R$13.18M in merchandise revenue across 96,211 delivered orders, with an average merchandise order value of R$137.00.

The monthly dashboard highlights changes in revenue and order volume over the reporting period.

### Finding 2: Revenue Concentration by Product Category

The five highest-revenue categories contributed approximately 39.88% of total merchandise revenue.

The leading categories were:

1. Health & Beauty
2. Watches & Gifts
3. Bed, Bath & Table
4. Sports & Leisure
5. Computers & Accessories

This concentration makes category-level monitoring important for commercial decision-making.

### Finding 3: Limited Observed Repeat Purchasing

Out of 93,104 unique customers, 2,789 placed more than one delivered order within the reporting period.

The observed repeat purchase rate was 3.00%.

This indicates that repeat purchasing was relatively uncommon within the selected dataset, although it does not measure lifetime retention.

### Finding 4: Delivery Performance and Customer Satisfaction

The on-time delivery rate was 93.21%, while the average delivery time was 12.48 days.

However, negative review rates differed significantly:

- Late deliveries: 62.42%
- On-time deliveries: 9.25%

Late deliveries were associated with approximately 6.75 times the negative review rate of on-time deliveries.

This is an observed relationship and should not be interpreted as proof of causation.

### ### Finding 5: Regional Delivery Differences

Late delivery performance varied across Brazilian states.

Alagoas (AL) had the highest late delivery rate at **21.46%**.

São Paulo (SP) and Rio de Janeiro (RJ) recorded the highest numbers of late deliveries:

- **São Paulo (SP):** 1,817 late deliveries, representing **27.82%** of all late orders.
- **Rio de Janeiro (RJ):** 1,495 late deliveries, representing **22.89%** of all late orders.

**Together, SP and RJ accounted for 50.71% of all late deliveries across the 27 Brazilian states.**

These findings highlight the importance of distinguishing between late delivery rates and the contribution of each state to total late deliveries. Although Alagoas had the highest late delivery rate, São Paulo and Rio de Janeiro accounted for the largest shares of late deliveries.
### Finding 6: Credit Cards Dominated Payment Value

Recorded customer payments totaled R$15.38M.

Credit cards accounted for 78.45% of payment value, and eligible credit card payment records averaged 3.50 installments.

This demonstrates the importance of credit card payment behavior within the analyzed order population.

## 7. Business Recommendations

Based on the findings, I propose the following actions for further business evaluation:

**1. Prioritize delivery reliability**

Investigate factors contributing to late deliveries, particularly in regions with elevated late delivery rates or large late delivery volumes.

**2. Investigate repeat purchasing opportunities**

Analyze customer cohorts and purchasing intervals to determine whether targeted retention initiatives could improve repeat purchasing.

**3. Monitor high-revenue product categories**

Track the performance of the leading product categories while assessing profitability and operational risk before making inventory or budget decisions.

**4. Optimize the credit card payment experience**

Review installment preferences, payment processing costs, and checkout performance to identify opportunities to improve the payment experience.

**5. Investigate payment reconciliation exceptions**

Review orders with differences between expected order value and recorded payments to understand their underlying causes.

These are analytical recommendations. Their commercial impact would require further testing and supporting operational data.

## 8. Data Preparation & Methodology

The analysis was developed using relational tables covering orders, customers, order items, products, category translations, sellers, payments, reviews, and geographic information.

The workflow included:

1. Data quality assessment and validation
2. Data cleaning and preparation
3. Joins and order-level aggregations
4. Sales, customer, product, delivery, review, and payment analysis
5. Preparation of Tableau reporting datasets
6. Dashboard development
7. Independent KPI validation and financial reconciliation

The final validation process confirmed the main Tableau KPIs against independently calculated BigQuery results.

A net difference of R$2,755.43 was identified between recorded payments and merchandise plus freight across 294 materially discrepant orders. The underlying causes were not established.

## 9. SQL Analysis

The complete SQL analysis is available in the [SQL folder](sql/).

| File | Purpose |
|---|---|
| 01 | Data Quality Validation |
| 01.1 | Data Preparation and Cleaning |
| 02 | Customer Repeat Purchase Analysis |
| 03 | Sales and Revenue Analysis |
| 04 | Product Category Analysis |
| 05 | Delivery Performance Analysis |
| 06 | Customer Reviews and Satisfaction Analysis |
| 07 | Payment Behavior Analysis |
| 08 | Cross-Dashboard KPI Validation |

The final validation script is available here:

[08_cross_dashboard_kpi_validation.sql](sql/08_cross_dashboard_kpi_validation.sql)

## 10. Project Limitations

- The reporting period covers January 2017 through August 2018.
- The main analysis includes delivered orders only.
- Observed repeat purchasing is not equivalent to customer lifetime retention.
- Missing reviews and delivery timestamps are excluded from relevant calculations.
- Payment reconciliation differences remain unexplained.
- Relationships between operational KPIs and review outcomes are observational.
- The dataset is historical and may not represent current market conditions.

## 11. Project Deliverables

- Nine documented BigQuery SQL scripts
- Four interactive Tableau dashboards
- Dashboard preview screenshots
- Cross-dashboard KPI validation and reconciliation
- Business findings and proposed recommendations

## 12. Data Source & Attribution

Dataset: Olist Brazilian E-Commerce Public Dataset, available on Kaggle.

This is an independent portfolio project developed for educational and analytical purposes.
