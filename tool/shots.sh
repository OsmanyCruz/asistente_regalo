#!/usr/bin/env bash
# Uso: tool/shots.sh <carpeta> [etapas] [tamaños]
# Genera capturas (phoneP,phoneL,tablet) para revisar el diseño responsive.
SHOTS_DIR="$1" SHOTS_ONLY="$2" SHOTS_SIZES="$3" flutter test test/shots_test.dart 2>&1 | grep -E "overflowed|passed|failed" | sort | uniq -c
