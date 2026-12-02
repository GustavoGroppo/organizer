# Manual Rápido — Áxis Finance

Guia minimalista e objetivo para configurar, preencher no dia a dia e usar os gráficos para melhorar seu orçamento.

---

## 1. Como Limpar os Dados (Local + Nuvem Supabase)

1. Vá em **Configurações → Dados, Limpeza & Backup** (ou clique em **Limpar Exemplo** na tela inicial, se visível).
2. Clique em **Limpar Todos os Dados (Local + Nuvem)** e confirme.
3. O sistema marca os registros antigos como excluídos (`deleted_at`) e sincroniza imediatamente com o Supabase — limpando este dispositivo, o Supabase e os demais aparelhos na próxima sincronização, **mantendo suas categorias e subcategorias**.

---

## 2. Roteiro Inicial (5 minutos)

1. **Folha CLT** (`lib/ui/screens/payroll_screen.dart`):
   - Preencha **Salário Bruto**, **VR/VA** e **% de desconto do VR**.
   - Em **Convênio Médico**, preencha o valor unitário, quantidade de **vidas/dependentes** e **coparticipação**. Faça o mesmo no **Convênio Odonto**.
   - Clique em **Salvar** e em **Lançar Salário Líquido e VR no Mês**.
   - Use as abas **13º Salário** e **Férias CLT** sempre que quiser simular 1ª/2ª parcelas, abono de 10 dias ou 1/3.
2. **Investimentos** (`lib/ui/screens/investments_screen.dart`):
   - Cadastre suas caixinhas/CDBs/LCI escolhendo **`% do CDI`** ou taxa direta **`% ao Mês`**.
   - Selecione **Dias Úteis (252/ano)** ou **Todos os Dias (365/ano)**.
3. **Dívidas & Consignado** (`lib/ui/screens/debts_screen.dart`):
   - Cadastre dívidas negativadas (valor original + proposta de acordo), financiamentos e consignados CLT (descontados automaticamente no holerite).
4. **Categorias & Orçamentos** (`lib/ui/screens/budgets_screen.dart`):
   - Clique em **Categorias** para criar ou apagar categorias e subcategorias.
   - Crie tetos mensais para as categorias que você quer controlar (nos meses seguintes, use **Copiar Mês Anterior**).

---

## 3. Como Interpretar os Gráficos (Painel Analítico)

| Gráfico | O que responde na prática | Ação recomendada |
| --- | --- | --- |
| **Fluxo de Caixa + Saldo (6M)** | Se você está construindo ou queimando caixa mês a mês | Busque manter a linha de saldo positiva e taxa de poupança > 15% |
| **Burn Rate + Projeção Mensal** | Onde você vai terminar o mês mantendo o ritmo atual | Se a projeção pontilhada passar da meta, trave gastos variáveis ainda na semana |
| **Rigidez (Fixo vs Variável)** | Quanto da renda já nasce comprometida por fixos e parcelas | Acima de 65% indica alerta para não assumir novos parcelamentos |
| **Maiores Drenos (Subcategorias)** | Onde exatamente o dinheiro vaza e quanto **-20%** economiza no ano | Ataque primeiro os 2 maiores itens do ranking |
| **Gastos por Dia da Semana** | Quais dias concentram mais saídas (ex: sexta a domingo) | Defina um teto específico para o fim de semana no Pix/Cartão |
| **Meios de Pagamento** | Quanto vai no Crédito vs Pix/Débito | Se Crédito dominar +60%, monitore o **Comprometimento Futuro (12M)** |
| **Orçado vs Realizado (Orçamentos)** | Comparação visual direta entre teto planejado e gasto real | Realoque tetos ou pause gastos na categoria em âmbar/rosa |

---

## 4. Segurança & Sincronização Multi-aparelho

- **Supabase (PC Trabalho, PC Casa, Celular):** use a mesma *Project URL*, *Anon Key*, seu e-mail e senha nos 3 aparelhos. Após criar sua conta, desative `Allow new users to sign up` em `Authentication → Sign In` no painel do Supabase.
- **PIN Local no App:** em **Configurações → Segurança & Acesso Privado**, crie um PIN de acesso e trave a tela com o ícone de cadeado no topo sempre que sair do PC.
- **Migração SQL:** se você já tinha criado as tabelas antes da última atualização, execute os comandos `alter table ... add column if not exists` no final de [supabase_schema.sql](docs/supabase_schema.sql).
