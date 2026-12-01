# Place Laurier — Investment Due Diligence

**Author:** Abdelhafid Masmi  
**Professor:** Steve Tsham Mpinda Ataky, Ph.D.  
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

| Technology | Purpose |
|---|---|
| Python 3.12 | Programming |
| Pandas and NumPy | Data processing |
| SciPy and Statsmodels | Statistical analysis |
| Matplotlib and Seaborn | Data visualization |
| JupyterLab | Exploratory data analysis |
| PostgreSQL / Neon | Cloud database |
| SQLAlchemy and Psycopg | Database connectivity |
| Streamlit | Interactive dashboard |
| Docker | Containerization |
| Render | Cloud deployment |
| GitHub | Version control |

## System architecture

```mermaid
flowchart TD
    A[Raw CSV Files] --> B[Data Cleaning and Validation]
    A --> C[Neon PostgreSQL]
    C --> B
    B --> D[Order-Level Fact Table]
    D --> E[EDA and Statistical Analysis]
    E --> F[Executive Summary]
    E --> G[Investment Recommendations]
    C --> H[Streamlit Dashboard]
    H --> I[Docker Container]
    I --> J[Render Cloud]
    K[GitHub Private Repository] --> J
    J --> L[Authorized Users]
```

## Project structure

| File | Description |
|---|---|
| notebooks/eda_place_laurier.ipynb | Completed analysis |
| sql/eda_queries.sql | Five original SQL queries |
| sql/schema.sql | PostgreSQL schema |
| src/data_access.py | CSV and PostgreSQL access |
| src/load_to_neon.py | Database ingestion |
| docs/cleaning_log.csv | Data-quality audit |
| app/dashboard.py | Interactive dashboard |
| requirements.txt | Python dependencies |
| requirements-render.txt | Deployment dependencies |
| Dockerfile | Container configuration |
| .dockerignore | Docker build exclusions |
| .gitignore | Git exclusions |
| .env.example | Environment configuration template |
| Place_Laurier_Executive_Summary.pdf | Executive summary |

## Key findings

| Indicator | Result |
|---|---:|
| GMV | $18,184,760 |
| Valid sales orders | 71,672 |
| Average order value | $253.72 |
| Annual GMV growth | 25.7% |
| On-time delivery | 70.55% |
| Repeat buyers | 26.8% |
| Repeat buyers' GMV share | 68.4% |
| Top 10 sellers' GMV share | 24.1% |
| Failed-order basket value at risk | $866,734 |
| On-time review score | 4.20/5 |
| Late delivery review score | 2.17/5 |
| BNPL eligible-basket AOV difference | $5.88 |

## Installation and reproduction

Clone the authorized private repository:

```bash
git clone https://github.com/issam2023/place-laurier-sprint1.git
cd place-laurier-sprint1
```

Create the Python environment:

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

Launch JupyterLab:

```bash
jupyter lab notebooks/eda_place_laurier.ipynb
```

To execute the complete notebook:

```bash
jupyter nbconvert --to notebook --execute \
  --inplace --ExecutePreprocessor.timeout=600 \
  notebooks/eda_place_laurier.ipynb
```

## Interactive dashboard

**Live application:**

