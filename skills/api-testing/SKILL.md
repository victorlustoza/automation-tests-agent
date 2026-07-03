---
name: api-testing
description: >
  Gera testes de API completos usando Playwright APIRequestContext (padrão) ou Supertest.
  Use esta skill para: "criar testes de API", "testar endpoints", "testar rotas", "API tests",
  "testar contrato", "contract testing", "testar REST", "testar GraphQL", "validar resposta da API",
  "testar autenticação", "testar CRUD via API", ou qualquer teste que envolva chamadas HTTP
  a endpoints. Também aciona para: "testar com Playwright API", "testar com Supertest",
  "validar status code", "testar payload", "testar headers". Inclui padrões para auth (JWT/OAuth),
  CRUD completo, paginação, upload, error handling e multi-ambiente.
---

# Skill: API Testing

Gera testes de API profissionais com cobertura completa de contratos, validações e cenários de erro.
Framework padrão: **Playwright APIRequestContext** (mais moderno, nativo async, multi-browser context).

---

## Framework Decision

| Critério | Playwright API | Supertest |
|----------|---------------|-----------|
| Setup | Já vem com Playwright | Precisa de Jest/Vitest separado |
| Async | Nativo (async/await) | Callback ou async |
| Multi-env | Config de ambientes nativo | Precisa de setup manual |
| Auth | Contextos isolados por request | Headers manuais |
| Reporting | Built-in reporters | Precisa configurar |
| **Recomendação** | **Padrão para novos projetos** | Projetos que já usam |

Se o usuário não especificar, use **Playwright APIRequestContext**.

---

## Scripts disponíveis

- `<SKILL_DIR>/scripts/setup-api-project.sh <target_dir>` — Cria projeto de testes de API do zero

## Referências

Leia ANTES de gerar testes:
- `<SKILL_DIR>/references/api-patterns.md` — Padrões completos por tipo de endpoint
- `<SKILL_DIR>/references/auth-patterns.md` — Padrões de autenticação (JWT, OAuth, API Key)

---

## Fluxo completo

### FASE 1 — Setup do projeto

```bash
bash <SKILL_DIR>/scripts/setup-api-project.sh /caminho/do/projeto-testes
```

Ou use o template pronto:
```bash
cp -r <TEMPLATES_DIR>/api/playwright-api/* /caminho/do/projeto-testes/
cd /caminho/do/projeto-testes && npm install
```

### FASE 2 — Configurar ambientes

Edite `config/environments.ts`:
```typescript
export const environments = {
  local: { baseURL: 'http://localhost:3000/api', timeout: 10000 },
  dev: { baseURL: 'https://dev-api.example.com', timeout: 15000 },
  staging: { baseURL: 'https://staging-api.example.com', timeout: 15000 },
  production: { baseURL: 'https://api.example.com', timeout: 20000 },
};
export type Environment = keyof typeof environments;
```

### FASE 3 — Ler endpoints do sistema-alvo

Use a análise do `repo-analyzer` (salva em `/tmp/repo-analysis.json`) para extrair:
- Rotas e métodos HTTP (GET, POST, PUT, DELETE, PATCH)
- DTOs / request bodies esperados
- Response shapes
- Status codes de cada endpoint
- Regras de autenticação/autorização

Se o repo-analyzer não foi executado, leia diretamente:
- Controllers/handlers para extrair rotas
- DTOs/schemas para extrair payloads
- Middleware de auth para entender proteção

### FASE 4 — Gerar testes

Consulte as referências:
```bash
cat <SKILL_DIR>/references/api-patterns.md
cat <SKILL_DIR>/references/auth-patterns.md
```

**Estrutura de cada spec:**
```typescript
import { test, expect } from '@playwright/test';
import { getAuthContext } from '../helpers/auth.helper';
import { ApiHelper } from '../helpers/api.helper';

test.describe('Users API', () => {
  let api: ApiHelper;

  test.beforeAll(async () => {
    api = await ApiHelper.authenticated();
  });

  test('POST /users - should create user', async () => {
    const response = await api.post('/users', {
      name: 'John Doe',
      email: `test-${Date.now()}@test.com`,
    });

    expect(response.status()).toBe(201);
    const body = await response.json();
    expect(body).toHaveProperty('id');
    expect(body.name).toBe('John Doe');
    expect(body).not.toHaveProperty('password');
  });
});
```

**Nomenclatura:** `[módulo].api.spec.ts`

### FASE 5 — Cobertura obrigatória por endpoint

| Cenário | Obrigatório | Status esperado |
|---------|------------|-----------------|
| Happy path | ✅ Sempre | 200 / 201 |
| Cada campo obrigatório ausente | ✅ Sempre | 400 |
| Formato inválido (email, data, etc.) | ✅ Se aplicável | 400 / 422 |
| Recurso não encontrado | ✅ GET/PUT/DELETE | 404 |
| Sem autenticação | ✅ Se protegido | 401 |
| Sem autorização (role errado) | ✅ Se tem roles | 403 |
| Conflito (duplicado) | Se aplicável | 409 |
| Paginação | Se endpoint lista | 200 + meta |
| Filtros/busca | Se endpoint aceita params | 200 + filtered |

### FASE 6 — Executar

```bash
cd /caminho/do/projeto-testes

# Contra ambiente local
ENV=local npx playwright test --reporter=list 2>&1

# Contra staging
ENV=staging npx playwright test --reporter=list 2>&1

# Arquivo específico
npx playwright test tests/api/users.api.spec.ts --reporter=list 2>&1
```

### FASE 7 — Interpretar e refinar

```
✅ 22 testes passaram
❌ 4 testes falharam

Falhas:
• [users.api.spec.ts:45] "POST /users - should return 400 when email invalid"
  → Esperado: 400
  → Recebido: 500 (Internal Server Error)
  → Diagnóstico: BUG REAL — API não valida formato de email, cai no error handler genérico
  → Ação: Reportar ao dev team

• [orders.api.spec.ts:78] "GET /orders - should paginate"
  → Esperado: body.meta.totalPages
  → Recebido: body.pagination.pages
  → Diagnóstico: Nome do campo diferente do esperado
  → Ação: Ajustar teste para usar body.pagination.pages
```

**Diferencie sempre bugs reais de erros de geração.**

---

## Boas práticas

1. **Dados únicos**: Use `Date.now()` ou UUID em emails/nomes para evitar conflitos
2. **Cleanup**: Sempre delete recursos criados no `afterAll`
3. **Isolamento**: Cada spec deve funcionar sozinha, sem depender de outras
4. **Variáveis de ambiente**: Credenciais, URLs e secrets em `.env`, nunca hardcoded
5. **Assertions de contrato**: Valide shape do body, não apenas status code
6. **Timeout adequado**: APIs lentas precisam de timeout maior (não fail por lentidão)
7. **Retry em CI**: Configure retry: 1 para flaky tests em CI
