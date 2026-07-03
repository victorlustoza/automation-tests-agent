# Template: Playwright API Tests

Projeto pronto para testes de API com Playwright APIRequestContext.

## Setup rápido

```bash
# Copie este template
cp -r templates/api/playwright-api/ /meu/projeto-testes/
cd /meu/projeto-testes
npm install

# Configure
# Edite .env.local com sua URL e credenciais

# Execute
npm test
```

Ou use o script de setup que cria tudo automaticamente:
```bash
bash skills/api-testing/scripts/setup-api-project.sh /meu/projeto-testes
```

## Estrutura
```
├── tests/api/         ← Specs de teste
├── helpers/           ← ApiHelper, DataHelper
├── fixtures/          ← Factories de dados
├── config/            ← Ambientes (local, staging, prod)
├── reports/           ← Relatórios gerados
├── playwright.config.ts
└── .env.local
```
