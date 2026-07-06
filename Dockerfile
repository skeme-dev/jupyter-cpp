FROM condaforge/miniforge3:latest

# --- C++-Kernel + JupyterLab -------------------------------------------------
# xeus-cling ist auf conda-forge fuer linux-64 (amd64) verfuegbar.
RUN mamba install -y -c conda-forge \
        xeus-cling \
        jupyterlab \
        nlohmann_json \
    && mamba clean -a -y

# Optional: haeufig genutzte C++-Libs, damit die Tutorial-Beispiele laufen
RUN mamba install -y -c conda-forge \
        eigen \
        fmt \
        xwidgets \
    && mamba clean -a -y

# --- Non-root User -----------------------------------------------------------
ARG NB_USER=jovyan
ARG NB_UID=1000
RUN useradd -m -u ${NB_UID} ${NB_USER}
USER ${NB_USER}
WORKDIR /home/${NB_USER}/work

# Tutorial-Notebook mit ausliefern (muss im Build-Context liegen)
COPY --chown=${NB_UID}:${NB_UID} cpp_jupyter_tutorial.ipynb ./

EXPOSE 8888

# Token wird ueber die Umgebungsvariable JUPYTER_TOKEN gesetzt (siehe compose).
# jupyter_server liest JUPYTER_TOKEN automatisch als Default-Token.
CMD ["jupyter", "lab", \
     "--ip=0.0.0.0", \
     "--port=8888", \
     "--no-browser", \
     "--ServerApp.root_dir=/home/jovyan/work", \
     "--ServerApp.trust_xheaders=True"]
