# Áxis Finance — Seu Cérebro Financeiro Multiplataforma

Aplicativo nativo completo, minimalista e em **modo escuro**, criado para organizar todas as suas finanças entre **PC do Trabalho (Windows)**, **PC de Casa (Windows)** e **Celular Android**, com sincronização automática em nuvem e funcionamento offline rápido (SQLite local-first).

## O que o Áxis Finance faz

- **Visão Geral & Múltiplos Gráficos**:
  - Fluxo de caixa dos últimos 6 meses (Receitas vs Despesas)
  - Gráfico interativo por **Categorias (com ícones)** e detalhamento de **Subcategorias**
  - Ritmo de gastos diários no mês vs meta ideal do orçamento
  - Projeção de **Comprometimento Futuro (12 meses)** somando parcelamentos, financiamentos, consignado e acordos
  - Lista de próximos vencimentos com baixa rápida
- **Lançamentos, Parcelamentos & CSV**:
  - Despesas e receitas com categorias personalizadas (ícones e cores), subcategorias, conta/cartão e status (`Pago`, `A pagar`, `Atrasado`)
  - **Motor de Parcelamento (`2x` até `60x`)** gerando todas as parcelas futuras com data de vencimento individual e controle por grupo
  - **Importador de CSV inteligente**: detecta automaticamente formato e colunas de Nubank (Conta e Cartão), Itaú, Inter, C6, Bradesco, Santander e CSVs genéricos (`UTF-8` e `Latin-1`), evita duplicados e sugere categorias
- **Orçamentos**:
  - Limites mensais por categoria e subcategoria com cálculo de valor disponível por dia
  - Monitor da **Regra 50 / 30 / 20** (Necessidades / Desejos / Dívidas & Reserva)
  - Cópia de orçamentos do mês anterior em 1 clique
- **Salário Bruto CLT & Benefícios**:
  - Cálculo progressivo de **INSS** faixa por faixa e **IRRF** (comparando automaticamente Deduções Legais vs Desconto Simplificado Mensal)
  - **Vale Refeição (VR)**, **Vale Alimentação (VA)**, **Vale Transporte (6%)**, **Convênio Médico/Odonto**, dependentes, pensão, FGTS (8%) e 13º/Férias
  - Integração automática com parcelas de **Consignado CLT** e lançamento do salário líquido + VR no mês em 1 clique
- **Investimentos & Caixinhas (% do CDI)**:
  - Taxas CDI e Selic editáveis ou atualizadas direto pelo **Banco Central (BCB)**
  - Cadastro de Caixinhas, CDBs, LCIs/LCAs e Tesouro configurando **% do CDI** (ex.: `100%`, `110%`, `115%`)
  - Rendimento líquido diário, mensal e projeção composta (1, 2 e 5 anos) já descontando IR regressivo ou isenção
- **Central de Dívidas (3 Pilares + Estrategista)**:
  - **Dívidas Negativadas (Serasa / SPC)**: valor original vs cobrado vs proposta de acordo, cálculo de desconto %, data de prescrição (5 anos) e acordos parcelados
  - **Financiamentos (PRICE / SAC)**: acompanhamento de parcelas e **Simulador de Amortização Extraordinária**
  - **Empréstimos Consignados CLT**: monitor da **margem consignável de 35%** integrada ao holerite + **Simulador de Portabilidade**
  - **Estrategista Avalanche vs Bola de Neve** para quitar tudo pagando menos juros
- **Cérebro IA (DeepSeek, Google Gemini e OpenRouter)**:
  - Conecte sua chave de API do **DeepSeek**, **Gemini**, **OpenRouter** ou endpoint compatível OpenAI para analisar seus números reais (com opção de mascarar nomes de bancos/credores)
  - Inclui **Diagnóstico Local Instantâneo** que funciona mesmo sem internet ou chave de API

## Sincronização entre PC do Trabalho, PC de Casa e Celular Android

1. Crie um projeto gratuito em [Supabase](https://supabase.com).
2. No **SQL Editor** do Supabase, execute o script completo em [docs/supabase_schema.sql](docs/supabase_schema.sql).
3. Em **Configurações -> Sincronização em Nuvem** no Áxis Finance, informe a **Project URL**, a **Anon Key** e faça login com o mesmo e-mail e senha nos 3 aparelhos.
4. O app funciona offline via SQLite (`axis_finance.db`) e sincroniza automaticamente quando houver conexão. Também possui **Exportação/Importação de Backup (.json)**.

## Uso no PC da Empresa (Sem `.exe` — App Instalável PWA)

Se o antivírus da empresa bloquear arquivos `.exe`, você pode usar o **Áxis Finance como aplicativo de janela própria no Windows via Edge/Chrome** mantendo este repositório **Privado**:

1. A cada commit na `main`, o workflow [deploy-pwa.yml](.github/workflows/deploy-pwa.yml) gera o app web autônomo na branch **`pwa-dist`** (sem depender de CDN externa).
2. Conecte este repositório na **Vercel** (`https://vercel.com/new`) ou **Cloudflare Pages** selecionando a branch **`pwa-dist`** (Framework: *Other*, sem comando de build).
3. Abra o link gerado no **Microsoft Edge** ou **Google Chrome** e clique no ícone **Instalar aplicativo** na barra de endereços — ele cria o ícone do **Áxis Finance** no Menu Iniciar e Barra de Tarefas sem nenhum `.exe`!

## Compilação Nativa (Windows `.exe` e Android `.apk`)

O repositório inclui o workflow GitHub Actions [.github/workflows/build-releases.yml](.github/workflows/build-releases.yml) que gera automaticamente:
- **Windows Portátil (`axis-finance-windows-portable.zip`)**: basta descompactar e rodar `axis_finance.exe` (ideal inclusive para PC do trabalho sem permissão de administrador)
- **Android APK (`app-release.apk`)**: instalável diretamente no celular Android

Para compilar localmente:
```bash
flutter pub get
flutter test
flutter build apk --release      # Android
flutter build windows --release  # Windows (em máquina Windows)
```
