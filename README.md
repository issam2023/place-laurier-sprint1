# Place Laurier — Investment Due Diligence

**Author:** Abdelhafid Masmi  
**Institution:** Vanier College  
**Course:** 420-977-VA — AI Development Project  
**Sprint:** 1 — Data Analyst

## Project objective

Evaluate Place Laurier, a Québec online marketplace,
for Marché Nordique Capital (MNC).

The analysis answers 20 business questions covering
growth, customers, sellers, logistics, payments
and customer satisfaction.

## Dataset

- 75,000 unique orders
- 32,000 customers
- 1,200 sellers
- 4,000 products
- Period: 2024–2025
- Seven relational tables

## Technology stack

- Python 3.12
- Pandas, NumPy, SciPy and Statsmodels
- Matplotlib and Seaborn
- JupyterLab
- PostgreSQL / Neon
- SQLAlchemy and Psycopg

## Project structure

| File | Description |
|---|---|
| notebooks/eda_place_laurier.ipynb | Completed analysis |
| notebooks/00_student_template.ipynb | Original template |
| sql/eda_queries.sql | Five original SQL queries |
| sql/schema.sql | PostgreSQL schema |
| src/data_access.py | CSV and PostgreSQL access |
| requirements.txt | Python dependencies |
| Place_Laurier_Executive_Summary.pdf | Executive summary |

## Key findings

| Indicator | Result |
|---|---:|
| GMV | $18,184,760 |
| Average order value | $253.72 |
| Annual GMV growth | 25.7% |
| On-time delivery | 70.55% |
| Repeat buyers' GMV share | 68.4% |
| Failed-order basket value at risk | $866,734 |
| On-time review score | 4.20/5 |
| Late delivery review score | 2.17/5 |

## Installation and reproduction

```bash
conda create -n vanier-sprint1 python=3.12 -y
conda activate vanier-sprint1
pip install -r requirements.txt
cp .env.example .env
```

Configure DATABASE_URL in .env with an authorized
PostgreSQL connection.

Obtain the seven original CSV files from the course
package and place them in data/raw/.

Both sources are required for the notebook's
CSV/PostgreSQL verification.

```bash
jupyter lab notebooks/eda_place_laurier.ipynb
```

To execute the complete notebook:

```bash
jupyter nbconvert --to notebook --execute \
  --inplace --ExecutePreprocessor.timeout=600 \
  notebooks/eda_place_laurier.ipynb
```

## Deliverables

- Data-quality audit and cleaning log
- One-row-per-order fact table
- Exploratory data analysis
- 20 business questions with charts
- Statistical tests and effect sizes
- Five original PostgreSQL queries
- Investment committee scorecard
- Eight ranked recommendations
- Ten additional data requirements
- One-page bilingual executive summary

## Privacy — Québec Law 25

Customer data includes city, postal FSA and language
preferences. Analysis is reported at aggregate level.

Raw data, database credentials and instructor-only
materials are excluded from the public repository.

## Limitations

Observational associations do not establish causation.
GMV is not profit. Missing payments, estimated prices,
review selection and unequal retention windows limit
interpretation.

## AI assistance

ChatGPT assisted with code development, debugging,
statistical interpretation and documentation.
AI-assisted notebook sections are explicitly marked.

## Project status

Notebook executed successfully.
Fresh-clone notebook execution passed successfully.
Final visual privacy review pending.
