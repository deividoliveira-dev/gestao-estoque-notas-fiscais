# Gestão de Notas e Estoque: documentação

Mapa do que foi construído, onde está cada coisa e o caminho usado para fazer. É atualizada a cada etapa.

**Última atualização:** 29/12/2026 · **Dados:** 100% fictícios

---

## 1. Visão geral

Sistema para cadastrar **notas fiscais a pagar**, controlar **estoque** e acompanhar **despesas**. No futuro, uma IA vai ler a foto da nota só para agilizar o cadastro: quem confere são as regras do banco e uma pessoa.

A regra de negócio fica no **banco** (packages PL/SQL). O **APEX** cuida das telas e chama essas packages.

### Onde está cada peça

| O quê | Onde fica | Para que serve |
|---|---|---|
| Tabelas, packages, triggers e views | APEX → **SQL Workshop → Object Browser** | Guardam os dados e as regras |
| Scripts do banco | pasta `sql/` e APEX → **SQL Workshop → SQL Scripts** | Recriam o banco na ordem certa |
| Telas | APEX → **App Builder** → app **81694** "Gestão de Notas e Estoque" | O que o usuário vê |
| Ambiente de treino | Oracle XE 21c + SQL Developer, no computador | Praticar PL/SQL (banco separado do APEX) |

O workspace também guarda outro projeto. As telas ficam separadas por aplicação, mas o banco é compartilhado.

### Situação

| Parte | Status |
|---|---|
| Banco (tabelas, packages, triggers, views, dados) | ✅ pronto |
| Fornecedores: lista (página 10) | ✅ pronta |
| Fornecedores: ficha (página 11) | ✅ pronta e testada |
| Produtos (páginas 20 e 21) | ⏳ próxima |
| Notas, revisão, contas a pagar, estoque, painel | ⬜ a fazer |
| Leitura da foto por IA | ⬜ futuro |

---

## 2. Banco de dados

### 2.1 Scripts, em ordem

| Ordem | Script | O que faz |
|---|---|---|
| 1 | `01_tabelas.sql` | tabelas, regras e índices |
| 2 | `02a_validacao_spec.sql` | package de validação: o que ela oferece |
| 3 | `02b_validacao_body.sql` | package de validação: o código |
| 4 | `03a_processo_spec.sql` | package de processo: o que ela oferece |
| 5 | `03b_processo_body.sql` | package de processo: o código |
| 6 | `04a_triggers.sql` | limpeza, validação e auditoria automáticas |
| 7 | `04b_views.sql` | consultas prontas para as telas |
| 8 | `05_dados_ficticios.sql` | dados de teste |
| - | `99_remover.sql` | **apaga tudo** para recomeçar do zero |

A ordem importa porque uma peça depende da outra: tabelas → packages → triggers e views → dados.

### 2.2 Tabelas

| Tabela | Conteúdo |
|---|---|
| `NF_EMPRESA` | nossas empresas (quem compra) |
| `FORNECEDOR` | quem vende e emite a nota |
| `CATEGORIA_DESPESA` | classifica a nota; tipo `MERCADORIA` gera estoque |
| `PRODUTO` | produtos do nosso estoque |
| `PRODUTO_FORNECEDOR` | de-para: código do fornecedor → nosso produto, com `fator_conversao` |
| `NOTA_FISCAL` | cabeçalho da nota |
| `NF_ITEM` | itens da nota |
| `NF_DUPLICATA` | parcelas a pagar, com vencimento |
| `NF_IMPOSTO` | impostos da nota |
| `NF_INCONSISTENCIA` | problemas achados na validação |
| `ESTOQUE_MOVIMENTO` | kardex: toda entrada e saída |
| `NF_DOCUMENTO` | foto da nota e resposta da IA (uso futuro) |
| `NF_LOG` | registro técnico do que aconteceu |

### 2.3 Package `PKG_NF_VALIDACAO` (confere)

| Função / procedure | O que faz |
|---|---|
| `limpar` | tira pontos, barra e traço |
| `formatar_cnpj` | coloca pontos, barra e traço para mostrar |
| `cnpj_valido` / `cnpj_valido_sn` | confere o CNPJ; a `_sn` responde `S`/`N` para usar em SQL |
| `calcular_dv_cnpj` | calcula os dois dígitos finais do CNPJ |
| `chave_valida` / `chave_valida_sn` | confere a chave de acesso de 44 posições |
| `calcular_dv_chave`, `codigo_uf`, `decompor_chave`, `montar_chave` | apoio para trabalhar com a chave |
| `validar_nota` | confere a nota inteira e grava os problemas |

Regras da `validar_nota` (**ERRO** impede a aprovação; **ALERTA** só avisa):

1. CNPJ do fornecedor é válido
2. A nota foi emitida para a nossa empresa
3. A chave de acesso é válida e combina com número, série, modelo, data e fornecedor
4. As datas fazem sentido
5. A soma dos itens bate e, em mercadoria, todo item tem produto vinculado
6. O total bate, com desconto, frete, IPI e ICMS-ST
7. A soma das parcelas bate com o total, e os vencimentos são coerentes
8. Não parece ser uma nota lançada duas vezes

