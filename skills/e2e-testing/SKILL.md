---
name: e2e-testing
description: >
  Gera testes E2E de UI completos com Playwright. Use esta skill para: "testes E2E", "testar UI",
  "testar interface", "testar navegação", "testar formulário", "testar fluxo de usuário",
  "Playwright E2E", "testar login via UI", "testar checkout", "testar cadastro", ou qualquer
  teste que envolva interação com a interface do usuário via browser. Também aciona para:
  "testar acessibilidade", "visual regression", "screenshot testing", "testar responsivo".
  Inclui padrões para Page Object Model, auth compartilhada, interceptação de API e debug.
---

# Skill: E2E Testing

Gera testes E2E de UI profissionais com Playwright, seguindo Page Object Model e boas práticas.
Framework: **Playwright** (multi-browser, auto-wait, tracing nativo).

---

## Scripts disponíveis

- `<SKILL_DIR>/scripts/setup-e2e-project.sh <target_dir>` — Cria projeto E2E completo
- `<SKILL_DIR>/scripts/map-app.sh <url>` — Mapeia a estrutura da UI (páginas, forms, botões)

## Referências

- `<SKILL_DIR>/references/e2e-patterns.md` — Padrões por tipo de fluxo (auth, CRUD, forms, nav)
- `<SKILL_DIR>/references/page-objects.md` — Page Object Model patterns

---

## Fluxo completo

### FASE 1 — Setup

```bash
bash <SKILL_DIR>/scripts/setup-e2e-project.sh /caminho/do/projeto-testes
```

Cria projeto com: playwright.config.ts, Page Objects base, helpers, fixtures.

### FASE 2 — Mapear a aplicação

Opção A — Script automático (se o app está rodando):
```bash
bash <SKILL_DIR>/scripts/map-app.sh http://localhost:3000
```

Opção B — Usar análise do `repo-analyzer`:
- Ler controllers/pages para identificar rotas de UI
- Ler templates/components para identificar formulários e ações

### FASE 3 — Definir fluxos E2E

Priorize pela regra do **80/20** — 80% do valor com 20% dos testes:

1. **Fluxo de autenticação** (login, logout, register)
2. **Fluxo principal do negócio** (o que o usuário mais faz)
3. **CRUD da entidade principal** (criar, ver, editar, deletar via UI)
4. **Fluxos com dinheiro** (checkout, pagamento, assinatura)
5. **Fluxos com dados sensíveis** (perfil, configurações, permissões)

### FASE 4 — Gerar testes com Page Objects

Consulte as referências:
```bash
cat <SKILL_DIR>/references/e2e-patterns.md
cat <SKILL_DIR>/references/page-objects.md
```

**Nomenclatura:** `[fluxo].e2e.spec.ts`

**Estrutura:**
```typescript
import { test, expect } from '@playwright/test';
import { LoginPage } from '../pages/login.page';
import { DashboardPage } from '../pages/dashboard.page';

test.describe('Login Flow', () => {
  test('should login and reach dashboard', async ({ page }) => {
    const loginPage = new LoginPage(page);
    await loginPage.goto();
    await loginPage.login('user@test.com', 'pass123');

    const dashboard = new DashboardPage(page);
    await dashboard.expectVisible();
  });
});
```

### FASE 5 — Executar

```bash
cd /caminho/do/projeto-testes

# Todos os testes
npx playwright test --reporter=list 2>&1

# Com UI mode (dev local)
npx playwright test --ui

# Gerar report HTML
npx playwright test --reporter=html
npx playwright show-report
```

### FASE 6 — Debug de falhas

| Erro | Causa provável | Ação |
|------|---------------|-------|
| `Timeout waiting for selector` | Elemento não existe ou carrega tarde | Checar seletor, adicionar `waitForLoadState` |
| `strict mode violation` | Múltiplos elementos com mesmo seletor | Usar `.first()` ou seletor mais específico |
| `Navigation failed` | URL errada ou app não está rodando | Confirmar URL |
| `net::ERR_CONNECTION_REFUSED` | App não está no ar | Iniciar o servidor |

**Screenshot para debug:**
```typescript
await page.screenshot({ path: 'debug.png', fullPage: true });
```

**Trace para debug profundo:**
```typescript
// playwright.config.ts
use: {
  trace: 'on-first-retry',
}
```

---

## Boas práticas

1. **Seletores resilientes**: `getByRole` > `getByLabel` > `getByTestId` > CSS class
2. **Auto-wait do Playwright**: Não use `sleep()` ou `waitForTimeout()` — use `waitForLoadState`, `waitForURL`, ou `expect(locator).toBeVisible()`
3. **Page Objects**: Encapsule seletores e ações em classes de página
4. **Auth compartilhada**: Use `storageState` para não logar em cada teste
5. **Dados de teste**: Use dados únicos (timestamp) para evitar conflitos
6. **Paralelismo**: Configure `workers` adequado (2-4 em CI)
7. **Screenshots**: Apenas on-failure (não em todos os testes)
8. **Video**: `off` por padrão, `on-first-retry` para debugging
