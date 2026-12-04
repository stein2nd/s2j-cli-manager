#!/usr/bin/env bash
# S2J CLI Manager — ローカルテストの入口 (`npm run test:local`)。
#
# 本製品は macOS 専用 (Package.swift: macOS 15+、アプリターゲット CLIManagerApp)。
# Cozy Brew 由来の「統合版」スクリプト (iOS / iPadOS シミュレーター) は CLI Manager では使いません。
# 実装・オプションの正本: scripts/test-local_macOS.sh
#
# Usage:
#   ./scripts/test-local.sh [オプション]
#   npm run test:local -- [オプション]
#
# 例:
#   npm run test:local
#   npm run test:local -- --scheme-name CLIManagerApp
#   npm run test:local:macOS   # 同一実体を直接呼ぶ場合
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
exec "${SCRIPT_DIR}/test-local_macOS.sh" "$@"