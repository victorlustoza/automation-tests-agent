# Padrões de Autenticação para Testes de API

## JWT (Bearer Token)

### Login e obtenção de token
```typescript
test.describe('Auth - JWT', () => {
  test('POST /auth/login - should return token', async ({ request }) => {
    const res = await request.post('/auth/login', {
      data: {
        email: process.env.TEST_USER_EMAIL,
        password: process.env.TEST_USER_PASSWORD,
      },
    });

    expect(res.status()).toBe(200);
    const body = await res.json();
    expect(body).toHaveProperty('access_token');
    expect(typeof body.access_token).toBe('string');
    expect(body.access_token.split('.')).toHaveLength(3); // JWT = 3 partes
  });

  test('POST /auth/login - should return 401 for wrong password', async ({ request }) => {
    const res = await request.post('/auth/login', {
      data: { email: process.env.TEST_USER_EMAIL, password: 'wrong-password' },
    });
    expect(res.status()).toBe(401);
  });

  test('POST /auth/login - should return 401 for non-existent user', async ({ request }) => {
    const res = await request.post('/auth/login', {
      data: { email: 'ghost@nowhere.com', password: 'any' },
    });
    expect(res.status()).toBe(401);
  });

  test('POST /auth/login - should return 400 without email', async ({ request }) => {
    const res = await request.post('/auth/login', {
      data: { password: 'Pass123!' },
    });
    expect([400, 422]).toContain(res.status());
  });
});
```

### Token refresh
```typescript
test.describe('Auth - Token Refresh', () => {
  test('POST /auth/refresh - should return new token', async () => {
    // Login para obter refresh_token
    const loginRes = await anonApi.post('/auth/login', {
      email: process.env.TEST_USER_EMAIL,
      password: process.env.TEST_USER_PASSWORD,
    });
    const { refresh_token } = await loginRes.json();

    const res = await anonApi.post('/auth/refresh', { refresh_token });
    expect(res.status()).toBe(200);
    const body = await res.json();
    expect(body).toHaveProperty('access_token');
  });

  test('POST /auth/refresh - should reject invalid token', async () => {
    const res = await anonApi.post('/auth/refresh', {
      refresh_token: 'invalid-token',
    });
    expect(res.status()).toBe(401);
  });
});
```

### Proteção de endpoints
```typescript
test.describe('Auth - Protected Routes', () => {
  test('should return 401 without token', async () => {
    const res = await anonApi.get('/users/me');
    expect(res.status()).toBe(401);
  });

  test('should return 401 with malformed token', async ({ request }) => {
    const ctx = await request.newContext({
      baseURL: process.env.BASE_URL,
      extraHTTPHeaders: { Authorization: 'Bearer not.a.valid.token' },
    });
    const res = await ctx.get('/users/me');
    expect(res.status()).toBe(401);
    await ctx.dispose();
  });

  test('should return 401 with expired token', async ({ request }) => {
    // Token expirado (gere um com exp no passado para o seu secret)
    const expiredToken = process.env.EXPIRED_TEST_TOKEN || 'eyJ...';
    const ctx = await request.newContext({
      baseURL: process.env.BASE_URL,
      extraHTTPHeaders: { Authorization: `Bearer ${expiredToken}` },
    });
    const res = await ctx.get('/users/me');
    expect(res.status()).toBe(401);
    await ctx.dispose();
  });
});
```

---

## RBAC (Role-Based Access Control)

```typescript
test.describe('Auth - RBAC', () => {
  let adminApi: ApiHelper;
  let userApi: ApiHelper;

  test.beforeAll(async () => {
    adminApi = await ApiHelper.authenticated(
      process.env.ADMIN_EMAIL,
      process.env.ADMIN_PASSWORD,
    );
    userApi = await ApiHelper.authenticated(
      process.env.TEST_USER_EMAIL,
      process.env.TEST_USER_PASSWORD,
    );
  });

  test.afterAll(async () => {
    await adminApi.dispose();
    await userApi.dispose();
  });

  test('admin should access admin-only endpoint', async () => {
    const res = await adminApi.get('/admin/dashboard');
    expect(res.status()).toBe(200);
  });

  test('regular user should be forbidden from admin endpoint', async () => {
    const res = await userApi.get('/admin/dashboard');
    expect(res.status()).toBe(403);
  });

  test('user should access own profile', async () => {
    const res = await userApi.get('/users/me');
    expect(res.status()).toBe(200);
  });

  test('user should not access another user profile (if restricted)', async () => {
    const res = await userApi.get('/users/other-user-id');
    expect([403, 404]).toContain(res.status());
  });
});
```

---

## API Key Authentication

```typescript
test.describe('Auth - API Key', () => {
  test('should accept valid API key in header', async ({ request }) => {
    const ctx = await request.newContext({
      baseURL: process.env.BASE_URL,
      extraHTTPHeaders: { 'X-API-Key': process.env.TEST_API_KEY! },
    });
    const res = await ctx.get('/data/export');
    expect(res.status()).toBe(200);
    await ctx.dispose();
  });

  test('should reject missing API key', async ({ request }) => {
    const ctx = await request.newContext({ baseURL: process.env.BASE_URL });
    const res = await ctx.get('/data/export');
    expect(res.status()).toBe(401);
    await ctx.dispose();
  });

  test('should reject invalid API key', async ({ request }) => {
    const ctx = await request.newContext({
      baseURL: process.env.BASE_URL,
      extraHTTPHeaders: { 'X-API-Key': 'fake-key-12345' },
    });
    const res = await ctx.get('/data/export');
    expect([401, 403]).toContain(res.status());
    await ctx.dispose();
  });
});
```

---

## Checklist de segurança para auth

- [ ] Login com credenciais corretas retorna token
- [ ] Login com senha errada retorna 401 (não 500)
- [ ] Login com email inexistente retorna 401 (não revela se email existe)
- [ ] Endpoints protegidos retornam 401 sem token
- [ ] Token malformado retorna 401 (não 500)
- [ ] Token expirado retorna 401
- [ ] Refresh token funciona
- [ ] Refresh token inválido retorna 401
- [ ] Rotas admin retornam 403 para user comum
- [ ] User não acessa recursos de outro user
- [ ] Senha não aparece em nenhum response body
- [ ] Rate limiting funciona (muitas tentativas → 429)
