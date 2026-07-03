#!/usr/bin/env bash
# install-skills.sh — Instala as skills do automation-tests-agent no Claude
# Uso: bash install-skills.sh [--target <path>]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"

# Detectar diretório de skills do Claude
TARGET="${1:-}"
if [ "$TARGET" = "--target" ]; then
  TARGET="${2:-}"
fi

if [ -z "$TARGET" ]; then
  # Tentar detectar automaticamente
  if [ -d "$HOME/.claude/skills/user" ]; then
    TARGET="$HOME/.claude/skills/user"
  elif [ -d "/mnt/skills/user" ]; then
    TARGET="/mnt/skills/user"
  else
    TARGET="$HOME/.claude/skills/user"
    mkdir -p "$TARGET"
  fi
fi

echo "🔧 Instalando skills do automation-tests-agent"
echo "   De: $REPO_DIR/skills/"
echo "   Para: $TARGET/"
echo ""

# Copiar cada skill
for skill_dir in "$REPO_DIR"/skills/*/; do
  skill_name=$(basename "$skill_dir")
  echo "📦 Instalando skill: $skill_name"
  cp -r "$skill_dir" "$TARGET/$skill_name"
done

# Tornar scripts executáveis
find "$TARGET" -name "*.sh" -exec chmod +x {} \;

echo ""
echo "✅ Skills instaladas com sucesso!"
echo ""
echo "📁 Skills disponíveis:"
for skill_dir in "$TARGET"/*/; do
  if [ -f "$skill_dir/SKILL.md" ]; then
    skill_name=$(basename "$skill_dir")
    echo "   • $skill_name"
  fi
done
echo ""
echo "🚀 Abra o Claude e use comandos como:"
echo '   "Analise o repositório em /meu/projeto"'
echo '   "Gere testes de API para o módulo users"'
echo '   "Crie testes E2E para o fluxo de login"'
echo '   "Revise a qualidade dos meus testes"'
