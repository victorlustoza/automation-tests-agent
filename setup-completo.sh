#!/usr/bin/env bash
# setup-completo.sh — Setup completo do automation-tests-agent no Ubuntu
# Uso: bash setup-completo.sh
#
# O que faz:
#   1. Verifica pré-requisitos (node, git, claude)
#   2. Instala skills globalmente em ~/.claude/skills/
#   3. Instala agents como skills (com SKILL.md)
#   4. Torna scripts executáveis
#   5. Cria CLAUDE.md no repo-alvo (se fornecido)
#   6. Valida tudo

set -euo pipefail

# ============================================================
# Cores
# ============================================================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

ok()   { echo -e "${GREEN}✅ $1${NC}"; }
warn() { echo -e "${YELLOW}⚠️  $1${NC}"; }
fail() { echo -e "${RED}❌ $1${NC}"; }
info() { echo -e "${BLUE}ℹ️  $1${NC}"; }

# ============================================================
# Detectar onde está o automation-tests-agent
# ============================================================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Se rodou de dentro do repo
if [ -f "$SCRIPT_DIR/README.md" ] && grep -q "automation-tests-agent" "$SCRIPT_DIR/README.md" 2>/dev/null; then
  REPO_DIR="$SCRIPT_DIR"
elif [ -f "$SCRIPT_DIR/../README.md" ] && grep -q "automation-tests-agent" "$SCRIPT_DIR/../README.md" 2>/dev/null; then
  REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
else
  # Tentar paths comuns
  for candidate in \
    "$HOME/Projetos/automation-tests-agent" \
    "$HOME/projetos/automation-tests-agent" \
    "$HOME/Projects/automation-tests-agent" \
    "$(pwd)"; do
    if [ -d "$candidate/skills" ] && [ -d "$candidate/agents" ]; then
      REPO_DIR="$candidate"
      break
    fi
  done
fi

if [ -z "${REPO_DIR:-}" ] || [ ! -d "${REPO_DIR}/skills" ]; then
  fail "Não encontrei o repositório automation-tests-agent."
  echo "   Rode este script de dentro do repositório:"
  echo "   cd ~/Projetos/automation-tests-agent && bash setup-completo.sh"
  exit 1
fi

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║      automation-tests-agent — Setup Completo        ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""
info "Repositório: $REPO_DIR"
echo ""

# ============================================================
# 1. Verificar pré-requisitos
# ============================================================
echo "━━━ 1/5 Verificando pré-requisitos ━━━"

# Node.js
if command -v node &>/dev/null; then
  NODE_VERSION=$(node -v)
  ok "Node.js $NODE_VERSION"
else
  fail "Node.js não encontrado"
  echo "   Instale: curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash - && sudo apt-get install -y nodejs"
  exit 1
fi

# npm
if command -v npm &>/dev/null; then
  ok "npm $(npm -v)"
else
  fail "npm não encontrado"
  exit 1
fi

# Git
if command -v git &>/dev/null; then
  ok "Git $(git --version | cut -d' ' -f3)"
else
  fail "Git não encontrado"
  echo "   Instale: sudo apt-get install -y git"
  exit 1
fi

# Claude Code (opcional mas recomendado)
if command -v claude &>/dev/null; then
  ok "Claude Code instalado"
else
  warn "Claude Code não encontrado (npm install -g @anthropic-ai/claude-code)"
  echo "   As skills funcionam quando instalado. Continue? (s/n)"
  read -r CONTINUE
  [ "$CONTINUE" != "s" ] && exit 0
fi

echo ""

# ============================================================
# 2. Instalar skills globalmente
# ============================================================
echo "━━━ 2/5 Instalando skills em ~/.claude/skills/ ━━━"

SKILLS_TARGET="$HOME/.claude/skills"
mkdir -p "$SKILLS_TARGET"

