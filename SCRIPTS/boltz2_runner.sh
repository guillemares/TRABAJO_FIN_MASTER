#!/bin/bash
#SBATCH -J boltz
#SBATCH -c 32
#SBATCH --mem-per-cpu=3952M
#SBATCH --gres=gpu:a100:1
#SBATCH -t 02:00:00

# Cargar módulos del sistema CESGA
module --force purge
module load cesga/system boltz/2.2.1

# Ignorar paquetes instalados en ~/.local (como NumPy 2.2)
export PYTHONNOUSERSITE=1

# Directorios de entrada y salida
INP_PATH="../RESULTS/MSA/"
OUT_PATH="../RESULTS/STRUCTURES/BOLTZ2/"
INP_FILE=""

# Ejecutar Boltz
boltz predict "$INPUT_PATH$INP_FILE" --out_dir "$OUTPUT_PATH" --devices 1
