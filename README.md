# Ajala Freight: Logistics Data Analysis

An end-to-end data project for **Ajala Freight Ltd**, a made-up Nigerian Logistic company. The data is not real, but it was built to look like a real company's messy data export: 15,000+ shipments from 2024 to 2025.

## What I did
1. **Checked data quality** in Python (pandas)
2. **Cleaned the data** in Python (pandas)
3. **Loaded the clean tables** into PostgreSQL
4. **Answered business questions** with SQL
5. **Built 3 prediction models** in Python (scikit-learn)
6. **Built a Power BI dashboard** reading from PostgreSQL

## Tools
Python (pandas, scikit-learn), PostgreSQL, SQL, Power BI, VS Code, Jupyter

## Data
5 tables: shipments, drivers, vehicles, routes, customers.

## Main data problems I found and fixed
- 380 repeated shipment IDs (old "In Transit" records kept next to the "Delivered" ones)
- Dates in 3 different formats, weights in both kg and tons, costs written with ₦ and NGN
- Cities spelt many ways (Lagos, lagos, LAGOS, Lag)
- 1,023 driver IDs that did not match the drivers table
- 57 deliveries recorded before pickup, and 13 fake test rows

## Prediction models
| Question | Result |
|---|---|
| Will a delivery be late? | See chart below |
| How long will a delivery take? | See chart below |
| How much should a trip cost? | Off by about ₦37,000 on average (7.6% of the average trip cost). Score: 0.98 |

**Model 1: Will a delivery be late?**

<img alt="Model 1 results" src="https://github.com/user-attachments/assets/e56e9f6c-e40d-4288-b131-a6c42684fd51" />

**Model 2: How long will a delivery take?**

<img alt="Model 2 results" src="https://github.com/user-attachments/assets/4deaf8e8-1aba-44bf-9ae2-aad7c4b81fe7" />

## Dashboard

<img width="1337" height="752" alt="image" src="https://github.com/user-attachments/assets/40c77100-9955-40e3-8491-2de3baae9197" />

<img alt="Dashboard page 2" src="https://github.com/user-attachments/assets/54032190-0802-434e-a179-bd31346bd055" />

*2 more pages in progress.*

## Files
| File | What it does |
|---|---|
| `01_data_quality_check.ipynb` | Finds the problems in the raw data |
| `02_data_cleaning.ipynb` | Fixes the problems and loads clean data into PostgreSQL |
| `03_prediction_models.ipynb` | Builds the 3 prediction models |
| `task3_business_questions.sql` | SQL answers to the business questions |