### 2.4 Package `PKG_NF_PROCESSO` (faz acontecer)

| Função / procedure | O que faz |
|---|---|
| `usuario_atual` | login do APEX ou, sem ele, usuário do banco |
| `saldo_produto` | soma o kardex e devolve o saldo |
| `vincular_produtos` | liga os itens aos nossos produtos pelo de-para |
| `enviar_para_revisao` | valida e coloca a nota em revisão |
| `aprovar_nota` | aprova e dá entrada no estoque |
| `rejeitar_nota` | recusa antes de aprovar, com motivo |
| `cancelar_nota` | cancela, estorna o estoque e cancela parcelas abertas |
| `registrar_pagamento` | marca a parcela como paga |
| `registrar_saida` | baixa do estoque, sem deixar saldo negativo |

Caminho da nota: `RASCUNHO → EM_REVISAO → APROVADA`, com as saídas `REJEITADA` e `CANCELADA`. Nota fiscal não se apaga: o histórico fica guardado.

### 2.5 Triggers

| Trigger | O que faz |
|---|---|
| `FORNECEDOR_BIU` | limpa e **valida** o CNPJ, põe a UF em maiúsculas, preenche a auditoria |
| `NOTA_FISCAL_BIU` | limpa a chave e o CNPJ do destinatário, preenche a auditoria |
| `NF_DUPLICATA_BIU` | preenche a auditoria |
| `ESTOQUE_MOVIMENTO_BI` | registra quem criou o movimento |
| `ESTOQUE_MOVIMENTO_BUD` | proíbe alterar ou apagar o kardex |
| `NF_DOCUMENTO_BI` | registra quem enviou e o tamanho da foto |

### 2.6 Views

| View | Mostra |
|---|---|
| `VW_CONTAS_A_PAGAR` | parcelas em aberto e se estão vencidas |
| `VW_ESTOQUE_SALDO` | saldo, custo médio e aviso de estoque mínimo |
| `VW_DESPESAS_MENSAIS` | total por mês e categoria (notas aprovadas) |

### 2.7 Dados fictícios

- Nossa empresa: **Atacado e Venda Ltda**
- 4 fornecedores, 7 produtos e 4 notas

| Nota | Fornecedor | Situação depois do script |
|---|---|---|
| 1520 | Papelaria Horizonte | aprovada |
| 88231 | TechNova | aprovada, 3 parcelas, a primeira paga |
| 312 | Alfa Serviços Digitais | aprovada; serviço, não gera estoque |
| 4410 | Distribuidora Rio Claro | **em revisão**: erro proposital, parcela de 980 e nota de 890 |

---

## 3. Aplicação APEX (app 81694)

### 3.1 Mapa das páginas

| Nº | Nome | Tipo | Para que serve |
|---|---|---|---|
| 10 | Fornecedor | Interactive Report | lista e busca de fornecedores |
| 11 | Cadastro de Fornecedor | Form (abre na lateral) | criar e editar fornecedor |

### 3.2 Lista de fornecedores (página 10)

A região usa **Source → Type → SQL Query**, com o CNPJ formatado pela package:

```sql
select id,
       pkg_nf_validacao.formatar_cnpj(cnpj) as cnpj,
       razao_social,
       nome_fantasia,
       uf,
       email,
       prazo_padrao_dias,
       ativo
  from fornecedor
```

Os títulos das colunas foram trocados em **Column → Heading**. O lápis abre a página 11.

### 3.3 Ficha do fornecedor (página 11)

| Campo | Ajuste | Motivo |
|---|---|---|
| `P11_ID` | mantido, oculto | diz qual registro está aberto |
| `P11_CRIADO_*` e `P11_ATUALIZADO_*` | removidos da tela | quem preenche é a trigger |
| `P11_CNPJ` | Maximum Length `18` | permite digitar com pontos |
| `P11_CNPJ` | **Computation** | limpa antes de gravar |
| `P11_CNPJ` | **Validation** "CNPJ valido" | avisa quando o CNPJ está errado |
| `P11_CNPJ` | **Validation** "CNPJ ja cadastrado" | avisa quando o fornecedor já existe |
| `P11_ATIVO` | Select List, valores fixos, padrão `S` | só aceita Sim ou Não |
| `P11_UF` | Select List, por SQL Query | só aceita estados que existem |

**Computation do CNPJ** (Point *After Submit*, Type *Expression*, Language *PL/SQL*):

```sql
pkg_nf_validacao.limpar(:P11_CNPJ)
```

**Validation do CNPJ** (Type *Expression*, Language *PL/SQL*), com a mensagem "CNPJ inválido. Confira os números digitados.":

```sql
pkg_nf_validacao.cnpj_valido(:P11_CNPJ)
```

A trigger `FORNECEDOR_BIU` também recusa CNPJ inválido. São duas camadas: a tela avisa de forma amigável, e o banco protege qualquer outra forma de entrada.