for skill_dir in "$REPO_DIR"/skills/*/; do
  skill_name=$(basename "$skill_dir")
  if [ -f "$skill_dir/SKILL.md" ]; then
    cp -r "$skill_dir" "$SKILLS_TARGET/$skill_name"
    ok "Skill instalada: $skill_name"
  fi
done

echo ""

# ============================================================
# 3. Instalar agents como skills
# ============================================================
echo "━━━ 3/5 Instalando agents em ~/.claude/skills/ ━━━"

for agent_dir in "$REPO_DIR"/agents/*/; do
  agent_name=$(basename "$agent_dir")
  if [ -f "$agent_dir/AGENT.md" ]; then
    mkdir -p "$SKILLS_TARGET/$agent_name"
    # Copiar AGENT.md como SKILL.md para compatibilidade com Claude Code
    cp "$agent_dir/AGENT.md" "$SKILLS_TARGET/$agent_name/SKILL.md"
    # Copiar AGENT.md original também (referência)
    cp "$agent_dir/AGENT.md" "$SKILLS_TARGET/$agent_name/AGENT.md"

    # Extrair a description do AGENT.md para criar frontmatter SKILL.md válido
    # Se o AGENT.md não tem frontmatter YAML, adicionar um
    if ! head -1 "$SKILLS_TARGET/$agent_name/SKILL.md" | grep -q "^---"; then
      AGENT_TITLE=$(echo "$agent_name" | tr '-' ' ')
      TEMP_FILE=$(mktemp)
      cat > "$TEMP_FILE" << FRONTMATTER
---
name: $agent_name
description: >
  Agent que orquestra skills para $AGENT_TITLE. Use quando o usuário pedir
  para executar o fluxo de $AGENT_TITLE.
---

FRONTMATTER
      cat "$SKILLS_TARGET/$agent_name/SKILL.md" >> "$TEMP_FILE"
      mv "$TEMP_FILE" "$SKILLS_TARGET/$agent_name/SKILL.md"
    fi

    ok "Agent instalado: $agent_name"
  fi
done

echo ""

# ============================================================
# 4. Tornar scripts executáveis
# ============================================================
echo "━━━ 4/5 Configurando permissões ━━━"

SCRIPT_COUNT=$(find "$SKILLS_TARGET" -name "*.sh" -exec chmod +x {} \; -print | wc -l)
ok "$SCRIPT_COUNT scripts tornados executáveis"

echo ""

# ============================================================
# 5. Validar instalação
# ============================================================
echo "━━━ 5/5 Validando instalação ━━━"

INSTALLED_SKILLS=0
INSTALLED_AGENTS=0

for dir in "$SKILLS_TARGET"/*/; do
  name=$(basename "$dir")
  if [ -f "$dir/SKILL.md" ]; then
    if [ -f "$dir/AGENT.md" ]; then
      INSTALLED_AGENTS=$((INSTALLED_AGENTS + 1))
    else
      INSTALLED_SKILLS=$((INSTALLED_SKILLS + 1))
    fi
  fi
done

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║              Setup concluído!                       ║"
echo "╠══════════════════════════════════════════════════════╣"
echo "║                                                     ║"
echo "║  Skills instaladas:  $INSTALLED_SKILLS                              ║"
echo "║  Agents instalados:  $INSTALLED_AGENTS                              ║"
echo "║  Local: ~/.claude/skills/                           ║"
echo "║                                                     ║"
echo "╠══════════════════════════════════════════════════════╣"
echo "║  Itens instalados:                                  ║"
echo "║                                                     ║"

for dir in "$SKILLS_TARGET"/*/; do
  name=$(basename "$dir")
  if [ -f "$dir/SKILL.md" ]; then
    if [ -f "$dir/AGENT.md" ]; then
      printf "║  🤖 %-46s  ║\n" "$name (agent)"
    else
      printf "║  🔧 %-46s  ║\n" "$name (skill)"
    fi
  fi
done

echo "║                                                     ║"
echo "╠══════════════════════════════════════════════════════╣"
echo "║  Próximos passos:                                   ║"
echo "║                                                     ║"
echo "║  cd ~/Projetos/pricing-freight-discount-service      ║"
echo "║  claude                                              ║"
echo "║  > \"Analise este repositório\"                        ║"
echo "║  > \"Gere testes de API para este serviço\"            ║"
echo "║                                                     ║"
echo "╚══════════════════════════════════════════════════════╝"
