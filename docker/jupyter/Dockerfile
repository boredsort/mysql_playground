FROM python:3.12-slim

RUN pip install --no-cache-dir \
      jupyterlab \
      jupysql \
      pymysql \
      pandas \
      matplotlib

# Runs as the host user (see docker-compose.yaml), which has no home directory
ENV HOME=/tmp \
    JUPYTER_RUNTIME_DIR=/tmp/jupyter-runtime \
    MPLCONFIGDIR=/tmp/matplotlib

WORKDIR /notebooks
EXPOSE 8888

# No token or password: the port is bound to 127.0.0.1 by default (BIND_ADDRESS)
CMD ["jupyter", "lab", "--ip=0.0.0.0", "--port=8888", "--no-browser", \
     "--IdentityProvider.token=", "--ServerApp.password=", "--ServerApp.root_dir=/notebooks"]
