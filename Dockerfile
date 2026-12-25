# The versioned image fixes the R version and the package snapshot date.
FROM rocker/verse:4.6.1
RUN install2.r --error --skipinstalled sandwich ranger
WORKDIR /work
CMD ["Rscript", "run.R"]
