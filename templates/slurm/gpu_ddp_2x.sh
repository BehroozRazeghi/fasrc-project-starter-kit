#!/bin/bash
#SBATCH -J proj_ddp2
#SBATCH -A calmon_lab
#SBATCH -p gpu
#SBATCH --gres=gpu:2
#SBATCH -t 0-06:00
#SBATCH -c 16
#SBATCH --mem=64G
#SBATCH -o logs/%x_%j.out
#SBATCH -e logs/%x_%j.err

# --- Project config + common preamble ---
[[ -f "$PROJ_HOME/configs/project.env" ]] && source "$PROJ_HOME/configs/project.env"
source "$PROJ_HOME/configs/job_preamble.sh"

nvidia-smi || true
export MASTER_ADDR=localhost
export MASTER_PORT=${MASTER_PORT:-29500}

export RUN_DIR="${RUN_ROOT}/${SLURM_JOB_ID}"
export OUT_DIR="${OUT_ROOT}/${SLURM_JOB_ID}"
mkdir -p "$RUN_DIR" "$OUT_DIR"

EXTRA_ARGS=("$@")

if [[ -n "${ENTRYPOINT_MODULE:-}" ]]; then
  torchrun --standalone --nproc_per_node=2 -m "$ENTRYPOINT_MODULE" \
    --data-root "$DATA_ROOT" \
    --out "$OUT_DIR" \
    --run-dir "$RUN_DIR" \
    "${EXTRA_ARGS[@]}"
else
  torchrun --standalone --nproc_per_node=2 "$ENTRYPOINT" \
    --data-root "$DATA_ROOT" \
    --out "$OUT_DIR" \
    --run-dir "$RUN_DIR" \
    "${EXTRA_ARGS[@]}"
fi

