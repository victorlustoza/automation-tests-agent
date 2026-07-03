# Padrões de Testes E2E — Playwright

## Fluxo de autenticação

```typescript
test.describe('Auth Flow', () => {
  test('should register new account', async ({ page }) => {
    await page.goto('/register');
    await page.getByLabel(/name|nome/i).fill('New User');
    await page.getByLabel(/email/i).fill(`test-${Date.now()}@test.com`);
    await page.getByLabel(/password|senha/i).first().fill('SecurePass123!');
    await page.getByLabel(/confirm|confirmar/i).fill('SecurePass123!');
    await page.getByRole('button', { name: /register|cadastrar|sign up/i }).click();

    await expect(page).toHaveURL(/dashboard|welcome|verify/);
  });

  test('should logout', async ({ page }) => {
    await page.goto('/dashboard');
    await page.getByRole('button', { name: /menu|profile|perfil/i }).click();
    await page.getByRole('menuitem', { name: /logout|sair/i }).click();

    await expect(page).toHaveURL(/login/);
  });

  test('should redirect to login when not authenticated', async ({ browser }) => {
    const context = await browser.newContext(); // sem storageState
    const page = await context.newPage();
    await page.goto('/dashboard');
    await expect(page).toHaveURL(/login/);
    await context.close();
  });
});
```

## CRUD via UI

```typescript
test.describe('Products CRUD', () => {
  const productName = `Test Product ${Date.now()}`;

  test('should create product', async ({ page }) => {
    await page.goto('/products');
    await page.getByRole('button', { name: /new|novo|add|criar/i }).click();

    await page.getByLabel(/name|nome/i).fill(productName);
    await page.getByLabel(/price|preço/i).fill('99.90');
    await page.getByLabel(/description|descrição/i).fill('Test description');
    await page.getByRole('button', { name: /save|salvar|create|criar/i }).click();

    await expect(page.getByText(productName)).toBeVisible();
  });

  test('should edit product', async ({ page }) => {
    await page.goto('/products');
    await page.getByText(productName).click();
    await page.getByRole('button', { name: /edit|editar/i }).click();

    await page.getByLabel(/name|nome/i).clear();
    await page.getByLabel(/name|nome/i).fill(`${productName} Updated`);
    await page.getByRole('button', { name: /save|salvar/i }).click();

    await expect(page.getByText(`${productName} Updated`)).toBeVisible();
  });

  test('should delete product', async ({ page }) => {
    await page.goto('/products');
    await page.getByText(`${productName} Updated`).click();
    await page.getByRole('button', { name: /delete|excluir|remover/i }).click();

    // Confirmar modal
    const confirmBtn = page.getByRole('button', { name: /confirm|confirmar|yes|sim/i });
    if (await confirmBtn.isVisible()) await confirmBtn.click();

    await expect(page.getByText(`${productName} Updated`)).not.toBeVisible();
  });
});
```

## Formulários e validação

```typescript
test.describe('Form Validation', () => {
  test('should show errors for required fields', async ({ page }) => {
    await page.goto('/products/new');
    await page.getByRole('button', { name: /save|salvar/i }).click();

    const errors = page.locator('[class*="error"], [aria-invalid="true"], .field-error');
    await expect(errors.first()).toBeVisible();
  });

  test('should validate email format', async ({ page }) => {
    await page.goto('/register');
    await page.getByLabel(/email/i).fill('not-an-email');
    await page.getByLabel(/email/i).blur();

    await expect(
      page.locator('[class*="error"], [aria-describedby*="error"]').first()
    ).toBeVisible();
  });
});
```

## Busca e filtros

```typescript
test.describe('Search & Filters', () => {
  test('should search and find results', async ({ page }) => {
    await page.goto('/products');
    await page.getByPlaceholder(/search|buscar/i).fill('widget');
    await page.keyboard.press('Enter');

    const results = page.locator('[data-testid="product-card"], .product-item');
    await expect(results.first()).toBeVisible();
  });

  test('should filter by category', async ({ page }) => {
    await page.goto('/products');
    await page.getByRole('combobox', { name: /category|categoria/i }).selectOption({ index: 1 });
    await page.waitForLoadState('networkidle');

    const results = page.locator('[data-testid="product-card"]');
    expect(await results.count()).toBeGreaterThan(0);
  });

  test('should show empty state when no results', async ({ page }) => {
    await page.goto('/products');
    await page.getByPlaceholder(/search|buscar/i).fill('xyznonexistent999');
    await page.keyboard.press('Enter');

    await expect(page.getByText(/no results|nenhum resultado|empty/i)).toBeVisible();
  });
});
```

## Interceptação de API (mock network)

```typescript
test.describe('Error States', () => {
  test('should show error when API fails', async ({ page }) => {
    await page.route('**/api/products**', route =>
      route.fulfill({ status: 500, body: JSON.stringify({ message: 'Server Error' }) })
    );

    await page.goto('/products');
    await expect(page.getByText(/error|erro|failed|falhou/i)).toBeVisible();
  });

  test('should show loading state', async ({ page }) => {
    await page.route('**/api/products**', async route => {
      await new Promise(r => setTimeout(r, 2000)); // delay artificial
      await route.continue();
    });

    await page.goto('/products');
    await expect(page.getByText(/loading|carregando/i)).toBeVisible();
  });
});
```

## Upload de arquivo

```typescript
test('should upload file', async ({ page }) => {
  await page.goto('/documents');
  const fileInput = page.locator('input[type="file"]');
  await fileInput.setInputFiles({
    name: 'test-doc.pdf',
    mimeType: 'application/pdf',
    buffer: Buffer.from('fake pdf content'),
  });
  await page.getByRole('button', { name: /upload|enviar/i }).click();

  await expect(page.getByText('test-doc.pdf')).toBeVisible();
});
```

## Responsividade

```typescript
test.describe('Responsive', () => {
  test('should show mobile menu on small screens', async ({ browser }) => {
    const context = await browser.newContext({
      viewport: { width: 375, height: 812 }, // iPhone
    });
    const page = await context.newPage();
    await page.goto('/');

    // Desktop nav should be hidden
    await expect(page.locator('nav.desktop-nav')).not.toBeVisible();
    // Hamburger should be visible
    await expect(page.getByRole('button', { name: /menu/i })).toBeVisible();

    await context.close();
  });
});
```

## Seletores — ordem de preferência

1. `getByRole('button', { name: 'Salvar' })` — semântico, resiliente
2. `getByLabel('Email')` — para inputs de formulário
3. `getByText('Produto criado')` — para verificar conteúdo
4. `getByTestId('product-card')` — estável, explícito
5. `getByPlaceholder('Buscar...')` — para campos de busca
6. `locator('[data-testid="..."]')` — fallback explícito
7. `locator('.css-class')` — último recurso (frágil)
