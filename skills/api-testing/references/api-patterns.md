# Padrões de Testes de API — Playwright APIRequestContext

## Estrutura base

```typescript
import { test, expect } from '@playwright/test';
import { ApiHelper } from '../../helpers/api.helper';
import { validUser, invalidUsers } from '../../fixtures/users.fixture';
import { nonExistentId } from '../../helpers/data.helper';

test.describe('Users API', () => {
  let api: ApiHelper;
  let anonApi: ApiHelper;
  const createdIds: string[] = [];

  test.beforeAll(async () => {
    api = await ApiHelper.authenticated();
    anonApi = await ApiHelper.anonymous();
  });

  test.afterAll(async () => {
    // Cleanup: deletar recursos criados
    for (const id of createdIds) {
      await api.delete(`/users/${id}`).catch(() => {});
    }
    await api.dispose();
    await anonApi.dispose();
  });

  // ... testes aqui
});
```

---

## CRUD Completo

### CREATE (POST)

```typescript
test.describe('POST /users', () => {
  test('should create user with valid data @smoke', async () => {
    const payload = validUser();
    const res = await api.post('/users', payload);

    expect(res.status()).toBe(201);
    const body = await res.json();
    expect(body).toMatchObject({
      id: expect.any(String),
      name: payload.name,
      email: payload.email,
    });
    expect(body).not.toHaveProperty('password');
    createdIds.push(body.id);
  });

  test('should return 400 when name is missing', async () => {
    const res = await api.post('/users', invalidUsers().missingName);
    expect(res.status()).toBe(400);
    const body = await res.json();
    expect(body.message).toContain('name');
  });

  test('should return 400 when email is invalid', async () => {
    const res = await api.post('/users', invalidUsers().invalidEmail);
    expect([400, 422]).toContain(res.status());
  });

  test('should return 409 when email already exists', async () => {
    const user = validUser();
    await api.post('/users', user);
    const res = await api.post('/users', user);
    expect(res.status()).toBe(409);
  });

  test('should return 401 without authentication', async () => {
    const res = await anonApi.post('/users', validUser());
    expect(res.status()).toBe(401);
  });
});
```

### READ (GET)

```typescript
test.describe('GET /users/:id', () => {
  test('should return user when found', async () => {
    // Arrange: criar user
    const createRes = await api.post('/users', validUser());
    const { id } = await createRes.json();
    createdIds.push(id);

    // Act
    const res = await api.get(`/users/${id}`);

    // Assert
    expect(res.status()).toBe(200);
    const body = await res.json();
    expect(body.id).toBe(id);
  });

  test('should return 404 when not found', async () => {
    const res = await api.get(`/users/${nonExistentId()}`);
    expect(res.status()).toBe(404);
  });
});
```

### LIST com paginação

```typescript
test.describe('GET /users', () => {
  test('should return paginated list', async () => {
    const res = await api.get('/users', { page: '1', limit: '10' });

    expect(res.status()).toBe(200);
    const body = await res.json();

    // Validar estrutura de paginação
    expect(body).toHaveProperty('data');
    expect(Array.isArray(body.data)).toBe(true);
    expect(body).toHaveProperty('meta');
    expect(body.meta).toMatchObject({
      page: expect.any(Number),
      limit: expect.any(Number),
      total: expect.any(Number),
    });
  });

  test('should filter by query param', async () => {
    const res = await api.get('/users', { search: 'john' });

    expect(res.status()).toBe(200);
    const body = await res.json();
    for (const user of body.data) {
      expect(user.name.toLowerCase()).toContain('john');
    }
  });

  test('should return empty array when no results', async () => {
    const res = await api.get('/users', { search: 'xyznonexistent999' });

    expect(res.status()).toBe(200);
    const body = await res.json();
    expect(body.data).toHaveLength(0);
  });
});
```

### UPDATE (PUT / PATCH)

```typescript
test.describe('PUT /users/:id', () => {
  test('should update user', async () => {
    const createRes = await api.post('/users', validUser());
    const { id } = await createRes.json();
    createdIds.push(id);

    const res = await api.put(`/users/${id}`, { name: 'Updated Name' });

    expect(res.status()).toBe(200);
    const body = await res.json();
    expect(body.name).toBe('Updated Name');
  });

  test('should return 404 when updating non-existent', async () => {
    const res = await api.put(`/users/${nonExistentId()}`, { name: 'Ghost' });
    expect(res.status()).toBe(404);
  });

  test('should return 400 with invalid data', async () => {
    const createRes = await api.post('/users', validUser());
    const { id } = await createRes.json();
    createdIds.push(id);

    const res = await api.put(`/users/${id}`, { email: 'not-valid' });
    expect([400, 422]).toContain(res.status());
  });
});
```

### DELETE

```typescript
test.describe('DELETE /users/:id', () => {
  test('should delete user', async () => {
    const createRes = await api.post('/users', validUser());
    const { id } = await createRes.json();

    const res = await api.delete(`/users/${id}`);
    expect([200, 204]).toContain(res.status());

    // Confirmar que não existe mais
    const getRes = await api.get(`/users/${id}`);
    expect(getRes.status()).toBe(404);
  });

  test('should return 404 when deleting non-existent', async () => {
    const res = await api.delete(`/users/${nonExistentId()}`);
    expect(res.status()).toBe(404);
  });
});
```

---

## Padrão: Assertions de Contrato

Valide a **shape** do response, não apenas valores individuais:

```typescript
test('response body should match contract', async () => {
  const res = await api.get('/users/1');
  const body = await res.json();

  // Validar que todos os campos esperados existem com tipos corretos
  expect(body).toMatchObject({
    id: expect.any(String),
    name: expect.any(String),
    email: expect.stringMatching(/@/),
    createdAt: expect.stringMatching(/^\d{4}-\d{2}-\d{2}/),
    role: expect.stringMatching(/^(admin|user|moderator)$/),
  });

  // Validar que campos sensíveis NÃO estão no response
  expect(body).not.toHaveProperty('password');
  expect(body).not.toHaveProperty('passwordHash');
  expect(body).not.toHaveProperty('salt');
});
```

---

## Padrão: Tags para execução seletiva

```typescript
test('critical flow @smoke', async () => { /* ... */ });
test('edge case @regression', async () => { /* ... */ });
test('performance check @performance', async () => { /* ... */ });
```

Executar:
```bash
npx playwright test --grep @smoke        # apenas smoke
npx playwright test --grep-invert @slow  # tudo exceto slow
```

---

## Padrão: Retry e Timeout por teste

```typescript
test('slow endpoint', async () => {
  test.setTimeout(60000); // 60s para este teste específico
  const res = await api.get('/reports/generate');
  expect(res.status()).toBe(200);
});

test('flaky endpoint', { retries: 2 }, async () => {
  const res = await api.get('/external-service/status');
  expect(res.status()).toBe(200);
});
```

---

## Padrão: Upload de arquivo

```typescript
test('should upload file', async () => {
  const res = await api.context.post('/files/upload', {
    multipart: {
      file: {
        name: 'test-doc.pdf',
        mimeType: 'application/pdf',
        buffer: Buffer.from('fake pdf content'),
      },
      description: 'Test upload',
    },
  });

  expect(res.status()).toBe(201);
  const body = await res.json();
  expect(body).toHaveProperty('fileUrl');
});
```
