#!/bin/bash
set -e 

SAMPLE="$2"
MIN="$3"
ASSEMBLY_TYPE="$4"

echo "LOG: print help"
metabat2 -h

# run Metabat
echo "LOG: start binning"
# Order has to be command, options, then mandatory inputs
metabat2 -m ${MIN} --seed 123 -i ${SAMPLE}_${ASSEMBLY_TYPE}.fasta -a ${SAMPLE}_depth_all.txt -o bins_dir/${SAMPLE}_metabat2_bin
echo "LOG: done binning"

echo "LOG: count bins:"
ls bins_dir/${SAMPLE}_metabat2_bin* |wc -l

echo "LOG: zipping"
tar czf ${SAMPLE}_metabat2_bins.tar.gz bins_dir
echo "LOG: done"

