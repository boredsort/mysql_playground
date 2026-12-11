FROM python:3.12-slim

RUN pip install --no-cache-dir faker pymysql

COPY generate.py /generate.py
ENTRYPOINT ["python", "/generate.py"]
