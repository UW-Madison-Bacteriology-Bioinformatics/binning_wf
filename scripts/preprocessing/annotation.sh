#!/bin/bash

set -e

CPUS="$1"
SAMPLE="$2"

echo "CPUS: ${CPUS}"
echo "SAMPLE: ${SAMPLE}"

echo "Start annotation using Pprodigal (multithread wrapper)"

pprodigal -i ${SAMPLE}_scaffolds.fasta \
	-d ${SAMPLE}_genes.fasta \
	-p meta -C 4000 -T ${CPUS} \
	-a ${SAMPLE}.faa

ls -lht

echo "end"
