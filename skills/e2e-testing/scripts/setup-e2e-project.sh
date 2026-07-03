#!/usr/bin/env bash
# setup-e2e-project.sh — Cria projeto de testes E2E com Playwright
# Uso: bash setup-e2e-project.sh /caminho/do/projeto

set -euo pipefail

PROJECT_PATH="${1:-/tmp/e2e-tests}"

echo "🔧 Criando projeto de testes E2E em: $PROJECT_PATH"

mkdir -p "$PROJECT_PATH"/{tests/e2e,pages,helpers,fixtures,reports}
cd "$PROJECT_PATH"

# --- package.json ---
cat > package.json << 'PKG'
{
  "name": "e2e-tests",
  "version": "1.0.0",
  "description": "Testes E2E automatizados com Playwright",
  "scripts": {
    "test": "npx playwright test",
    "test:headed": "npx playwright test --headed",
    "test:ui": "npx playwright test --ui",
    "test:debug": "npx playwright test --debug",
    "test:report": "npx playwright show-report reports/html",
    "test:smoke": "npx playwright test --grep @smoke",
    "test:chromium": "npx playwright test --project=chromium"
  },
  "devDependencies": {}
}
PKG

echo "📦 Instalando Playwright..."
npm install --save-dev @playwright/test typescript dotenv 2>&1 | tail -2
npx playwright install chromium 2>&1 | tail -2

# --- tsconfig.json ---
cat > tsconfig.json << 'TS'
{
  "compilerOptions": {
    "target": "ES2020",
    "module": "commonjs",
    "strict": true,
    "esModuleInterop": true,
    "baseUrl": ".",
    "paths": {
      "@pages/*": ["pages/*"],
      "@helpers/*": ["helpers/*"],
      "@fixtures/*": ["fixtures/*"]
    }
  },
  "include": ["tests/**/*.ts", "pages/**/*.ts", "helpers/**/*.ts"]
}
TS

# --- playwright.config.ts ---
cat > playwright.config.ts << 'PWCONF'
import { defineConfig, devices } from '@playwright/test';
import dotenv from 'dotenv';

dotenv.config({ path: `.env.${process.env.ENV || 'local'}` });

export default defineConfig({
  testDir: './tests',
  testMatch: '**/*.e2e.spec.ts',
  timeout: 30000,
  expect: { timeout: 5000 },
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 1 : 0,
  workers: process.env.CI ? 2 : undefined,
  reporter: [
    ['list'],
    ['html', { outputFolder: 'reports/html', open: 'never' }],
  ],
  use: {
    baseURL: process.env.BASE_URL || 'http://localhost:3000',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    video: 'off',
    actionTimeout: 10000,
  },
  projects: [
    {
      name: 'setup',
      testMatch: /.*\.setup\.ts/,
    },
    {
      name: 'chromium',
      use: {
        ...devices['Desktop Chrome'],
        storageState: 'playwright/.auth/user.json',
      },
      dependencies: ['setup'],
    },
  ],
});
PWCONF

# --- Auth setup ---
mkdir -p playwright/.auth
cat > tests/auth.setup.ts << 'AUTHSETUP'
import { test as setup, expect } from '@playwright/test';

const authFile = 'playwright/.auth/user.json';

setup('authenticate', async ({ page }) => {
  await page.goto('/login');

  await page.getByLabel(/email/i).fill(process.env.TEST_USER_EMAIL || 'test@test.com');
  await page.getByLabel(/password|senha/i).fill(process.env.TEST_USER_PASSWORD || 'test123');
  await page.getByRole('button', { name: /login|entrar|sign in/i }).click();

  // Esperar redirecionamento pós-login
  await page.waitForURL(/dashboard|home|\//);

  await page.context().storageState({ path: authFile });
});
AUTHSETUP

# --- Base Page Object ---
cat > pages/base.page.ts << 'BASEPAGE'
import { Page, Locator, expect } from '@playwright/test';

export abstract class BasePage {
  constructor(protected readonly page: Page) {}

  abstract readonly url: string;

  async goto() {
    await this.page.goto(this.url);
    await this.page.waitForLoadState('domcontentloaded');
  }

  async expectVisible() {
    await expect(this.page).toHaveURL(new RegExp(this.url));
  }

  async getNotification(): Promise<string> {
    const alert = this.page.locator('[role="alert"], .toast, .notification').first();
    await expect(alert).toBeVisible({ timeout: 5000 });
    return (await alert.textContent()) || '';
  }
}
BASEPAGE

# --- Login Page Object ---
cat > pages/login.page.ts << 'LOGINPAGE'
import { Page, expect } from '@playwright/test';
import { BasePage } from './base.page';

export class LoginPage extends BasePage {
  readonly url = '/login';

  private get emailInput() { return this.page.getByLabel(/email/i); }
  private get passwordInput() { return this.page.getByLabel(/password|senha/i); }
  private get submitButton() { return this.page.getByRole('button', { name: /login|entrar|sign in/i }); }
  private get errorMessage() { return this.page.locator('[role="alert"], .error, .alert-danger').first(); }

  async login(email: string, password: string) {
    await this.emailInput.fill(email);
    await this.passwordInput.fill(password);
    await this.submitButton.click();
  }

  async expectError(message?: string) {
    await expect(this.errorMessage).toBeVisible();
    if (message) {
      await expect(this.errorMessage).toContainText(message);
    }
  }
}
LOGINPAGE

# --- .env.local ---
cat > .env.local << 'ENVLOCAL'
BASE_URL=http://localhost:3000
TEST_USER_EMAIL=test@test.com
TEST_USER_PASSWORD=test123
ENVLOCAL

# --- Sample spec ---
cat > tests/e2e/login.e2e.spec.ts << 'LOGINSPEC'
import { test, expect } from '@playwright/test';
import { LoginPage } from '../../pages/login.page';

test.describe('Login Flow', () => {
  test('should login with valid credentials @smoke', async ({ page }) => {
    const loginPage = new LoginPage(page);
    await loginPage.goto();
    await loginPage.login(
      process.env.TEST_USER_EMAIL || 'test@test.com',
      process.env.TEST_USER_PASSWORD || 'test123',
    );
    await expect(page).toHaveURL(/dashboard|home/);
  });

  test('should show error with invalid credentials', async ({ page }) => {
    const loginPage = new LoginPage(page);
    await loginPage.goto();
    await loginPage.login('invalid@email.com', 'wrongpassword');
    await loginPage.expectError();
  });
});
LOGINSPEC

# --- .gitignore ---
cat > .gitignore << 'GIT'
node_modules/
reports/
test-results/
playwright-report/
playwright/.auth/
.env.local
.env.staging
.env.production
*.log
GIT

echo ""
echo "✅ Projeto E2E criado em: $PROJECT_PATH"
echo ""
echo "📁 Estrutura:"
find . -not -path "*/node_modules/*" | sort | head -30
echo ""
echo "🚀 Próximos passos:"
echo "   1. Edite .env.local com a URL e credenciais"
echo "   2. Ajuste auth.setup.ts para o seu formulário de login"
echo "   3. Crie Page Objects em pages/"
echo "   4. Crie specs em tests/e2e/"
echo "   5. Execute: npm test"
