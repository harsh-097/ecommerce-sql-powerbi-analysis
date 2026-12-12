# 🛒 Brazilian E-Commerce Business Analysis (SQL + Power BI)

Analysis of **~100,000 real orders (2016–2018)** from **Olist**, a Brazilian online marketplace, using **PostgreSQL** to answer business questions about revenue, delivery performance, customer reviews and retention.

**Tools:** PostgreSQL 19 · pgAdmin 4 · SQL (CTEs, window functions, joins, aggregations) · Power BI
**Dataset:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle): 9 linked tables, ~1.5M rows in total

---

## 📌 Key findings at a glance

| # | Finding |
|---|---|
| 1 | **Late deliveries wreck reviews:** late orders average **2.27 ★** vs **4.29 ★** for on-time orders, and **62%** of late orders get a 1–2 star review (vs 9%). |
| 2 | **3 states make 62.5% of revenue:** São Paulo (37.4%), Rio de Janeiro (13.3%) and Minas Gerais (11.8%). |
| 3 | **97% of customers buy only once.** Repeat customers are just 3% of the base but spend **~2× more** per customer (R$309 vs R$161). |
| 4 | **The North-East is underserved:** states like MA, CE and BA have **12–17% late delivery rates** and 19–22 day average delivery, vs 4.5% and 8.7 days in SP. |
| 5 | **Monthly revenue grew ~9× from Jan to Nov 2017**, peaked on **Black Friday (Nov 2017, +54% MoM)**, then plateaued at ~R$1M/month in 2018. |

---

## 📊 Power BI dashboard

Built on the SQL views in [`sql/07_powerbi_views.sql`](sql/07_powerbi_views.sql) (one row per order / item / customer, so nothing is double-counted). File: [`dashboard/olist_dashboard.pbix`](dashboard/olist_dashboard.pbix)

**Page 1: Sales Overview.** KPIs, revenue by state, monthly revenue trend
![Sales Overview](dashboard/images/1_sales_overview.jpg)

**Page 2: Delivery & Reviews.** Average review by how early or late the order arrived, and late-delivery rate by state
![Delivery & Reviews](dashboard/images/2_delivery_reviews.jpg)

**Page 3: Customer Segments.** RFM segments by customer count and by revenue
![Customer Segments](dashboard/images/3_customer_segments.jpg)

DAX measures used: `Total Revenue`, `Delivered Orders`, `Avg Order Value`, `Late Delivery %`, `Avg Review`, `Bad Review %`, `Avg Delivery Days`, `Customers`, `Repeat Customer %`, `Avg Spend per Customer`, `Segment Revenue`.

---

## 🗂️ Data model

```
customers ──< orders >── order_payments
                │
                ├──< order_items >── products ── category_translation
                │          └──────── sellers
                └──< order_reviews
geolocation (zip code → lat/lng)
```

* `customer_id` is new for every order. **`customer_unique_id`** identifies the real person and is used for all retention analysis.
* Orders can have several items, payments and reviews, so every metric is **aggregated to order level first** to avoid double-counting (fan-out).
* **Revenue** = sum of payments on **delivered** orders (97% of all orders).

---

## ❓ Business questions & results

### 1. Where does the revenue come from?
*[sql/03_revenue_analysis.sql](sql/03_revenue_analysis.sql)*

**Headline KPIs (delivered orders):** 96,477 orders · 93,357 customers · **R$15.42M revenue** · **R$159.86 average order value**

| Rank | State | Orders | Revenue (R$) | % of revenue | Cumulative % |
|---|---|---|---|---|---|
| 1 | SP | 40,500 | 5,770,266 | 37.41% | 37.41% |
| 2 | RJ | 12,350 | 2,055,690 | 13.33% | 50.74% |
| 3 | MG | 11,354 | 1,819,278 | 11.80% | 62.54% |
| 4 | RS | 5,345 | 861,802 | 5.59% | 68.13% |
| 5 | PR | 4,923 | 781,920 | 5.07% | 73.20% |

* Smaller, distant states have a **higher average order value** (e.g. PB R$267, AC R$245 vs SP R$142), likely because of higher freight costs and fewer small purchases.
* **Top categories:** health & beauty (R$1.23M), watches & gifts (R$1.17M), bed/bath/table (R$1.02M), sports & leisure, computer accessories.
* **Payments:** credit card makes up 78% of value (avg 3.5 instalments), boleto (bank slip) 18%.

### 2. Do late deliveries cause bad reviews?
*[sql/04_delivery_vs_reviews.sql](sql/04_delivery_vs_reviews.sql)*

