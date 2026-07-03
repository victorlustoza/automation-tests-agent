#!/usr/bin/env bash
# setup-api-project.sh — Cria projeto de testes de API com Playwright
# Uso: bash setup-api-project.sh /caminho/do/projeto [--supertest]

set -euo pipefail

PROJECT_PATH="${1:-/tmp/api-tests}"
USE_SUPERTEST="${2:-}"

echo "🔧 Criando projeto de testes de API em: $PROJECT_PATH"

mkdir -p "$PROJECT_PATH"/{tests/api,helpers,config,fixtures,reports}
cd "$PROJECT_PATH"

# --- package.json ---
cat > package.json << 'PKG'
{
  "name": "api-tests",
  "version": "1.0.0",
  "description": "Testes de API automatizados",
  "scripts": {
    "test": "ENV=local npx playwright test",
    "test:dev": "ENV=dev npx playwright test",
    "test:staging": "ENV=staging npx playwright test",
    "test:prod": "ENV=production npx playwright test --grep @smoke",
    "test:report": "npx playwright show-report",
    "test:debug": "ENV=local npx playwright test --debug"
  },
  "devDependencies": {}
}
PKG

# --- Instalar dependências ---
if [ "$USE_SUPERTEST" = "--supertest" ]; then
  echo "📦 Instalando Supertest + Jest..."
  npm install --save-dev supertest @types/supertest jest @types/jest ts-jest typescript 2>&1 | tail -2
else
  echo "📦 Instalando Playwright..."
  npm install --save-dev @playwright/test typescript 2>&1 | tail -2
fi

npm install --save-dev dotenv 2>&1 | tail -1

# --- tsconfig.json ---
cat > tsconfig.json << 'TSCONF'
{
  "compilerOptions": {
    "target": "ES2020",
    "module": "commonjs",
    "lib": ["ES2020"],
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "outDir": "./dist",
    "rootDir": ".",
    "baseUrl": ".",
    "paths": {
      "@helpers/*": ["helpers/*"],
      "@config/*": ["config/*"],
      "@fixtures/*": ["fixtures/*"]
    }
  },
  "include": ["tests/**/*.ts", "helpers/**/*.ts", "config/**/*.ts"],
  "exclude": ["node_modules", "dist"]
}
TSCONF

# --- playwright.config.ts ---
if [ "$USE_SUPERTEST" != "--supertest" ]; then
cat > playwright.config.ts << 'PWCONF'
import { defineConfig } from '@playwright/test';
import dotenv from 'dotenv';

dotenv.config({ path: `.env.${process.env.ENV || 'local'}` });

