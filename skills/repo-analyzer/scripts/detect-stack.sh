#!/usr/bin/env bash
# detect-stack.sh — Detecta linguagem, framework e ferramentas de teste de um repositório
# Uso: bash detect-stack.sh /caminho/do/repo

set -euo pipefail

REPO_PATH="${1:-.}"

if [ ! -d "$REPO_PATH" ]; then
  echo '{"error": "Diretório não encontrado: '"$REPO_PATH"'"}'
  exit 1
fi

cd "$REPO_PATH"

# --- Detectar linguagem principal ---
LANGUAGE="unknown"
PACKAGE_MANAGER="unknown"
FRAMEWORK="unknown"
TEST_FRAMEWORK="none"
HAS_TESTS=false
TEST_DIR=""

# JavaScript / TypeScript
if [ -f "package.json" ]; then
  if find . -maxdepth 3 -name "*.ts" -not -path "*/node_modules/*" | head -1 | grep -q .; then
    LANGUAGE="typescript"
  else
    LANGUAGE="javascript"
  fi

  # Package manager
  if [ -f "pnpm-lock.yaml" ]; then PACKAGE_MANAGER="pnpm"
  elif [ -f "yarn.lock" ]; then PACKAGE_MANAGER="yarn"
  else PACKAGE_MANAGER="npm"
  fi

  # Framework detection from package.json
  if grep -q '"@nestjs/core"' package.json 2>/dev/null; then FRAMEWORK="nestjs"
  elif grep -q '"next"' package.json 2>/dev/null; then FRAMEWORK="nextjs"
  elif grep -q '"nuxt"' package.json 2>/dev/null; then FRAMEWORK="nuxtjs"
  elif grep -q '"express"' package.json 2>/dev/null; then FRAMEWORK="express"
  elif grep -q '"fastify"' package.json 2>/dev/null; then FRAMEWORK="fastify"
  elif grep -q '"@angular/core"' package.json 2>/dev/null; then FRAMEWORK="angular"
  elif grep -q '"react"' package.json 2>/dev/null; then FRAMEWORK="react"
  elif grep -q '"vue"' package.json 2>/dev/null; then FRAMEWORK="vue"
  fi

  # Test framework
  if grep -q '"vitest"' package.json 2>/dev/null; then TEST_FRAMEWORK="vitest"
  elif grep -q '"jest"' package.json 2>/dev/null; then TEST_FRAMEWORK="jest"
  elif grep -q '"mocha"' package.json 2>/dev/null; then TEST_FRAMEWORK="mocha"
  elif grep -q '"@playwright/test"' package.json 2>/dev/null; then TEST_FRAMEWORK="playwright"
  elif grep -q '"cypress"' package.json 2>/dev/null; then TEST_FRAMEWORK="cypress"
  fi

# Python
elif [ -f "requirements.txt" ] || [ -f "pyproject.toml" ] || [ -f "setup.py" ] || [ -f "Pipfile" ]; then
  LANGUAGE="python"

  if [ -f "Pipfile" ]; then PACKAGE_MANAGER="pipenv"
  elif [ -f "poetry.lock" ]; then PACKAGE_MANAGER="poetry"
  elif [ -f "pyproject.toml" ] && grep -q "uv" pyproject.toml 2>/dev/null; then PACKAGE_MANAGER="uv"
  else PACKAGE_MANAGER="pip"
  fi

  # Framework
  ALL_DEPS=$(cat requirements.txt pyproject.toml setup.py Pipfile 2>/dev/null || true)
  if echo "$ALL_DEPS" | grep -qi "fastapi"; then FRAMEWORK="fastapi"
  elif echo "$ALL_DEPS" | grep -qi "django"; then FRAMEWORK="django"
  elif echo "$ALL_DEPS" | grep -qi "flask"; then FRAMEWORK="flask"
  fi

  # Test framework
  if echo "$ALL_DEPS" | grep -qi "pytest"; then TEST_FRAMEWORK="pytest"
  elif echo "$ALL_DEPS" | grep -qi "unittest"; then TEST_FRAMEWORK="unittest"
  fi

