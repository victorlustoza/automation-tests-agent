#!/usr/bin/env bash
# analyze-repo.sh — Mapeia estrutura completa de um repositório para geração de testes
# Uso: bash analyze-repo.sh /caminho/do/repo [max_depth]

set -euo pipefail

REPO_PATH="${1:-.}"
MAX_DEPTH="${2:-3}"

if [ ! -d "$REPO_PATH" ]; then
  echo '{"error": "Diretório não encontrado: '"$REPO_PATH"'"}'
  exit 1
fi

cd "$REPO_PATH"

echo "=== REPO ANALYSIS ==="
echo ""

# --- 1. Tree (ignoring noise) ---
echo "## TREE (max ${MAX_DEPTH} levels)"
find . -maxdepth "$MAX_DEPTH" \
  -not -path "*/node_modules/*" \
  -not -path "*/.git/*" \
  -not -path "*/__pycache__/*" \
  -not -path "*/.next/*" \
  -not -path "*/dist/*" \
  -not -path "*/build/*" \
  -not -path "*/.venv/*" \
  -not -path "*/venv/*" \
  -not -path "*/target/*" \
  -not -path "*/.gradle/*" \
  -not -path "*/.idea/*" \
  -not -path "*/.vscode/*" \
  -not -name "*.lock" \
  -not -name "*.map" \
  | sort | head -200
echo ""

# --- 2. Entry points ---
echo "## ENTRY POINTS"
for entry in main.ts main.js index.ts index.js app.ts app.js server.ts server.js \
             main.py app.py manage.py wsgi.py asgi.py \
             Application.java App.java Main.java \
             Program.cs Startup.cs \
             main.go cmd/main.go; do
  found=$(find . -maxdepth 4 -path "*/$entry" -not -path "*/node_modules/*" -not -path "*/.git/*" 2>/dev/null || true)
  if [ -n "$found" ]; then
    echo "  $found"
  fi
done
echo ""

# --- 3. Modules / Domains ---
echo "## MODULES"
# Detect module-like directories (contain service/controller/model files)
find . -maxdepth 4 -not -path "*/node_modules/*" -not -path "*/.git/*" -not -path "*/__pycache__/*" \
  \( -name "*.service.*" -o -name "*.controller.*" -o -name "*.repository.*" \
     -o -name "*.resolver.*" -o -name "*.handler.*" -o -name "*.usecase.*" \
     -o -name "*_service.*" -o -name "*_controller.*" -o -name "*_repository.*" \
     -o -name "*Service.*" -o -name "*Controller.*" -o -name "*Repository.*" \
     -o -name "service.py" -o -name "views.py" -o -name "serializers.py" \
     -o -name "routes.*" -o -name "router.*" \) \
  2>/dev/null | sort || true
echo ""

# --- 4. API Routes ---
echo "## API ROUTES / ENDPOINTS"
# Search for route definitions
grep -rn --include="*.ts" --include="*.js" --include="*.py" --include="*.java" --include="*.go" --include="*.rb" \
  -E "(app\.(get|post|put|patch|delete)|@(Get|Post|Put|Patch|Delete|Controller|RequestMapping|Router|router\.(get|post))|@app\.(route|get|post)|router\.(get|post|put|delete)|r\.GET|r\.POST|HandleFunc)" \
  . --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=__pycache__ \
  2>/dev/null | head -80 || echo "  (nenhuma rota detectada)"
echo ""

# --- 5. Models / Entities ---
echo "## MODELS / ENTITIES"
find . -maxdepth 4 -not -path "*/node_modules/*" -not -path "*/.git/*" -not -path "*/__pycache__/*" \
  \( -name "*.entity.*" -o -name "*.model.*" -o -name "*.schema.*" -o -name "*.dto.*" \
     -o -name "models.py" -o -name "entities.py" -o -name "schemas.py" \
     -o -name "*Entity.java" -o -name "*Model.java" \) \
  2>/dev/null | sort || true
echo ""

# --- 6. Existing Tests ---
echo "## EXISTING TESTS"
find . -maxdepth 5 -not -path "*/node_modules/*" -not -path "*/.git/*" -not -path "*/__pycache__/*" \
  \( -name "*.spec.*" -o -name "*.test.*" -o -name "test_*" -o -name "*Test.java" \
     -o -name "*_test.go" -o -name "*_spec.rb" \) \
  2>/dev/null | sort || true

TEST_COUNT=$(find . -maxdepth 5 -not -path "*/node_modules/*" -not -path "*/.git/*" \
  \( -name "*.spec.*" -o -name "*.test.*" -o -name "test_*" -o -name "*Test.java" \
     -o -name "*_test.go" -o -name "*_spec.rb" \) 2>/dev/null | wc -l)
echo ""
echo "  Total test files: $TEST_COUNT"
echo ""

# --- 7. Dependencies (summarized) ---
echo "## KEY DEPENDENCIES"
if [ -f "package.json" ]; then
  echo "  From package.json:"
  grep -E '^\s+"[^"]+":' package.json | grep -v "version\|name\|description\|main\|scripts\|repository\|license\|author" | head -30 || true
elif [ -f "requirements.txt" ]; then
  echo "  From requirements.txt:"
  head -30 requirements.txt
elif [ -f "pyproject.toml" ]; then
  echo "  From pyproject.toml (dependencies section):"
  sed -n '/\[.*dependencies\]/,/\[/p' pyproject.toml | head -30 || true
elif [ -f "pom.xml" ]; then
  echo "  From pom.xml (dependencies):"
  grep -A2 "<artifactId>" pom.xml | head -30 || true
elif [ -f "go.mod" ]; then
  echo "  From go.mod:"
  grep -v "^$\|^module\|^go " go.mod | head -20 || true
fi
echo ""

# --- 8. Docker / CI ---
echo "## INFRA / CI"
for f in Dockerfile docker-compose.yml docker-compose.yaml \
         .github/workflows/*.yml .gitlab-ci.yml Jenkinsfile \
         Makefile; do
  if ls $f 2>/dev/null | head -1 | grep -q .; then
    echo "  Found: $f"
  fi
done
echo ""

echo "=== END ANALYSIS ==="
