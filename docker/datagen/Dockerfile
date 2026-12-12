FROM python:3.12-slim

# Pinned: a different Faker version generates different names for the same seed
RUN pip install --no-cache-dir faker==40.69.0 pymysql==1.2.4

COPY generate.py /generate.py
ENTRYPOINT ["python", "/generate.py"]
