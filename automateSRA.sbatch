#!/usr/bin/env bash

######################################
# SLURM JOB CONFIGURATION
######################################

#SBATCH --job-name=download_SRA             # Job name
#SBATCH --nodes=1                           # Number of nodes
#SBATCH --ntasks=3                          # Number of parallel threads (used by fasterq-dump -e)
#SBATCH --time=08:00:00                     # Time limit for the job (HH:MM:SS)
#SBATCH --partition=day-long-cpu            # Partition or queue name on your cluster
#SBATCH --output=log-download-%j.txt        # Standard output log file (%j = job ID)

# Usage:
# sbatch automateSRA.sbatch srr_list.txt
# srr_list.txt is a plain text file with one SRR accession per line (e.g., SRR12345678)

######################################
# ENVIRONMENT SETUP
######################################

# Check that an input file was provided
if [ -z "$1" ]; then
    echo "Usage: sbatch $0 <SRR_list_file>"
    exit 1
fi

# Activate conda environment with fasterq-dump and vdb-validate installed
eval "$(conda shell.bash hook)"
conda activate fasterq-dump

# Set output directory for downloaded FASTQ files
OUTDIR="../01_input"
mkdir -p "$OUTDIR"    # Create the directory if it doesn't exist

######################################
# MAIN LOOP: DOWNLOAD + VALIDATE
######################################

# Read each line of the input file (each line should be one SRR ID)
while read -r line; do
    echo "[$(date)] Processing $line"   # Log start time and SRR ID

    # Download the FASTQ files using fasterq-dump
    # -e: number of threads
    # --split-files: splits paired-end reads into *_1.fastq and *_2.fastq
    # -O: output directory
    fasterq-dump -e "$SLURM_NTASKS" --split-files "$line" -O "$OUTDIR"

    # Check if the download succeeded
    if [ $? -ne 0 ]; then
        echo "[ERROR] Download failed for $line" >> failed_downloads.log
        continue   # Skip to the next SRR if download failed
    fi

    # Validate the downloaded .sra file (useful for detecting corruption)
    # Note: vdb-validate uses the SRA cache and may not need full path
    vdb-validate "$line"
    if [ $? -ne 0 ]; then
        echo "[ERROR] Validation failed for $line" >> failed_validations.log
    fi

    echo "[$(date)] Completed $line"    # Log completion time for this SRR

done < "$1"   # "$1" is the first argument passed to the script: the SRR list file

