#!/bin/bash
#SBATCH -J proj_h200
#SBATCH -A calmon_lab
#SBATCH -p gpu_h200
#SBATCH --gres=gpu:1
#SBATCH -t 0-02:00
#SBATCH -c 8
#SBATCH --mem=32G
#SBATCH -o logs/%x_%j.out
#SBATCH -e logs/%x_%j.err

# --- Project config + common preamble ---
[[ -f "$PROJ_HOME/configs/project.env" ]] && source "$PROJ_HOME/configs/project.env"
source "$PROJ_HOME/configs/job_preamble.sh"

nvidia-smi || true

# --- Per-job dirs ---
export RUN_DIR="${RUN_ROOT}/${SLURM_JOB_ID}"
export OUT_DIR="${OUT_ROOT}/${SLURM_JOB_ID}"
mkdir -p "$RUN_DIR" "$OUT_DIR"

EXTRA_ARGS=("$@")

if [[ -n "${ENTRYPOINT_MODULE:-}" ]]; then
  python -m "$ENTRYPOINT_MODULE" \
    --data-root "$DATA_ROOT" \
    --out "$OUT_DIR" \
    --run-dir "$RUN_DIR" \
    "${EXTRA_ARGS[@]}"
else
  python "$ENTRYPOINT" \
    --data-root "$DATA_ROOT" \
    --out "$OUT_DIR" \
    --run-dir "$RUN_DIR" \
    "${EXTRA_ARGS[@]}"
fi

