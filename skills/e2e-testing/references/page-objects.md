# Page Object Model — Padrões e Exemplos

## Princípios

1. **Uma classe por página/componente** — encapsula seletores e ações
2. **Seletores privados** — o teste não conhece CSS/XPath, só métodos
3. **Ações retornam Page Objects** — fluent API para navegação
4. **Assertions no teste, não no Page Object** — PO expõe estado, teste valida

---

## Base Page

```typescript
// pages/base.page.ts
import { Page, expect } from '@playwright/test';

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

  async getToast() {
    const toast = this.page.locator('[role="alert"], .toast, .notification').first();
    await expect(toast).toBeVisible({ timeout: 5000 });
    return toast;
  }

  async expectToastWith(text: string) {
    const toast = await this.getToast();
    await expect(toast).toContainText(text);
  }
}
```

---

## Page com formulário

```typescript
// pages/product-form.page.ts
import { Page } from '@playwright/test';
import { BasePage } from './base.page';

export class ProductFormPage extends BasePage {
  readonly url = '/products/new';

  // --- Seletores (privados) ---
  private get nameInput() { return this.page.getByLabel(/name|nome/i); }
  private get priceInput() { return this.page.getByLabel(/price|preço/i); }
  private get descriptionInput() { return this.page.getByLabel(/description|descrição/i); }
  private get categorySelect() { return this.page.getByRole('combobox', { name: /category|categoria/i }); }
  private get saveButton() { return this.page.getByRole('button', { name: /save|salvar/i }); }
  private get cancelButton() { return this.page.getByRole('button', { name: /cancel|cancelar/i }); }

  // --- Ações (públicas) ---
  async fillForm(data: { name: string; price: string; description?: string; category?: string }) {
    await this.nameInput.fill(data.name);
    await this.priceInput.fill(data.price);
    if (data.description) await this.descriptionInput.fill(data.description);
    if (data.category) await this.categorySelect.selectOption(data.category);
  }

  async submit() {
    await this.saveButton.click();
  }

  async cancel() {
    await this.cancelButton.click();
  }

  async createProduct(data: { name: string; price: string; description?: string }) {
    await this.fillForm(data);
    await this.submit();
  }

  // --- Estado (para assertions no teste) ---
  get errors() {
    return this.page.locator('[class*="error"], [aria-invalid="true"], .field-error');
  }
}
```

---

## Page com lista/tabela

```typescript
// pages/product-list.page.ts
import { Page, Locator, expect } from '@playwright/test';
import { BasePage } from './base.page';
import { ProductFormPage } from './product-form.page';

export class ProductListPage extends BasePage {
  readonly url = '/products';

  private get searchInput() { return this.page.getByPlaceholder(/search|buscar/i); }
  private get newButton() { return this.page.getByRole('button', { name: /new|novo|add|criar/i }); }
  private get items() { return this.page.locator('[data-testid="product-card"], .product-item, tbody tr'); }
  private get emptyState() { return this.page.getByText(/no results|nenhum resultado|empty/i); }

  async search(query: string) {
    await this.searchInput.fill(query);
    await this.page.keyboard.press('Enter');
    await this.page.waitForLoadState('networkidle');
  }

  async clickNew(): Promise<ProductFormPage> {
    await this.newButton.click();
    return new ProductFormPage(this.page);
  }

  async clickItem(name: string) {
    await this.page.getByText(name).click();
  }

  async getItemCount(): Promise<number> {
    return this.items.count();
  }

  async expectItemVisible(name: string) {
    await expect(this.page.getByText(name)).toBeVisible();
  }

  async expectItemNotVisible(name: string) {
    await expect(this.page.getByText(name)).not.toBeVisible();
  }

  async expectEmpty() {
    await expect(this.emptyState).toBeVisible();
  }
}
```

---

## Componente reutilizável

```typescript
// pages/components/modal.component.ts
import { Page, Locator, expect } from '@playwright/test';

export class ModalComponent {
  private modal: Locator;

  constructor(private page: Page) {
    this.modal = page.locator('[role="dialog"], .modal').first();
  }

  async expectOpen() {
    await expect(this.modal).toBeVisible();
  }

  async expectClosed() {
    await expect(this.modal).not.toBeVisible();
  }

  async confirm() {
    await this.modal.getByRole('button', { name: /confirm|confirmar|yes|sim|ok/i }).click();
  }

  async cancel() {
    await this.modal.getByRole('button', { name: /cancel|cancelar|no|não/i }).click();
  }

  async close() {
    await this.modal.getByRole('button', { name: /close|fechar|×/i }).click();
  }
}
```

---

## Navbar / Layout reutilizável

```typescript
// pages/components/navbar.component.ts
import { Page } from '@playwright/test';

export class NavbarComponent {
  constructor(private page: Page) {}

  async navigateTo(section: string) {
    await this.page.getByRole('navigation').getByRole('link', { name: new RegExp(section, 'i') }).click();
  }

  async openUserMenu() {
    await this.page.getByRole('button', { name: /profile|perfil|menu|avatar/i }).click();
  }

  async logout() {
    await this.openUserMenu();
    await this.page.getByRole('menuitem', { name: /logout|sair/i }).click();
  }

  async getCurrentUser(): Promise<string> {
    return (await this.page.locator('[data-testid="user-name"], .user-name').textContent()) || '';
  }
}
```

---

## Uso no teste

```typescript
import { test, expect } from '@playwright/test';
import { ProductListPage } from '../../pages/product-list.page';
import { ModalComponent } from '../../pages/components/modal.component';

test.describe('Products', () => {
  test('should create and delete product', async ({ page }) => {
    const name = `Test ${Date.now()}`;

    // Criar
    const listPage = new ProductListPage(page);
    await listPage.goto();
    const formPage = await listPage.clickNew();
    await formPage.createProduct({ name, price: '99.90' });
    await listPage.expectItemVisible(name);

    // Deletar
    await listPage.clickItem(name);
    await page.getByRole('button', { name: /delete|excluir/i }).click();
    const modal = new ModalComponent(page);
    await modal.confirm();
    await listPage.expectItemNotVisible(name);
  });
});
```
