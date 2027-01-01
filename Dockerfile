# The digest fixes the exact image, with its R version and the date its packages come from.
# A newer image can change the results, so rerun run.R and stability.R when you update it.
# It is built for amd64 only, so name the platform: Apple Silicon Macs then emulate it.
FROM --platform=linux/amd64 rocker/verse:4.6.2@sha256:462c90d1d07448fa42222f1d25d5a9824f02de4cdfece482bb96b821b5cef005
RUN install2.r --error --skipinstalled sandwich ranger lintr
# One thread per process, because the model search already runs several processes at once.
ENV OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
WORKDIR /work
# Not root, so the files it writes belong to an ordinary user.
USER rstudio
CMD ["Rscript", "run.R"]