export default defineConfig({
  testDir: './tests',
  testMatch: '**/*.api.spec.ts',
  timeout: Number(process.env.API_TIMEOUT) || 30000,
  retries: process.env.CI ? 1 : 0,
  workers: process.env.CI ? 2 : 4,
  reporter: [
    ['list'],
    ['json', { outputFile: 'reports/results.json' }],
    ['html', { outputFolder: 'reports/html', open: 'never' }],
  ],
  use: {
    baseURL: process.env.BASE_URL || 'http://localhost:3000',
    extraHTTPHeaders: {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  },
});
PWCONF
fi

# --- Environment configs ---
cat > .env.local << 'ENVLOCAL'
BASE_URL=http://localhost:3000/api
API_TIMEOUT=10000
TEST_USER_EMAIL=test@test.com
TEST_USER_PASSWORD=test123
ENVLOCAL

cat > .env.staging << 'ENVSTAGING'
BASE_URL=https://staging-api.example.com
API_TIMEOUT=15000
TEST_USER_EMAIL=qa-test@example.com
TEST_USER_PASSWORD=staging-password
ENVSTAGING

# --- config/environments.ts ---
cat > config/environments.ts << 'ENVCONF'
export const environments = {
  local: {
    baseURL: process.env.BASE_URL || 'http://localhost:3000/api',
    timeout: Number(process.env.API_TIMEOUT) || 10000,
  },
  dev: {
    baseURL: process.env.BASE_URL || 'https://dev-api.example.com',
    timeout: 15000,
  },
  staging: {
    baseURL: process.env.BASE_URL || 'https://staging-api.example.com',
    timeout: 15000,
  },
  production: {
    baseURL: process.env.BASE_URL || 'https://api.example.com',
    timeout: 20000,
  },
} as const;

export type Environment = keyof typeof environments;

export function getEnvConfig() {
  const env = (process.env.ENV || 'local') as Environment;
  return environments[env] || environments.local;
}
ENVCONF

# --- helpers/api.helper.ts ---
cat > helpers/api.helper.ts << 'APIHELPER'
import { APIRequestContext, request } from '@playwright/test';

export class ApiHelper {
  private context: APIRequestContext;

  private constructor(context: APIRequestContext) {
    this.context = context;
  }

  /** Cria contexto autenticado (JWT Bearer) */
  static async authenticated(email?: string, password?: string): Promise<ApiHelper> {
    const baseURL = process.env.BASE_URL || 'http://localhost:3000/api';
    const ctx = await request.newContext({ baseURL });

    const loginResponse = await ctx.post('/auth/login', {
      data: {
        email: email || process.env.TEST_USER_EMAIL || 'test@test.com',
        password: password || process.env.TEST_USER_PASSWORD || 'test123',
      },
    });

    if (!loginResponse.ok()) {
      throw new Error(`Auth failed: ${loginResponse.status()} ${await loginResponse.text()}`);
    }

    const { access_token, token } = await loginResponse.json();
    const authToken = access_token || token;

    // Recriar contexto com token
    await ctx.dispose();
    const authCtx = await request.newContext({
      baseURL,
      extraHTTPHeaders: {
        Authorization: `Bearer ${authToken}`,
        Accept: 'application/json',
        'Content-Type': 'application/json',
      },
    });

    return new ApiHelper(authCtx);
  }

  /** Cria contexto sem autenticação */
  static async anonymous(): Promise<ApiHelper> {
    const baseURL = process.env.BASE_URL || 'http://localhost:3000/api';
    const ctx = await request.newContext({
      baseURL,
      extraHTTPHeaders: {
        Accept: 'application/json',
        'Content-Type': 'application/json',
      },
    });
    return new ApiHelper(ctx);
  }

  async get(path: string, params?: Record<string, string>) {
    return this.context.get(path, { params });
  }

  async post(path: string, data: unknown) {
    return this.context.post(path, { data });
  }

  async put(path: string, data: unknown) {
    return this.context.put(path, { data });
  }

  async patch(path: string, data: unknown) {
    return this.context.patch(path, { data });
  }

  async delete(path: string) {
    return this.context.delete(path);
  }

  async dispose() {
    await this.context.dispose();
  }
}
APIHELPER

# --- helpers/data.helper.ts ---
cat > helpers/data.helper.ts << 'DATAHELPER'
/** Gera email único para evitar conflitos entre testes */
export function uniqueEmail(prefix = 'test'): string {
  return `${prefix}-${Date.now()}-${Math.random().toString(36).slice(2, 6)}@test.com`;
}

/** Gera string aleatória */
export function randomString(length = 8): string {
  return Math.random().toString(36).slice(2, 2 + length);
}

/** Gera ID que provavelmente não existe (para testes 404) */
export function nonExistentId(): string {
  return '00000000-0000-0000-0000-000000000000';
}
DATAHELPER

# --- fixtures/users.fixture.ts ---
cat > fixtures/users.fixture.ts << 'USERFIXTURE'
import { uniqueEmail } from '../helpers/data.helper';

export function validUser(overrides = {}) {
  return {
    name: 'Test User',
    email: uniqueEmail(),
    password: 'SecurePass123!',
    ...overrides,
  };
}

export function invalidUsers() {
  return {
    missingName: { email: uniqueEmail(), password: 'Pass123!' },
    missingEmail: { name: 'No Email', password: 'Pass123!' },
    invalidEmail: { name: 'Bad Email', email: 'not-an-email', password: 'Pass123!' },
    shortPassword: { name: 'Short Pass', email: uniqueEmail(), password: '12' },
  };
}
USERFIXTURE

# --- Exemplo de spec ---
cat > tests/api/health.api.spec.ts << 'HEALTHSPEC'
import { test, expect } from '@playwright/test';

test.describe('Health Check', () => {
  test('GET /health should return 200', async ({ request }) => {
    const response = await request.get('/health');
    expect(response.status()).toBe(200);
  });
});
HEALTHSPEC

# --- .gitignore ---
cat > .gitignore << 'GIT'
node_modules/
dist/
reports/
test-results/
playwright-report/
.env.local
.env.staging
.env.production
*.log
GIT

echo ""
echo "✅ Projeto criado em: $PROJECT_PATH"
echo ""
echo "📁 Estrutura:"
find . -not -path "*/node_modules/*" -not -path "*/.git/*" | sort | head -30
echo ""
echo "🚀 Próximos passos:"
echo "   1. Edite .env.local com a URL e credenciais do seu sistema"
echo "   2. Gere specs em tests/api/"
echo "   3. Execute: npm test"
