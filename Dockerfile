# Stage 1: install libraries
FROM python:3.12-slim AS builder
COPY app/requirements.txt .
RUN pip install --prefix=/install -r requirements.txt

# Stage 2: final image
FROM python:3.12-slim
WORKDIR /app
COPY --from=builder /install /usr/local
COPY app/main.py .
RUN useradd appuser
USER appuser
EXPOSE 5000
HEALTHCHECK CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')"
CMD ["python", "main.py"]
