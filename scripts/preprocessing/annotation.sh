#!/bin/bash

set -e

CPUS="$1"
SAMPLE="$2"
ASSEMBLY_TYPE="$3"

echo "CPUS: ${CPUS}"
echo "SAMPLE: ${SAMPLE}"
echo "ASSEMBLY_TYPE: ${ASSEMBLY_TYPE}"

echo "Start annotation using Pprodigal (multithread wrapper)"

pprodigal -i ${SAMPLE}_${ASSEMBLY_TYPE}.fasta \
	-d ${SAMPLE}_genes.fasta \
	-p meta -C 4000 -T ${CPUS} \
	-a ${SAMPLE}.faa

ls -lht

echo "end"
