#!/usr/bin/env bash
set -euo pipefail

YEAR=$(date +%Y)
MONTH=$(date +%m)
DAY=$(date +%d)
NOW=$(date +"%Y-%m-%d_%H-%M-%S")

echo "Downloading input from ${S3_INPUT_URI}..."
aws s3 cp "${S3_INPUT_URI}" input.zip

echo "Running LogShark..."

dotnet /app/out/LogShark.dll input.zip

if [[ ! -d "./Output" ]]; then
    echo "Output directory was not created."
    exit 1
fi

subdirs=()
while IFS= read -r -d '' d; do
  subdirs+=("$d")
done < <(find ./Output -mindepth 1 -maxdepth 1 -type d -print0)

case ${#subdirs[@]} in
  0)
    echo "No subdirectories found in './Output'" >&2
    exit 1
    ;;
  1)
    subdir="${subdirs[0]}"
    ;;
  *)
    # More than one: pick the most recently modified
    subdir=$(ls -td "${subdirs[@]}" | head -n 1)
    echo "Warning: ${#subdirs[@]} subdirectories found; using newest" >&2
    ;;
esac

echo "Logshark Output saved locally to: $subdir"

echo "Uploading results to: ${S3_OUTPUT_URI}..."
aws s3 cp "./${subdir}" "${S3_OUTPUT_URI}year=${YEAR}/month=${MONTH}/day=${DAY}/${NOW}/" \
    --recursive

echo "Upload completed..."

exit 0
