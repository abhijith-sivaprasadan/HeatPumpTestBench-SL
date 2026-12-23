#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
matlab -batch "run('RUN_ME.m')"