**Validation de CNPJ repetido** (Type *No Rows returned*: só passa se a consulta não achar nada), com a mensagem "Já existe um fornecedor com este CNPJ.":

```sql
select 1
  from fornecedor
 where cnpj = pkg_nf_validacao.limpar(:P11_CNPJ)
   and (:P11_ID is null or id <> :P11_ID)
```

A última linha ignora a própria ficha na edição. A garantia final é a constraint `FORNECEDOR_CNPJ_UK`.

**Lista de UF:**

```sql
select column_value as mostra,
       column_value as guarda
  from table(apex_string.split(
         'AC:AL:AP:AM:BA:CE:DF:ES:GO:MA:MT:MS:MG:PA:PB:PR:PE:PI:RJ:RN:RS:RO:RR:SC:SP:SE:TO', ':'))
 order by 1
```

**O que acontece ao salvar:** Computation limpa → Validation confere → Process grava → trigger valida e preenche a auditoria.

**Testes feitos (29/12/2026), todos com o resultado esperado:**

| Teste | Resultado |
|---|---|
| CNPJ com o dígito final errado | mostra "CNPJ inválido" e não salva |
| Editar e salvar a própria ficha | salva |
| Cadastrar um CNPJ que já existe | mostra "Já existe um fornecedor" e não salva |
| Cadastrar um fornecedor novo (Mercado Bom Preço Ltda) | aparece na lista |

---

## 4. Receitas: como fazer cada coisa

| Quero... | Caminho |
|---|---|
| Atualizar um script | SQL Workshop → **SQL Scripts** → clicar no nome → apagar, colar, **Save**, **Run** |
| Rodar uma consulta rápida | SQL Workshop → **SQL Commands** |
| Recriar o banco do zero | rodar `99_remover.sql` (apaga os dados) e depois os scripts na ordem da seção 2.1 |
| Editar uma página | App Builder → aplicação → página → **Page Designer** |
| Trocar a consulta de uma lista | clicar na região → **Source → Type → SQL Query** |
| Mudar o título de uma coluna | clicar na coluna → **Heading** |
| Mudar o texto de um campo ou botão | clicar nele → **Label** |
| Tirar um campo da tela | botão direito no item → **Delete** (a coluna continua no banco) |
| Transformar um campo em lista | **Type → Select List** e preencher **List of Values** |
| Tratar o valor antes de gravar | botão direito no item → **Create Computation** |
| Conferir o valor antes de gravar | botão direito no item → **Create Validation** |
| Achar uma propriedade | caixa **Filter**, no topo da direita |

Conferir se tudo compilou (o esperado é não voltar nenhuma linha):

```sql
select object_name, object_type, status
  from user_objects
 where status <> 'VALID'
```

---

## 5. Problemas já resolvidos

| Sintoma | Causa | Solução |
|---|---|---|
| `ORA-12899` ao salvar o CNPJ (18, máximo 14) | chegou ao banco com pontos | Computation *After Submit* com `limpar` |
| `CNPJ_DESTINATARIO must be declared` | a tabela instalada era a antiga | atualizar a tabela antes da package |
| Script rodou sem erro, mas na versão antiga | texto copiado de uma aba antiga | reabrir o arquivo e conferir o tamanho em bytes e a quantidade de comandos |
| `PLS-00323` | primeira linha diferente entre spec e body | deixar nome, tipos e ordem iguais |
| `PLS-00201` | nome desconhecido ou digitado errado | conferir a escrita e se o objeto existe |
| `PLS-00103` | erro de escrita | olhar a linha indicada e a palavra anterior |
| `ORA-00921` | comando incompleto | procurar parêntese aberto ou parte faltando |
| `ORA-28001` (XE) | senha expirada | `alter user ... identified by ...` |
| `ORA-01017` (XE) | usuário ou senha errados | corrigir na conexão do SQL Developer |

---

## 6. Próximos passos

1. Produtos
2. Notas com itens e parcelas (sugerir o vencimento pelo prazo padrão)
3. Revisão: ver inconsistências, aprovar ou rejeitar
4. Contas a pagar e pagamento
5. Estoque e painel
6. Login e permissões
7. Leitura da foto por IA, com confirmação de uma pessoa

---

## 7. Glossário rápido

| Termo | Significa |
|---|---|
| **Spec / Body** | o que a package oferece / o código dela |
| **Trigger** | código que dispara sozinho no banco |
| **View** | consulta guardada com um nome |
| **Constraint** | regra que o banco não deixa quebrar |
| **Kardex** | histórico de entradas e saídas do estoque |
| **De-para** | tradução do código do fornecedor para o nosso |
| **Duplicata** | parcela a pagar |
| **Page Designer** | editor da página: peças à esquerda, configurações à direita |
| **Interactive Report** | lista com busca e filtros |
| **Form** | ficha para criar ou editar um registro |
| **LOV** | lista de opções de um campo |
| **Computation** | muda ou calcula o valor de um campo |
| **Validation** | confere o valor e impede salvar se estiver errado |
| **Process** | executa a ação, como gravar no banco |