# Java
elif [ -f "pom.xml" ] || [ -f "build.gradle" ] || [ -f "build.gradle.kts" ]; then
  LANGUAGE="java"

  if [ -f "pom.xml" ]; then PACKAGE_MANAGER="maven"
  else PACKAGE_MANAGER="gradle"
  fi

  BUILD_FILE=$(cat pom.xml build.gradle build.gradle.kts 2>/dev/null || true)
  if echo "$BUILD_FILE" | grep -qi "spring-boot"; then FRAMEWORK="spring-boot"
  elif echo "$BUILD_FILE" | grep -qi "quarkus"; then FRAMEWORK="quarkus"
  elif echo "$BUILD_FILE" | grep -qi "micronaut"; then FRAMEWORK="micronaut"
  fi

  if echo "$BUILD_FILE" | grep -qi "junit-jupiter\|junit5\|org.junit.jupiter"; then TEST_FRAMEWORK="junit5"
  elif echo "$BUILD_FILE" | grep -qi "junit"; then TEST_FRAMEWORK="junit4"
  fi
  if echo "$BUILD_FILE" | grep -qi "mockito"; then TEST_FRAMEWORK="${TEST_FRAMEWORK}+mockito"; fi

# C# / .NET
elif find . -maxdepth 2 -name "*.csproj" -o -name "*.sln" 2>/dev/null | head -1 | grep -q .; then
  LANGUAGE="csharp"
  PACKAGE_MANAGER="dotnet"

  CS_FILES=$(cat *.csproj **/*.csproj 2>/dev/null || true)
  if echo "$CS_FILES" | grep -qi "Microsoft.AspNetCore"; then FRAMEWORK="aspnet"
  fi

  if echo "$CS_FILES" | grep -qi "xunit"; then TEST_FRAMEWORK="xunit"
  elif echo "$CS_FILES" | grep -qi "NUnit"; then TEST_FRAMEWORK="nunit"
  elif echo "$CS_FILES" | grep -qi "MSTest"; then TEST_FRAMEWORK="mstest"
  fi

# Go
elif [ -f "go.mod" ]; then
  LANGUAGE="go"
  PACKAGE_MANAGER="go mod"

  if grep -q "gin-gonic" go.mod 2>/dev/null; then FRAMEWORK="gin"
  elif grep -q "echo" go.mod 2>/dev/null; then FRAMEWORK="echo"
  elif grep -q "fiber" go.mod 2>/dev/null; then FRAMEWORK="fiber"
  fi

  TEST_FRAMEWORK="go-testing"

# Ruby
elif [ -f "Gemfile" ]; then
  LANGUAGE="ruby"
  PACKAGE_MANAGER="bundler"

  GEMFILE=$(cat Gemfile 2>/dev/null || true)
  if echo "$GEMFILE" | grep -qi "rails"; then FRAMEWORK="rails"
  elif echo "$GEMFILE" | grep -qi "sinatra"; then FRAMEWORK="sinatra"
  fi

  if echo "$GEMFILE" | grep -qi "rspec"; then TEST_FRAMEWORK="rspec"
  elif echo "$GEMFILE" | grep -qi "minitest"; then TEST_FRAMEWORK="minitest"
  fi
fi

# --- Detectar diretório de testes ---
for dir in test tests spec __tests__ src/test test/unit test/integration tests/unit tests/integration; do
  if [ -d "$dir" ]; then
    HAS_TESTS=true
    TEST_DIR="$dir"
    break
  fi
done

# Checar arquivos de teste soltos (*.spec.*, *.test.*, test_*)
if [ "$HAS_TESTS" = false ]; then
  if find . -maxdepth 4 -not -path "*/node_modules/*" -not -path "*/.git/*" \
    \( -name "*.spec.*" -o -name "*.test.*" -o -name "test_*" \) | head -1 | grep -q .; then
    HAS_TESTS=true
    TEST_DIR="colocated"
  fi
fi

# --- Detectar config files ---
CONFIG_FILES=""
for cfg in jest.config.js jest.config.ts vitest.config.ts vitest.config.js \
           pytest.ini pyproject.toml setup.cfg conftest.py \
           playwright.config.ts cypress.config.ts cypress.config.js \
           .eslintrc.js tsconfig.json webpack.config.js vite.config.ts \
           docker-compose.yml Dockerfile .env .env.example; do
  if [ -f "$cfg" ]; then
    CONFIG_FILES="${CONFIG_FILES:+$CONFIG_FILES, }\"$cfg\""
  fi
done

# --- Output JSON ---
cat <<EOF
{
  "language": "$LANGUAGE",
  "framework": "$FRAMEWORK",
  "test_framework": "$TEST_FRAMEWORK",
  "package_manager": "$PACKAGE_MANAGER",
  "has_tests": $HAS_TESTS,
  "test_dir": "$TEST_DIR",
  "config_files": [$CONFIG_FILES]
}
EOF
