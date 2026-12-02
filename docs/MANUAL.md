# Manual Rápido — Áxis Finance

Guia objetivo para limpar dados, subir extratos bancários (CSV), preencher cada módulo e analisar seus indicadores.

---

## 1. Como Limpar os Dados (Local + Nuvem Supabase)

1. Vá em **Configurações → Dados, Limpeza & Manual** (ou clique em **Limpar Exemplo** no painel inicial).
2. Clique em **Limpar Todos os Dados (Local + Nuvem)** e confirme.
3. O sistema marca os registros antigos como excluídos (`deleted_at`) e sincroniza imediatamente com o Supabase — limpando este dispositivo, a nuvem e os demais aparelhos ao sincronizar, **mantendo suas categorias e subcategorias**.

---

## 2. Como Subir Dados do Banco e Fatura (CSV)

1. **Baixe o arquivo no aplicativo ou internet banking:**
   - **Nubank:** App/Web → Extrato ou Fatura → Exportar → **CSV**
   - **Inter / C6 / Itaú / Bradesco / Santander / Mercado Pago:** Extrato ou Fatura → Baixar/Exportar → **`.csv`** *(se vier `.ofx` ou `.xlsx`, salve como CSV no Excel/Google Sheets).*
2. **Importe no Áxis Finance:**
   - Clique em **Subir CSV** no menu lateral (PC) ou **Lançamentos → CSV** (Celular).
   - Escolha o arquivo `.csv`.
3. **Configure as opções antes de importar:**
   - Confirme as colunas **Data**, **Descrição** e **Valor** (o sistema já interpreta datas `dd/mm/aaaa` e valores brasileiros `1.234,56`).
   - **Extrato da conta:** deixe marcada a opção **"Valores negativos são despesas"**.
   - **Fatura de cartão (valores positivos):** marque **"Tratar tudo como despesa"** e selecione Meio de Pagamento **Crédito**.
   - Lançamentos já existentes com a mesma assinatura são detectados como duplicados automaticamente.

---

## 3. Roteiro Inicial (5 minutos)

1. **Folha CLT** (`lib/ui/screens/payroll_screen.dart`): Salário Bruto, VR %, Convênio Médico (`unitário × vidas + coparticipação`), Odonto (`unitário × vidas`) + abas **13º Salário** e **Férias CLT**.
2. **Investimentos** (`lib/ui/screens/investments_screen.dart`): `% do CDI` ou `% ao Mês`, com contagem por **Dias Úteis (`252/ano`)** ou **Todos os Dias (`365/ano`)**.
3. **Dívidas & Consignado** (`lib/ui/screens/debts_screen.dart`): negativadas com oferta de acordo, financiamentos e consignados CLT (descontados no holerite).
4. **Categorias & Orçamentos** (`lib/ui/screens/budgets_screen.dart`): gerencie categorias/subcategorias e defina metas mensais.

---

## 4. Como Ler o Painel Executivo

- **Verde:** resultado positivo (sobra, poupança, meta respeitada, economia potencial).
- **Vermelho:** alerta/prejuízo (saldo negativo, estouro de teto, dívida).
- **Roxo Neon:** foco de seleção, estrutura tecnológica e tendências.

| Painel | O que analisar |
| --- | --- |
| **Fluxo de Caixa (6M)** | Compare Entradas (verde) × Saídas (vermelho) e o Saldo Líquido mensal abaixo do gráfico |
| **Índice de Saúde (0–100)** | Mede Poupança, Uso do Orçamento, Rigidez Fixa e Meses de Reserva |
| **Termômetro Diário & Tendência** | Linha roxa (real) vs tracejada (meta) e projeção até o dia 30 (verde = ok, vermelho = estouro) |
| **Rigidez & Maiores Drenos** | Se Fixos/Parcelados > 65%, evite parcelamentos; corte 20% nos maiores drenos |
| **Padrão Semanal & Pagamentos** | Descubra em qual dia da semana você gasta mais e quanto vai no Crédito vs Pix |
| **Orçado vs Realizado** | Comparação direta entre teto definido e gasto real por categoria |

---

## 5. Segurança & Multi-aparelho

- **Supabase:** use a mesma Project URL, Anon Key, seu e-mail e senha nos 3 aparelhos e desative `Allow new users to sign up` após criar sua conta.
- **PIN Local:** ative em **Configurações → Segurança & Acesso Privado** e trave o app pelo cadeado no topo sempre que sair do PC.
- **Migração SQL:** se já tinha criado as tabelas no Supabase antes das últimas atualizações, rode o bloco `alter table ... add column if not exists` no final de [supabase_schema.sql](supabase_schema.sql).
