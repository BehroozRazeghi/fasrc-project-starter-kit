#!/bin/bash
#SBATCH -J proj_sweep
#SBATCH -A calmon_lab
#SBATCH -p serial_requeue
#SBATCH -t 0-02:00
#SBATCH -c 2
#SBATCH --mem=6G
#SBATCH --array=0-5
#SBATCH -o logs/%x_%A_%a.out
#SBATCH -e logs/%x_%A_%a.err

# --- Project config + common preamble ---
[[ -f "$PROJ_HOME/configs/project.env" ]] && source "$PROJ_HOME/configs/project.env"
source "$PROJ_HOME/configs/job_preamble.sh"

# Define per-task argument sets (edit as needed)
CFGS=(
  "--epochs 3 --batch-size 64"
  "--epochs 3 --batch-size 96"
  "--epochs 3 --batch-size 128"
  "--epochs 5 --batch-size 64 --seed 2025"
  "--epochs 5 --batch-size 96 --seed 2025"
  "--epochs 5 --batch-size 128 --seed 2025"
)

IDX=${SLURM_ARRAY_TASK_ID:?}
[[ -n "${CFGS[$IDX]:-}" ]] || { echo "No CFGS entry for index $IDX"; exit 2; }
ARGS=${CFGS[$IDX]}

export RUN_DIR="${RUN_ROOT}/${SLURM_ARRAY_JOB_ID}_${IDX}"
export OUT_DIR="${OUT_ROOT}/${SLURM_ARRAY_JOB_ID}_${IDX}"
mkdir -p "$RUN_DIR" "$OUT_DIR"

EXTRA_ARGS=("$@")

if [[ -n "${ENTRYPOINT_MODULE:-}" ]]; then
  python -m "$ENTRYPOINT_MODULE" \
    --data-root "$DATA_ROOT" \
    --out "$OUT_DIR" \
    --run-dir "$RUN_DIR" \
    ${ARGS} \
    "${EXTRA_ARGS[@]}"
else
  python "$ENTRYPOINT" \
    --data-root "$DATA_ROOT" \
    --out "$OUT_DIR" \
    --run-dir "$RUN_DIR" \
    ${ARGS} \
    "${EXTRA_ARGS[@]}"
fi


