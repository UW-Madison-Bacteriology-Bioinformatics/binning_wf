#!/bin/bash

# This runs MULTIQC on the chekm and gtdbtk output
# It looks for the files summary.tsv  in gtdbtk and quality_report.tsv for checkM2

ls

LIST_PATH="$(pwd)/sample_list.txt"

cd $STAGING/binning_wf
ls -lht
multiqc --file-list "$LIST_PATH"
