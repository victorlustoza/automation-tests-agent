# Boas Práticas de Testes — DEV & QA

## Princípios fundamentais

### 1. Testes são código de produção
Trate testes com o mesmo rigor do código principal: naming consistente, DRY, refactoring regular,
code review. Testes mal escritos custam mais do que a ausência deles.

### 2. Teste comportamento, não implementação
Verifique O QUE o sistema faz, não COMO faz internamente. Se um refactoring interno quebra
seus testes sem mudar comportamento, os testes estão acoplados à implementação.

### 3. F.I.R.S.T.
- **Fast**: Testes rápidos incentivam execução frequente
- **Independent**: Cada teste funciona sozinho, em qualquer ordem
- **Repeatable**: Mesmo resultado a cada execução
- **Self-validating**: Pass ou fail, sem interpretação humana
- **Timely**: Escritos junto com o código (ou antes, em TDD)

---

## Padrão AAA (Arrange-Act-Assert)

```typescript
test('should apply 10% discount for orders above 100', async () => {
  // Arrange — preparar dados e estado
  const order = { items: [{ price: 120, quantity: 1 }] };

  // Act — executar a ação
  const response = await api.post('/orders', order);
  const body = await response.json();

  // Assert — verificar resultado
  expect(response.status()).toBe(201);
  expect(body.total).toBe(108); // 120 - 10%
  expect(body.discount).toBe(12);
});
```

---

## Naming conventions

### Testes de API
```
[método] /[rota] - should [comportamento] [quando condição]
```
Exemplos:
- `POST /users - should create user with valid data`
- `POST /users - should return 400 when email is missing`
- `GET /users/:id - should return 404 when not found`

### Testes E2E
```
should [ação do usuário] [resultado esperado]
```
Exemplos:
- `should login and reach dashboard`
- `should show error for invalid credentials`
- `should create product and see it in the list`

---

## Dados de teste

### Factories (recomendado)
```typescript
function createUser(overrides = {}) {
  return {
    name: 'Test User',
    email: `test-${Date.now()}@test.com`,
    password: 'SecurePass123!',
    ...overrides,
  };
}
```

### Regras
- Use `Date.now()` ou UUID para dados únicos
- Nunca use dados de produção
- Credenciais de teste em `.env`, nunca hardcoded
- Limpe dados criados no `afterAll`
- Se o banco permite, use transação + rollback

---

## Assertions efetivas

### Ruim
```typescript
expect(response.body).toBeTruthy();
expect(response.status).toBe(200); // só status, ignora body
```

### Bom
```typescript
expect(response.status()).toBe(201);
expect(body).toMatchObject({
  id: expect.any(String),
  name: 'John',
  email: expect.stringMatching(/@/),
  createdAt: expect.stringMatching(/^\d{4}-\d{2}-\d{2}/),
});
expect(body).not.toHaveProperty('password');
```

---

## Flaky tests

### Causas comuns
- Race conditions (dados ainda não persistidos)
- Dependência de ordem de execução
- Timeouts insuficientes
- Dados compartilhados entre testes
- Serviços externos instáveis

### Como resolver
1. Identifique: marque com `@flaky` e investigue
2. Isole: verifique se falha quando roda sozinho
3. Corrija: geralmente é problema de wait, cleanup ou dados
4. Nunca ignore: flaky test encobre bugs reais

---

## CI/CD integration

### Smoke em cada PR
```yaml
# .github/workflows/smoke.yml
on: pull_request
jobs:
  smoke:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: npm ci
      - run: npx playwright test --grep @smoke
```

### Regression em cada merge
```yaml
# .github/workflows/regression.yml
on:
  push:
    branches: [main, develop]
jobs:
  regression:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: npm ci
      - run: npx playwright install chromium
      - run: npx playwright test
      - uses: actions/upload-artifact@v4
        if: failure()
        with:
          name: test-results
          path: reports/
```

---

## Anti-patterns (o que NÃO fazer)

1. **Sleep fixo** — Use waits inteligentes (`waitForLoadState`, `waitForURL`)
2. **Dados hardcoded** — Use factories com dados dinâmicos
3. **Testes que dependem de ordem** — Cada teste deve ser independente
4. **Assertions genéricas** — `toBeTruthy()` não te diz nada quando falha
5. **Testes que testam o framework** — Não teste se o Playwright navega
6. **Código duplicado** — Use helpers, Page Objects, fixtures
7. **Ignorar flaky tests** — Investigue e corrija
8. **Testes sem cleanup** — Dados acumulam e quebram tudo
9. **Credenciais no código** — Use variáveis de ambiente
10. **Testar tudo via E2E** — Use a camada certa (unitário, API ou E2E)
