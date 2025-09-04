# FASRC Project Starter Kit

> Minimal helper kit I (Behrooz) use to stand up ML/DS projects on **Harvard FAS RC** with **Slurm**.
> One command to switch projects, consistent folders, and ready-to-run job templates (CPU/GPU/arrays/DDP).

## Quick Start

```bash
# 1) Get the kit and source helpers
git clone https://github.com/<your-username>/<your-repo>.git ~/fasrc-project-starter-kit
echo 'source ~/fasrc-project-starter-kit/projenv.sh' >> ~/.bashrc   # or ~/.zshrc
source ~/.bashrc

# 2) Create/switch to a project (sets $PROJ_HOME, env, and cd)
workon MyProject

# 3) Copy templates into your project
mkdir -p "$PROJ_HOME/slurm" "$PROJ_HOME/configs"
rsync -av ~/fasrc-project-starter-kit/templates/slurm/ "$PROJ_HOME/slurm/"
cp -n  ~/fasrc-project-starter-kit/templates/configs/* "$PROJ_HOME/configs/"

# 4) Edit per-project settings
$EDITOR "$PROJ_HOME/configs/project.env"   # set REPO_DIR, ENTRYPOINT(_MODULE), data paths, etc.

# 5) (Optional) Create the Python env defined by this kit
mamba env create -f ~/fasrc-project-starter-kit/env/environment.yml -n myproject_env
mamba activate myproject_env

# 6) Submit a job (example)
sbatch "$PROJ_HOME/slurm/gpu_a100_train.sh"

```

## What’s Inside
- `projenv.sh`: small helpers (`workon`, `cdproj`, etc.) for per-project env + paths.
- `templates/slurm/`: CPU/GPU/array/DDP job templates.
- `env/environment.yml`: example conda/mamba env (adjust CUDA/Torch to your nodes).

## Notes
- Update `#SBATCH -A calmon_lab` and partitions in `slurm/*.sh` to your account/queues.
- Templates create `logs/`, `outs/`, `runs/` on submit; keep these in `.gitignore`.

— Behrooz
