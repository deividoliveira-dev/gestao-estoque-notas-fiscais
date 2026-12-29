-- =====================================================================
-- Script  : 04a_triggers.sql
-- Objetivo: limpeza, validação e auditoria automáticas
-- =====================================================================

create or replace trigger fornecedor_biu
before insert or update on fornecedor
for each row
begin
  :new.cnpj := pkg_nf_validacao.limpar(:new.cnpj);
  :new.uf   := upper(:new.uf);

  if not pkg_nf_validacao.cnpj_valido(:new.cnpj) then
    raise_application_error(-20100,
      'CNPJ inválido: ' || pkg_nf_validacao.formatar_cnpj(:new.cnpj));
  end if;

  if inserting then
    :new.criado_por := pkg_nf_processo.usuario_atual;
  else
    :new.atualizado_em  := systimestamp;
    :new.atualizado_por := pkg_nf_processo.usuario_atual;
  end if;
end;
/

-- A chave NÃO é bloqueada aqui: se a IA ler errado, a nota precisa ser
-- gravada mesmo assim para aparecer na tela de revisão com a inconsistência.
create or replace trigger nota_fiscal_biu
before insert or update on nota_fiscal
for each row
begin
  :new.chave_acesso      := pkg_nf_validacao.limpar(:new.chave_acesso);
  :new.cnpj_destinatario := pkg_nf_validacao.limpar(:new.cnpj_destinatario);

  if inserting then
    :new.criado_por := pkg_nf_processo.usuario_atual;
  else
    :new.atualizado_em  := systimestamp;
    :new.atualizado_por := pkg_nf_processo.usuario_atual;
  end if;
end;
/

create or replace trigger nf_duplicata_biu
before insert or update on nf_duplicata
for each row
begin
  if inserting then
    :new.criado_por := pkg_nf_processo.usuario_atual;
  else
    :new.atualizado_em  := systimestamp;
    :new.atualizado_por := pkg_nf_processo.usuario_atual;
  end if;
end;
/

create or replace trigger estoque_movimento_bi
before insert on estoque_movimento
for each row
begin
  :new.criado_por := pkg_nf_processo.usuario_atual;
end;
/

-- Kardex é imutável: correção se faz com novo movimento (ajuste/estorno)
create or replace trigger estoque_movimento_bud
before update or delete on estoque_movimento
begin
  raise_application_error(-20101,
    'Movimentos de estoque não podem ser alterados ou excluídos. Use ajuste ou estorno.');
end;
/

create or replace trigger nf_documento_bi
before insert on nf_documento
for each row
begin
  :new.enviado_por   := pkg_nf_processo.usuario_atual;
  :new.tamanho_bytes := dbms_lob.getlength(:new.imagem);
end;
/
