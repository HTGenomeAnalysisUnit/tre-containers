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

# Point reticulate to the base micromamba Python and avoid /bin/gtar lookup on Chainguard
ENV RETICULATE_PYTHON=/mamba_envs/bin/python
ENV TAR=tar

# Install CRAN-only R packages (tmbstan and hmmTMB) without upgrading conda-managed R packages
RUN micromamba run -n base Rscript -e "\
    Sys.setenv(TAR = Sys.which('tar')); \
    options(repos = c(CRAN = 'https://cloud.r-project.org')); \
    if (getRversion() < '4.5.0') { \
        remotes::install_version('tmbstan', version = '1.0.9', upgrade = 'never'); \
    } \
    remotes::install_cran('hmmTMB', upgrade = 'never'); \
    if (!requireNamespace('hmmTMB', quietly = TRUE)) stop('hmmTMB install failed'); \
    cat('hmmTMB version:', as.character(packageVersion('hmmTMB')), '\n'); \
"

# Register IRkernel system-wide so R is available in JupyterLab / Notebook in the container
RUN micromamba run -n base Rscript -e "\
    IRkernel::installspec(name = 'ir', displayname = paste('R', getRversion()), user = FALSE) \
" && micromamba run -n base jupyter kernelspec list

ENTRYPOINT ["micromamba", "run", "-n", "base"]