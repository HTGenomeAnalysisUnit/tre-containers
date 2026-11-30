FROM ghtrecontainers/python-chainguard:latest

LABEL Description="HMM pipeline environment with R and Python"
LABEL Author="Alice Flamigni"
LABEL Contact="alice.flamigni@fht.org"
LABEL version="1.0"

WORKDIR /opt
COPY graph_hmm_prior.tar.gz /opt/
RUN tar -xzvf graph_hmm_prior.tar.gz && rm -f graph_hmm_prior.tar.gz

COPY environment.yml /tmp/environment.yml
RUN micromamba install -y -n base -f /tmp/environment.yml && \
    rm -f /tmp/environment.yml && \
    micromamba clean --all --yes

# Point pipeline & reticulate to the base micromamba Python and avoid /bin/gtar lookup on Chainguard
ENV HMM_PYTHON=/mamba_envs/bin/python
ENV RETICULATE_PYTHON=/mamba_envs/bin/python
ENV TAR=tar

# Install CRAN-only R packages (tmbstan and hmmTMB) and register IRkernel for Jupyter
COPY install_cran.R /tmp/install_cran.R
RUN micromamba run -n base Rscript /tmp/install_cran.R && \
    rm -f /tmp/install_cran.R && \
    micromamba run -n base jupyter kernelspec list

ENTRYPOINT ["micromamba", "run", "-n", "base"]