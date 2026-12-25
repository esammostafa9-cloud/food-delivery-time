# The versioned image fixes the R version and the package snapshot date.
# It is built for amd64 only, so name the platform: Apple Silicon Macs then emulate it.
FROM --platform=linux/amd64 rocker/verse:4.6.1
RUN install2.r --error --skipinstalled sandwich ranger lintr
# One thread per process, because the model search already runs several processes at once.
ENV OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
WORKDIR /work
# Not root, so the files it writes belong to an ordinary user.
USER rstudio
CMD ["Rscript", "run.R"]
