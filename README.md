# Retail Store Analytics (MySQL)

**Tools:** MySQL & MySQL Workbench

**Dataset:** Retail Shop Case Study (3-table relational dataset: `Customer.csv`, `Transactions.csv`, `prod_cat_info.csv`) — **25 Jan 2011 to 28 Feb 2014**

**Column Profile:** [`DATA_PROFILE.md`](DATA_PROFILE.md)

## 1. Project Overview

A multi-channel retailer operating across **e-Shop**, **Flagship stores**, **MBR outlets**, and **TeleShop** sells products in categories including Books, Electronics, Clothing, Footwear, Bags, and Home & Kitchen. This project loads the raw CSV files into MySQL staging tables, cleans and validates the data with relational keys and indexes, and runs SQL analysis to answer core business questions around channel performance, customer demographics, category revenue, and returns.

## 2. Business Questions

1. How many rows are in each clean table, and how many transactions are returns?

2. What is the exact time range covered by the dataset (in days, months, and years)?

3. Which category does the `DIY` subcategory belong to, and what are the subcategories under `Books`?

4. Which channel (`store_type`) is most used by transaction count, and which leads in net sales value and quantity?

5. What is the customer split by gender, and which city (`city_code`) has the most customers?

6. What is the maximum quantity ordered in a single transaction?

7. What is the net revenue from **Electronics + Books**, and from **Electronics + Clothing** at **Flagship stores**?

8. Which customers have made more than 10 non-return purchase transactions?

9. How does net revenue from male customers in **Electronics** break down by subcategory?

## 3. Dataset Summary

| Table | Raw Rows | Clean Rows | Grain | Key Columns | 
| ----- | ----- | ----- | ----- | ----- | 
| `Customer.csv` (`customer`) | 5,647 | 5,647 | 1 row per customer | `customer_id` (PK), `dob`, `gender`, `city_code` | 
| `Transactions.csv` (`transactions`) | 23,053 | 23,040 | 1 row per sale/return line | `transaction_id`, `cust_id` (FK), `tran_date`, `prod_cat_code`, `prod_subcat_code`, `qty`, `rate`, `tax`, `total_amt`, `store_type`, `is_return` | 
| `prod_cat_info.csv` (`prod_cat_info`) | 23 | 23 | 1 row per category–subcategory | `prod_cat_code` (PK), `prod_cat`, `prod_sub_cat_code` (PK), `prod_subcat` | 

**Relationships:**

* `transactions.cust_id` $\rightarrow$ `customer.customer_id`

* `transactions.(prod_cat_code, prod_subcat_code)` $\rightarrow$ `prod_cat_info.(prod_cat_code, prod_sub_cat_code)` *(composite two-column join required)*

## 4. Repository Structure

```
Retail-Store-SQL/
├── Data/
│   ├── Customer.csv
│   ├── Transactions.csv
│   └── prod_cat_info.csv
│
├── SQL/
│   ├── 01_schema.sql
│   ├── 02_clean.sql
│   ├── 03_tests.sql
│   └── 04_analysis.sql
│
├── DATA_PROFILE.md
└── README.md

```

* **`Data/`**: Raw CSV source files loaded into MySQL staging tables via `LOAD DATA LOCAL INFILE`.

* **`SQL/`**: Modular MySQL pipeline split into 4 sequential scripts:
  * `01_schema.sql` — Database creation, staging tables, and `LOAD DATA LOCAL INFILE` ingestion.
  * `02_clean.sql` — Deduplication, type casting, date parsing, return flagging, keys, and indexes.
  * `03_tests.sql` — Automated data-quality, integrity, and revenue reconciliation checks.
  * `04_analysis.sql` — Business analysis queries answering all key questions.

* **`DATA_PROFILE.md`**: Column-level schema and metadata profile.

* **`README.md`**: Project documentation, cleaning workflow, validation tests, key findings, and recommendations.

## 5. Data Cleaning & Preparation

* **Staging Layer (`SQL/01_schema.sql`):** Created database `retail_analytics` and loaded all 3 CSVs into `VARCHAR`-typed staging tables (`customer_stg`, `transactions_stg`, `prod_cat_info_stg`) using `LOAD DATA LOCAL INFILE` to prevent load failures.

* **Deduplication (`SQL/02_clean.sql`):** Used `SELECT DISTINCT` while building clean tables, removing **13 exact duplicate rows** from `transactions_stg` (23,053 $\rightarrow$ **23,040** rows).

* **Type Casting & Trimming:** Cast IDs to `UNSIGNED`, `qty` to `SIGNED`, `rate` to `DECIMAL(10, 2)`, `tax` and `total_amt` to `DECIMAL(10, 3)`, and trimmed whitespace on text fields.

* **Date Parsing:** Standardized mixed day-first date strings (`/` and `-`) using `STR_TO_DATE(REPLACE(TRIM(...), '/', '-'), '%d-%m-%Y')` for `dob` and `tran_date`.

* **Null Handling:** Converted blank strings in `customer.gender` and `customer.city_code` to `NULL` via `NULLIF(TRIM(...), '')` (2 nulls each, labeled `'Unknown'` in reporting).

* **Return Flagging:** Added derived column `is_return = CASE WHEN CAST(Qty AS SIGNED) < 0 THEN 1 ELSE 0 END` since returns reuse the original sale's `transaction_id`.

