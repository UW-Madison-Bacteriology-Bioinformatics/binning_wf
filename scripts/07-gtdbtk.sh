#!/bin/bash
set -e 

FOLDER="$1"
SAMPLE="$2"
CPUS="$3"
DB="$4"

echo "Folder is: $FOLDER"
echo "Sample is: $SAMPLE"
echo "Cpus is: $CPUS"
echo "Database path is: $DB"

echo "LOG: copy genomes"
mkdir genomes
cp ${FOLDER}/binning_wf/${SAMPLE}/bins/refined/${SAMPLE}_refine_bins_DASTool_bins/*.fa genomes/.

echo "LOG: list few first files"
ls genomes/* | head -n 5

export GTDBTK_DATA_PATH=${DB}
echo $GTDBTK_DATA_PATH

echo "LOG: start taxonomic assignment"
gtdbtk classify_wf --genome_dir genomes/ \
	--out_dir gtdb_output \
	--cpus ${CPUS} \
	--pplacer_cpus ${CPUS} \
	--tmpdir ./tmp/ \
	-x fa

echo "LOG: Zip output files."
tar czf ${SAMPLE}_gtdbtk_output.tar.gz gtdb_output

echo "LOG: Copy existing summary files to a separate directory, and we'll export that directory to staging"
mkdir -p ${SAMPLE}_summaries
cp gtdb_output/classify/gtdbtk.*.summary.tsv ${SAMPLE}_summaries/ 2>/dev/null || true
