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

# --- Fix: glibc-Header fuer cling -------------------------------------------
# cling kompiliert jede Zelle zur Laufzeit mit eingebautem clang. Ohne die
# libc-Header (features.h) segfaultet der Kernel beim ersten #include (Signal 11,
# Kernel-Restart-Schleife). sysroot_linux-64 liefert die Header; gxx_linux-64
# stellt den passenden Compiler-Wrapper fuer clings Pfad-Erkennung bereit;
# CPATH macht den Sysroot fuer clang/cling auffindbar.
# Eigene Layer -> die teuren mamba-Layer oben bleiben im Cache.
RUN mamba install -y -c conda-forge \
        sysroot_linux-64 \
        gxx_linux-64 \
    && mamba clean -a -y
ENV CPATH=/opt/conda/x86_64-conda-linux-gnu/sysroot/usr/include

# --- Non-root User -----------------------------------------------------------
# Kein festes -u: das Base-Image belegt UID 1000 bereits (sonst useradd exit 4).
# Das System vergibt die naechste freie UID und legt eine gleichnamige Gruppe an.
ARG NB_USER=cppuser
RUN useradd -m -s /bin/bash ${NB_USER} \
    && mkdir -p /workspace \
    && chown -R ${NB_USER}:${NB_USER} /workspace

USER ${NB_USER}
WORKDIR /workspace

# Tutorial-Notebook mit ausliefern (muss im Build-Context liegen)
COPY --chown=${NB_USER}:${NB_USER} cpp_jupyter_tutorial.ipynb ./

EXPOSE 8888

# Token wird ueber die Umgebungsvariable JUPYTER_TOKEN gesetzt (siehe compose).
# jupyter_server liest JUPYTER_TOKEN automatisch als Default-Token.
#
# allow_origin='*' + allow_remote_access: noetig hinter Reverse-Proxy (Coolify/Traefik),
# sonst lehnt jupyter_server die Kernel-WebSocket wegen Origin-Mismatch ab
# -> Oberflaeche laedt, aber Kernel bleibt auf "Connecting".
CMD ["jupyter", "lab", \
     "--ip=0.0.0.0", \
     "--port=8888", \
     "--no-browser", \
     "--ServerApp.root_dir=/workspace", \
     "--ServerApp.trust_xheaders=True", \
     "--ServerApp.allow_origin=*", \
     "--ServerApp.allow_remote_access=True"]
