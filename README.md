# StolfApp

Aplicativo para coletar e interpretar a resistência do solo à penetração com o
penetrômetro de impacto modelo IAA/Planalsucar-Stolf. Funciona no navegador do
celular e do computador e continua funcionando no campo, sem internet.

## O que o app faz

- **Coletar**: registra a profundidade da haste a cada golpe, mostra o perfil
  de resistência ao vivo e guarda a posição do GPS ao concluir o ponto.
- **Relatórios**: pontos sobre o mapa real, por satélite ou ruas, gráfico Stolf
  ou de barras, ponto médio, comparação de perfis por toque longo, mapa e
  gráfico em tela cheia.
- **Equipamentos**: Stolf padrão e, com a feature liberada, aparelhos próprios.
- **Exportar**: CSV por camada de 5 cm e das leituras brutas. O envio ao Google
  Drive aparece quando há uma chave configurada.
- **Sobre**: método, referências e agradecimentos.

Os dados ficam só no aparelho, no armazenamento do navegador. Limpar os dados
do site apaga as coletas, então exporte o que for importante.

As imagens do mapa vêm da internet, só enquanto um relatório está aberto. O
fornecedor recebe a região que está na tela, nunca as leituras. Sem internet,
os pontos continuam no mapa, sem a imagem do terreno.

## Rodar no computador

É preciso ter o [Flutter](https://docs.flutter.dev/get-started/install) 3.50.4.

```bash
flutter pub get
```

```bash
flutter run -d chrome
```

Opções de compilação, com `--dart-define`:

| Opção | Efeito |
| --- | --- |
| `FEATURE_NOVO_EQUIPAMENTO=true` | Libera o cadastro de equipamento. |
| `GOOGLE_CLIENT_ID=…` | Liga o envio ao Google Drive. É o ID de um cliente OAuth do tipo "Aplicativo da Web", com as APIs do Drive e do Sheets ativas e o endereço do app nas origens autorizadas. |
| `ARCGIS_API_KEY=…` | Liga as imagens de satélite da Esri. Sem ela, o mapa mostra as ruas do OpenStreetMap. |

## Publicar

Todo push no `main` roda os testes e, se passarem, publica a versão web no
GitHub Pages. Nos outros branches o mesmo fluxo só testa. O ID do cliente
Google vem da variável `GOOGLE_CLIENT_ID` do repositório, e a chave do mapa, da
variável `ARCGIS_API_KEY`.

### Imagens de satélite

1. Crie uma conta no [ArcGIS Location Platform](https://location.arcgis.com).
2. Crie uma credencial do tipo chave de API só com o privilégio de mapas base
   (Location services > Basemaps).
3. Restrinja a chave ao endereço do app, no campo de referenciadores: ela fica
   visível no navegador de quem usa o app.
4. No GitHub, em Settings > Secrets and variables > Actions > Variables, crie
   `ARCGIS_API_KEY` com a chave e rode de novo o fluxo do `main`.

A chave vale por até um ano. Quando vencer, o mapa avisa que não conseguiu
carregar as imagens: gere outra e atualize a variável.

Para gerar os arquivos localmente, em `build/web`:

```bash
tool/build_web.sh
```

Use sempre esse script, e não `flutter build web`: ele identifica a versão para
o uso sem internet. Uma versão nova é baixada em segundo plano e entra em uso
na próxima vez que o app for aberto.

## Testes

Unitários e de telas:

```bash
flutter test
```

De ponta a ponta, no navegador. Eles usam os dois builds:

```bash
tool/build_web.sh build/web && tool/build_web.sh build/web-preview --dart-define=FEATURE_NOVO_EQUIPAMENTO=true --dart-define=GOOGLE_CLIENT_ID=teste --dart-define=ARCGIS_API_KEY=teste
```

```bash
cd e2e && npm ci && npx playwright install chromium && npm test
```

## Organização do código

| Pasta | Conteúdo |
| --- | --- |
| `lib/domain` | Regras de negócio: fórmula, camadas, classes, mapa e planilhas. Só funções puras. |
| `lib/state` | Estado único do app, eventos e o redutor puro que os aplica. |
| `lib/data` | Gravação no aparelho. |
| `lib/services` | GPS, som, imagens do mapa, arquivos e Google Drive, cada um atrás de uma interface. |
| `lib/design_system` | Componentes próprios, cores, ícones e ilustrações. |
| `lib/chart` | Gráficos: funções puras montam a cena e um único pintor desenha. |
| `lib/features` | Telas. |
| `web` | Página inicial e uso sem internet. |

O caminho de uma mudança é sempre o mesmo: a tela envia um evento, o redutor
devolve o novo estado, a tela se redesenha e a diferença é gravada.

## Cálculo da resistência

Fórmula dos holandeses, como em Stolf (1991):

```
R = (M + m)·g/A + (M / (M + m)) · (M·g·h/A) · N
```

`M` é o peso que cai, `m` o resto do aparelho, `h` a altura de queda, `A` a
área da base do cone e `N` os golpes por decímetro. Para o Stolf padrão vale
`R = 5,6 + 6,89 N` em kgf/cm², convertida para MPa pelo fator 0,0980665.

| Classe | Resistência |
| --- | --- |
| Baixa | menor que 1 MPa |
| Moderada | de 1 a 2 MPa |
| Alta | de 2 a 4 MPa |
| Muito alta | 4 MPa ou mais |

As camadas têm 5 cm. Um golpe que atravessa mais de uma camada é dividido entre
elas na proporção da profundidade.

## Licenças de terceiros

As fontes Manrope e JetBrains Mono usam a SIL Open Font License, com os textos
em `assets/fonts`.
