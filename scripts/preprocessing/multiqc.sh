#!/bin/bash

#set -e
# This runs MULTIQC on the chekm and gtdbtk output
# It looks for the files summary.tsv  in gtdbtk and quality_report.tsv for checkM2

echo "List Paths"

LIST_PATH="$(pwd)/sample_list.txt"

echo "Staging folder is: $STAGING"

echo "CD into the reads folder..."
cd $STAGING/reads

echo "Now in the reads folder...$(ls)"


echo "Get the files under the fastqc/ and the kraken2/ folders:"

FILES=()
while IFS= read -r sample || [ -n "$sample" ]; do
    sample=$(echo "$sample" | tr -d '\r' | xargs)
    [ -z "$sample" ] && continue
    for f in "fastqc/${sample}_1_fastqc.zip" "fastqc/${sample}_2_fastqc.zip" "kraken2/${sample}_report_fullDB.txt"; do
        [ -f "$f" ] && FILES+=("$f")
    done
done < "$LIST_PATH"

if [ ${#FILES[@]} -eq 0 ]; then
    echo "Error: No matching files found."
    exit 1
fi

multiqc "${FILES[@]}"
