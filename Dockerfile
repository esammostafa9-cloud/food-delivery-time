# The versioned image fixes the R version and the package snapshot date.
FROM rocker/verse:4.6.1
RUN install2.r --error --skipinstalled sandwich ranger
# One thread per process, because the model search already runs several processes at once.
ENV OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
WORKDIR /work
CMD ["Rscript", "run.R"]
