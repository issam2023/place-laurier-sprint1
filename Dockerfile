FROM python:3.12-slim

WORKDIR /app

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PORT=8501

COPY requirements-render.txt .

RUN pip install --no-cache-dir -r requirements-render.txt

COPY app/ ./app/
COPY src/ ./src/

EXPOSE 8501

CMD ["sh", "-c", "exec streamlit run app/dashboard.py --server.address=0.0.0.0 --server.port=$PORT --server.headless=true"]