* **Keys & Indexes:** Added primary keys on `customer(customer_id)` and `prod_cat_info(prod_cat_code, prod_sub_cat_code)`, a foreign key on `transactions(cust_id)`, and indexes on `cust_id`, `tran_date`, and `(prod_cat_code, prod_subcat_code)`.

## 6. Exploratory Analysis (SQL Workflow)

All analysis queries live in **`SQL/04_analysis.sql`** and cover:

* Table row counts and return transaction counts (`UNION ALL`).

* Date coverage using `MIN`, `MAX`, and `DATEDIFF` (days, months, and years).

* Category and subcategory lookups (`DIY`, `Books` subcategories).

* Channel performance ranking by transaction volume, net revenue, and net quantity (`GROUP BY store_type`).

* Customer demographics (`COALESCE(gender, 'Unknown')`) and top city by customer count.

* Multi-table joins for category/channel net revenue (`Electronics + Books`, `Electronics + Clothing` at Flagship stores, and male `Electronics` spend by subcategory).

* High-frequency buyer identification (`HAVING COUNT(*) > 10` on non-return rows).

## 7. Data-Validation Tests

Automated SQL checks in **`SQL/03_tests.sql`** verify integrity across the cleaned schema:

| \# | Test | Expected | Status | 
| ----- | ----- | ----- | ----- | 
| 1 | Clean `transactions` row count after dedup | `23,040` | **PASS** | 
| 2 | Orphan customers (`LEFT JOIN customer ... IS NULL`) | `0` | **PASS** | 
| 3 | Orphan products (2-column `LEFT JOIN prod_cat_info ... IS NULL`) | `0` | **PASS** | 
| 4 | Tax integrity ($\text{tax} = 10.5\% \times \vert{}\text{qty} \times \text{rate}\vert{}$, tolerance `0.01`) | `0` violations | **PASS** | 
| 5 | Amount integrity ($\vert{}\text{total\_amt}\vert{} = \vert{}\text{qty} \times \text{rate}\vert{} + \text{tax}$, tolerance `0.01`) | `0` violations | **PASS** | 
| 6 | Orphan returns (returns without a matching sale `transaction_id`) | `2` orphan returns | **PASS** | 
| 7 | Revenue reconciliation ($\text{gross\_sales} + \text{return\_amt} = \text{net\_revenue}$) | `Equal` | **PASS** | 

## 8. Key Findings

* **Clean Dataset & Returns:** The database contains **5,647 customers**, **23 product category/subcategory mappings**, and **23,040 clean transactions** (after removing 13 duplicates), including **2,164 return transactions** (\~9.4% of clean rows; 2,175 `transaction_id`s appear as both a sale and a return).

* **Time Range:** Transactions span from **2011-01-25** to **2014-02-28** — **1,130 days** (**37.1 months** / **3.09 years**).

* **Top Channel (`e-Shop`):** **e-Shop** is the dominant channel by both volume and value, generating **9,304 transactions**, **22,790 net units**, and **₹19,842,623.13** in net revenue.

* **Customer Base:** Out of 5,647 customers, **2,892 are Male**, **2,753 are Female**, and **2 are Unknown**. **`city_code = 3`** has the highest customer count (**595 customers**).

* **Product Lookups & Order Size:** `DIY` belongs to the **Books** category. The 6 subcategories under Books are `Comics`, `DIY`, `Fiction`, `Non-Fiction`, `Children`, and `Academic`. The maximum quantity ordered in a single transaction is **5**.

* **Category & Channel Net Revenue:**

  * **Electronics + Books** combined net revenue: **₹23,563,298.46**.

  * **Electronics + Clothing** at **Flagship stores**: **₹3,409,559.27**.

* **Male Revenue in Electronics (by Subcategory):**

  * `Mobiles`: **₹1,197,531.60**

  * `Cameras`: **₹1,172,702.25**

  * `Audio and video`: **₹1,138,983.17**

  * `Personal Appliances`: **₹1,110,717.27**

  * `Computers`: **₹1,091,417.34**

* **Repeat Buyers:** Only **6 customers** placed more than 10 non-return purchase transactions (`266794`, `270535`, `270803`, `272741`, `273014`, `274227` — each with **11** purchases).

## 9. Recommendations

1. **Prioritize e-Shop Growth:** With e-Shop driving **₹19.84M** in net revenue across 9,304 transactions, focus investment on digital UX, fulfillment speed, and online acquisition.

2. **Launch Loyalty Programs:** Only **6 customers** exceeded 10 purchases over 3+ years—targeted retention offers and repeat-buyer incentives can lift customer lifetime value.

3. **Investigate Return Drivers:** Audit the **2,164 return rows** (and 2 orphan returns) to pinpoint high-return subcategories and tighten quality or sizing checks.

4. **Target High-Performing Electronics Subcategories:** Promote high-revenue lines such as **Mobiles**, **Cameras**, and **Audio and video** with bundle and cross-sell campaigns.

## 10. Deliverables

* **`SQL/01_schema.sql`** — Database setup, staging tables, and CSV ingestion
* **`SQL/02_clean.sql`** — Data cleaning, type casting, return flagging, keys, and indexes
* **`SQL/03_tests.sql`** — Automated data-quality and revenue reconciliation tests
* **`SQL/04_analysis.sql`** — Business analysis queries answering all key questions
* **`README.md`** — Documentation, validation summary, key findings, and recommendations