#!/usr/bin/env bash
# Harvard FAS RC — project bootstrap
# Example:
#   LAB_ACCOUNT=calmon_lab PROJ=Project2 BOOT_ENV=1 SMOKE=1 bash scripts/bootstrap.sh

set -o errexit -o pipefail

: "${LAB_ACCOUNT:=calmon_lab}"
: "${PROJ:=MyProject}"
: "${BOOT_ENV:=0}"     # 1 to create env from env/environment.yml or minimal set
: "${SMOKE:=0}"        # 1 to submit a short gpu smoke job

ROOT="${HOME}/fasrc-project-starter-kit"
source "${ROOT}/projenv.sh"

useproj "${PROJ}"

# Copy templates if project slurm dir is empty
if [[ -z "$(ls -A "${PROJ_HOME}/slurm" 2>/dev/null || true)" ]] \
   && compgen -G "${ROOT}/templates/slurm/*.sh" > /dev/null; then
  cp -n "${ROOT}/templates/slurm/"*.sh "${PROJ_HOME}/slurm/"
  echo "[bootstrap] Slurm templates copied to ${PROJ_HOME}/slurm/"
fi

# Copy default configs if missing
if [[ ! -f "${PROJ_HOME}/configs/project.env" ]] && [[ -f "${ROOT}/templates/configs/project.env" ]]; then
  mkdir -p "${PROJ_HOME}/configs"
  cp -n "${ROOT}/templates/configs/project.env" "${PROJ_HOME}/configs/project.env"
  echo "[bootstrap] Wrote default configs/project.env"
fi
if [[ ! -f "${PROJ_HOME}/configs/job_preamble.sh" ]] && [[ -f "${ROOT}/templates/configs/job_preamble.sh" ]]; then
  mkdir -p "${PROJ_HOME}/configs"
  cp -n "${ROOT}/templates/configs/job_preamble.sh" "${PROJ_HOME}/configs/job_preamble.sh"
  echo "[bootstrap] Wrote configs/job_preamble.sh"
fi

# Seed minimal entrypoint if missing
if [[ ! -f "${ENTRYPOINT}" ]]; then
  cat > "${ENTRYPOINT}" <<'PY'
import argparse, os, time, json
p=argparse.ArgumentParser()
p.add_argument("--config")
p.add_argument("--data-root", required=True)
p.add_argument("--out", required=True)
p.add_argument("--run-dir", required=True)
p.add_argument("--epochs", type=int, default=2)
p.add_argument("--batch-size", type=int, default=64)
p.add_argument("--num-workers", type=int, default=4)
p.add_argument("--seed", type=int, default=1337)
a=p.parse_args()
os.makedirs(a.out, exist_ok=True); os.makedirs(a.run_dir, exist_ok=True)
with open(os.path.join(a.out, "meta.json"), "w") as f: json.dump(vars(a), f, indent=2)
for ep in range(1, a.epochs+1):
  time.sleep(0.3)
  open(os.path.join(a.run_dir, f"epoch_{ep:03d}.log"), "w").write("ok\n")
print("DONE:", a.out)
PY
  chmod +x "${ENTRYPOINT}"
  echo "[bootstrap] Wrote ${ENTRYPOINT}"
fi


# Create environment (mamba-preferred, conda-fallback), using the same name projenv.sh set
if [[ "${BOOT_ENV}" == "1" ]]; then
  module purge
  module load "${CONDA_MODULE:-Mambaforge/23.11.0-fasrc01}"

  # Choose base path from mamba or conda, then source conda.sh
  if command -v mamba >/dev/null 2>&1; then
    BASE="$(mamba info --base)"
  else
    BASE="$(conda info --base)"
  fi

  # shellcheck disable=SC1091
  source "${BASE}/etc/profile.d/conda.sh" || { echo "[bootstrap] cannot source conda.sh"; exit 1; }
   
  # Keep exactly the env name your helper set (from useproj)
  ENV_NAME="${CONDA_ENV}"   # e.g., project1_env, project2_env
  : "${ENV_NAME:?CONDA_ENV not set; did useproj run correctly?}"
  echo "[bootstrap] Target env: ${ENV_NAME}"

  # Does the env already exist?
  if conda env list | awk 'NR>2 {print $1}' | sed 's/^\*//' | grep -xq "${ENV_NAME}"; then
    echo "[bootstrap] Env ${ENV_NAME} already exists."
  else
    if [[ -f "${ROOT}/env/environment.yml" ]]; then
      if command -v mamba >/dev/null 2>&1; then
        mamba env create -n "${ENV_NAME}" -f "${ROOT}/env/environment.yml"
      else
        conda env create -n "${ENV_NAME}" -f "${ROOT}/env/environment.yml"
      fi
    else
      if command -v mamba >/dev/null 2>&1; then
        mamba create -y -n "${ENV_NAME}" python=3.10
      else
        conda create -y -n "${ENV_NAME}" python=3.10
      fi
      conda activate "${ENV_NAME}"
      python -m pip install -U pip wheel setuptools
      pip install numpy scipy pandas tqdm rich pyyaml
      # Adjust CUDA wheel index if needed for your partition/driver
      pip install --index-url https://download.pytorch.org/whl/cu121 torch torchvision torchaudio
      conda deactivate
    fi
  fi
  echo "[bootstrap] Environment ${ENV_NAME} ready."
fi


# Optional: submit a short GPU smoke test
if [[ "${SMOKE}" == "1" ]]; then
  if [[ -f "${PROJ_HOME}/slurm/gpu_a100_train.sh" ]]; then
    if command -v sbatch >/dev/null 2>&1; then
      sbatch "${PROJ_HOME}/slurm/gpu_a100_train.sh"
      echo "[bootstrap] Submitted GPU smoke job."
    else
      echo "[bootstrap] sbatch not found in PATH."
    fi
  else
    echo "[bootstrap] No GPU template found to submit."
  fi
fi

echo "[bootstrap] Done for project ${PROJ}."
