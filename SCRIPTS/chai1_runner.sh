#!/bin/bash
#SBATCH -J chai1
#SBATCH --cpus-per-task=32
#SBATCH --ntasks-per-node=1
#SBATCH --mem=96GB
#SBATCH --gres=gpu:a100:1
#SBATCH -t 01:30:00

module --force purge
module load cesga/2025 chai-lab/0.6.1 kalign/3.4.0

IN_FASTA=../RESULTS/MSA/
OUT_PATH=../RESULTS/STRUCTURES/CHAI1/

mkdir -p $OUT_PATH

# chai-lab fold $IN_FASTA $OUT_PATH