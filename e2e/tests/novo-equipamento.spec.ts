import { expect, test } from '../support/app.ts';

test('cadastra um equipamento, coleta com ele e volta ao padrão', async ({ app, page }) => {
  await app.open('#/equipamentos');
  await app.button('Novo equipamento').click();
  await app.button('Salvar equipamento').click();
  await expect(app.text('Dê um nome ao aparelho')).toBeVisible();

  await app.type('Nome', 'Stolf caseiro');
  await app.type('Peso que cai (kg)', '3');
  await app.type('Resto do aparelho (kg)', '3,5');
  await app.type('Altura de queda (cm)', '50');
  await app.type('Diâmetro do cone (mm)', '13');
  await expect(app.text(/R = 4,90 \+ 5,22 N/)).toBeVisible();
  await app.button('Salvar equipamento').click();
  await expect(page).toHaveURL(/#\/equipamentos$/);

  await app.section('Coletar').click();
  await expect(app.button(/Stolf caseiro/)).toBeVisible();
  await app.reloadAfterSaving(/"name":"Stolf caseiro"/);
  await expect(app.button(/Stolf caseiro/)).toBeVisible({ timeout: 25_000 });

  await app.section('Equipamentos').click();
  await app.radio(/Stolf padrão/).click();
  await app.section('Coletar').click();
  await expect(app.button(/Stolf padrão/)).toBeVisible();
});
