# The digest fixes the exact image, with its R version and the date its packages come from.
# A newer image can change the results, so rerun run.R and stability.R when you update it.
# It is built for amd64 only, so name the platform: Apple Silicon Macs then emulate it.
FROM --platform=linux/amd64 rocker/verse:4.6.1@sha256:303875d6c1ddc616234ca3e7ae9fab97e4cf063673c2ab26eb3d7f79177d06a4
RUN install2.r --error --skipinstalled sandwich ranger lintr
# One thread per process, because the model search already runs several processes at once.
ENV OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
WORKDIR /work
# Not root, so the files it writes belong to an ordinary user.
USER rstudio
CMD ["Rscript", "run.R"]