[Place Laurier — Investment Intelligence Dashboard](https://place-laurier-sprint1.onrender.com)

The dashboard includes seven analytical views:

1. Executive Overview
2. Customer Intelligence
3. Seller Intelligence
4. Logistics and Quality
5. Payments and BNPL
6. Investment Risks
7. Strategic Recommendations

Interactive filters include:

- Québec regions
- Sales channels
- Years 2024 and 2025
- Reset all filters

The dashboard is password-protected.
Access credentials are provided privately to the professor.

## Docker deployment

Create a local .env.render file containing:

```text
DATABASE_URL=YOUR_READ_ONLY_POSTGRESQL_URL
DASHBOARD_PASSWORD=YOUR_DASHBOARD_PASSWORD
```

Build the Docker image:

```bash
docker build -t place-laurier:latest .
```

Run the container:

```bash
docker run --rm \
  --env-file .env.render \
  -p 127.0.0.1:8508:8501 \
  --memory=512m \
  place-laurier:latest
```

Local dashboard:

http://localhost:8508

Health verification:

```bash
curl -fsS http://localhost:8508/_stcore/health
```

## Cloud deployment

| Configuration | Value |
|---|---|
| Cloud provider | Render |
| Runtime | Docker |
| Database | Neon PostgreSQL |
| Database schema | laurier_raw |
| Database permissions | Read-only |
| Repository | Private GitHub |
| Deployment branch | main |
| Authentication | Dashboard password |
| Credentials | Environment variables |
| Instance | Free — 512 MiB RAM |

The application connects directly to Neon PostgreSQL.
Raw CSV files are not included in the Docker image.

Render automatically deploys updates from the
authorized GitHub repository when auto-deploy is enabled.

The free instance may require additional startup
time after inactivity.

## Deployment validation

| Test | Result |
|---|---|
| Python syntax validation | Passed |
| Local Streamlit execution | Passed |
| Dashboard filters | Passed |
| Docker image build | Passed |
| Docker container execution | Passed |
| Neon PostgreSQL connection | Passed |
| Read-only database permissions | Verified |
| Local password authentication | Passed |
| Render cloud deployment | Successful |
| Render health endpoint | OK |
| Docker memory consumption | 292.7 MiB / 512 MiB |

Cloud health endpoint:

https://place-laurier-sprint1.onrender.com/_stcore/health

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
- One-page executive summary with French key figures
- Interactive Streamlit dashboard
- Docker container configuration
- Live Render application

## Security and privacy — Québec Law 25

Customer data includes city, postal FSA and language
preferences. Analysis is reported at aggregate level.

Security measures include:

- Private GitHub repository
- Password-protected dashboard
- Dedicated read-only PostgreSQL account
- Database credentials stored in environment variables
- Raw datasets excluded from GitHub
- Sensitive configuration excluded from Docker images
- No customer-level records displayed in the dashboard

The dashboard uses shared-password authentication
for academic demonstration purposes.

Database credentials and dashboard passwords
must never be committed to GitHub.

## Limitations

- Observational associations do not establish causation.
- GMV is not profit or realized platform revenue.
- Missing payments limit financial reconciliation.
- Replacement prices are estimates.
- Review selection may introduce bias.
- Retention windows differ between customers.
- Failed-order basket value is not confirmed lost revenue.
- Recommendation priorities require further validation.

## Investment conclusion

Place Laurier demonstrates growth potential and
strong revenue contribution from repeat customers.

However, delivery reliability, seller concentration,
customer retention and financial reconciliation
require further investigation.

Investment consideration remains conditional on
additional financial and operational due diligence.

## Project status

- Notebook executed successfully.
- Fresh-clone notebook execution passed.
- PostgreSQL integration completed.
- Interactive dashboard implemented and tested.
- Docker deployment tested locally.
- Render cloud deployment completed.
- Read-only database access verified.
- Private GitHub repository configured.
- Final notebook completed; preliminary privacy checks passed.

---

**Abdelhafid Masmi**  
Vanier College — AI Development Project  
Sprint 1 — Data Analyst

## AI Disclosure

I used ChatGPT as an AI assistant throughout this project to support code development, debugging, verification, statistical analysis, visualization, and documentation.

## Secure Dashboard Architecture

The dashboard uses a restricted PostgreSQL account
(laurier_dashboard) and aggregate-only SQL reporting.

- Raw customer and transaction tables are inaccessible
  to the dashboard account.
- Protected materialized views accelerate SQL calculations.
- Interactive filters operate on one dimension at a time.
- Small customer groups are suppressed where applicable.
- Database credentials are excluded from Git.
- Dashboard access requires password authentication.
- Nine database access-denial tests passed.
- Optimized aggregate query execution: 1.62 seconds
  in local testing.

Materialized views require refreshing when source data changes.

### Privacy and Quebec Law 25

Customer location and language preferences are handled
within the protected database and analytical environment.
The dashboard receives aggregated results rather than
customer-level records.

These safeguards reduce privacy risks but do not constitute
formal Law 25 compliance certification.

The secure dashboard migration and SQL optimization
were AI-assisted.
