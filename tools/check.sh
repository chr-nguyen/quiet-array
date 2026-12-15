#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
"$project_dir/run.sh" --headless --editor --import --quit
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/smoke.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/interaction.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/physical_world.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/hills.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/home_decor.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/truck.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/landmarks.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/roadside.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/world_fixes.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/driving_view.gd
"$project_dir/run.sh" --headless --fixed-fps 60 --script res://tests/roof_lounge.gd