| Delivery vs estimate | Orders | Avg review | % bad reviews (1–2★) |
|---|---|---|---|
| 15+ days early | 34,771 | 4.32 | 9.0% |
| 1–7 days early | 17,234 | 4.20 | 10.2% |
| On the estimated day | 1,280 | 4.04 | 12.3% |
| 1–3 days late | 1,852 | 3.29 | 32.2% |
| 4–7 days late | 1,748 | 2.11 | 67.6% |
| 8–14 days late | 1,446 | 1.67 | 80.1% |

**Yes, strongly.** Reviews hold steady while orders arrive early, then **collapse as soon as an order is late**. Just 1–3 days late triples the bad-review rate, and at 8+ days late about 80% of reviews are 1–2★. Only 6.7% of orders are late, so fixing this small group has an outsized effect on ratings.

### 3. Which customers come back?
*[sql/05_customer_retention.sql](sql/05_customer_retention.sql)*

| Customer type | Customers | % of revenue | Revenue per customer |
|---|---|---|---|
| One-time | 90,556 (97%) | 94.4% | R$160.76 |
| Repeat | 2,801 (3%) | 5.6% | R$308.59 |

* Median time to a second purchase: **29 days**. **30%** of "second orders" happen on the **same day** (split baskets), so true loyalty is even lower.
* The first order's review score barely changes the return rate (2.7–3.1%). **Retention is a structural problem** (marketplace model, no loyalty program), not just a satisfaction problem.

### 4. Customer segmentation (RFM)
*[sql/06_rfm_segmentation.sql](sql/06_rfm_segmentation.sql)*: Recency, Frequency and Monetary scores using `NTILE(5)` window functions.

| Segment | Customers | % of revenue | Avg spend (R$) |
|---|---|---|---|
| Promising big spenders | 14,395 | 28.2% | 302 |
| At risk (high value) | 13,765 | 27.5% | 308 |
| Need attention | 18,061 | 17.8% | 152 |
| Lost / hibernating | 22,589 | 10.7% | 73 |
| New customers | 21,746 | 10.3% | 73 |
| Loyal customers | 1,600 | 3.1% | 298 |
| Champions | 1,201 | 2.5% | 323 |

**~28,000 high-value one-time buyers (Promising + At risk) produce 56% of revenue.** Turning even a small share of them into repeat buyers is the biggest growth lever.

---

## 💡 Recommendations

1. **Fix delivery in the North-East first.** MA, CE, BA, PA and RJ have the highest late rates. Use regional warehouses or better carriers there, or **set more realistic delivery estimates**, since reviews only drop once an order is *later than promised*.
2. **Protect the top 3 states.** SP, RJ and MG are 62% of revenue. RJ in particular combines high revenue with a 12% late rate, so it's the most urgent place to improve.
3. **Launch a retention program** (post-purchase emails, second-order coupons) aimed at the ~14k *Promising big spenders* while they're still recent, and a win-back campaign for *At risk (high value)* customers.
4. **Plan for Black Friday.** November 2017 jumped 54% in a month. Logistics capacity should scale ahead of the peak, because late deliveries in peak season hurt reviews the most.

---

## 📁 Project structure

```
├── sql/
│   ├── 01_create_and_load_tables.sql   # create 9 tables + load CSVs (COPY)
│   ├── 02_data_quality_checks.sql      # date range, statuses, nulls, fan-out checks
│   ├── 03_revenue_analysis.sql         # KPIs, revenue by state/month/category, payments
│   ├── 04_delivery_vs_reviews.sql      # late deliveries vs review scores
│   ├── 05_customer_retention.sql       # repeat customers, time to return
│   ├── 06_rfm_segmentation.sql         # RFM segments (view: vw_customer_rfm)
│   └── 07_powerbi_views.sql            # clean views for Power BI (vw_orders, vw_order_items)
├── results/                            # saved output of every query
├── dashboard/
│   ├── olist_dashboard.pbix            # Power BI report (3 pages)
│   └── images/                         # dashboard screenshots
└── README.md
```

## ▶️ How to reproduce

1. Download the dataset from Kaggle and unzip it into a `Data/` folder.
2. Create a PostgreSQL database called `olist`.
3. Run the files in `sql/` in order (01 → 07) in pgAdmin's Query Tool. Edit the file paths in `01` if your folder is different.
4. Open `dashboard/olist_dashboard.pbix` in Power BI Desktop and click **Refresh** (server `localhost`, database `olist`).

## 🧠 SQL techniques used

`JOIN` across 3–5 tables · `GROUP BY` / `HAVING` · CTEs (`WITH`) · window functions: `RANK`, `DENSE_RANK`, `ROW_NUMBER`, `LAG`, `NTILE`, `SUM() OVER()` for shares and running totals · `CASE WHEN` bucketing · `PERCENTILE_CONT` (median) · date arithmetic & `DATE_TRUNC` · views for BI · data-quality and fan-out checks

---

*Data: Olist, CC BY-NC-SA 4.0. Raw data is not included in this repository.*
