# Template: Playwright E2E Tests

Projeto pronto para testes E2E com Playwright + Page Object Model.

## Setup rápido

```bash
cp -r templates/e2e/playwright-e2e/ /meu/projeto-testes/
cd /meu/projeto-testes
npm install
npx playwright install chromium

# Configure
# Edite .env.local com sua URL e credenciais
# Ajuste tests/auth.setup.ts para seu formulário de login

# Execute
npm test
```

## Estrutura
```
├── tests/e2e/         ← Specs E2E
├── pages/             ← Page Objects
├── helpers/           ← Utilitários
├── fixtures/          ← Dados de teste
├── reports/           ← Relatórios + screenshots
├── playwright.config.ts
└── .env.local
```
