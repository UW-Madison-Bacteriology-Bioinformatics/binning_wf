#!/bin/bash

set -e

FOLDER="$1"
SAMPLE="$2"

echo "LOG: Folder: $FOLDER"
echo "LOG: Sample: $SAMPLE"

DEPTH_DIR="${FOLDER}/binning_wf/${SAMPLE}/depths"
OUT_DEPTH="${SAMPLE}_depth_all.txt"

# Collect all per-sample depth files into an array
shopt -s nullglob
DEPTH_FILES=( "${DEPTH_DIR}/${SAMPLE}_vs_"*.depth.txt )
shopt -u nullglob

echo "LOG: how many depth txt files?"
echo "${#DEPTH_FILES[@]}"

if [ "${#DEPTH_FILES[@]}" -eq 0 ]; then
    echo "ERROR: No depth files found matching ${DEPTH_DIR}/${SAMPLE}_vs_*.depth.txt" >&2
    exit 1
fi

echo "LOG: merging per-sample depth files into ${OUT_DEPTH}"

# Merge columns 4 & 5 from each .depth.txt file, keep contigName & contigLen from the first,
# and recalculate totalAvgDepth (sum of all sample depth columns) for MetaBAT2 compatibility
python3 - "${OUT_DEPTH}" "${DEPTH_FILES[@]}" <<'EOF'
import sys

out_path = sys.argv[1]
files = sys.argv[2:]

# Open all depth files simultaneously (assumes identical contig row order)
handles = [open(f, "r") for f in files]
try:
    with open(out_path, "w") as out:
        # Process header
        headers = [h.readline().rstrip("\n").split("\t") for h in handles]
        merged_header = headers[0][:3]
        for cols in headers:
            merged_header.extend(cols[3:5])
        out.write("\t".join(merged_header) + "\n")

        # Process contig rows
        while True:
            lines = [h.readline() for h in handles]
            if not lines[0]:
                break
            rows = [line.rstrip("\n").split("\t") for line in lines]
            contig_name = rows[0][0]
            contig_len = rows[0][1]

            sample_cols = []
            total_depth = 0.0
            for r in rows:
                if r[0] != contig_name:
                    raise ValueError(f"Contig order mismatch: {r[0]} != {contig_name}")
                depth_val = float(r[3])
                total_depth += depth_val
                sample_cols.extend(r[3:5])

            out.write(f"{contig_name}\t{contig_len}\t{total_depth:.6g}\t" + "\t".join(sample_cols) + "\n")
finally:
    for h in handles:
        h.close()
EOF

ls -lh "${OUT_DEPTH}"
head -n 5 "${OUT_DEPTH}"
echo "LOG: done merging depths"
