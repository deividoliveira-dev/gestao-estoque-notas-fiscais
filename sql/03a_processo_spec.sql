-- =====================================================================
-- Script  : 03a_processo_spec.sql
-- Objetivo: lista do que a package de processo oferece
-- =====================================================================

create or replace package pkg_nf_processo authid definer as

  -- Usuário do APEX quando houver sessão; senão, o usuário do banco
  function usuario_atual return varchar2;

  -- Saldo atual de um produto (soma do kardex)
  function saldo_produto(p_produto_id in number) return number;

  -- Vincula itens da nota aos produtos internos pelo de-para (PRODUTO_FORNECEDOR).
  -- Retorna quantos itens continuam sem produto.
  function vincular_produtos(p_nota_id in number) return number;

  procedure enviar_para_revisao(p_nota_id in number);

  -- Valida; se não houver ERRO, aprova e dá entrada no estoque (categoria MERCADORIA)
  procedure aprovar_nota(p_nota_id in number);

  procedure rejeitar_nota(p_nota_id in number, p_motivo in varchar2);

  -- Estorna o estoque e cancela as parcelas em aberto
  procedure cancelar_nota(p_nota_id in number, p_motivo in varchar2);

  procedure registrar_pagamento(
    p_duplicata_id    in number,
    p_data_pagamento  in date     default trunc(sysdate),
    p_valor_pago      in number   default null,   -- null = valor da parcela
    p_forma_pagamento in varchar2 default 'BOLETO'
  );

  procedure registrar_saida(
    p_produto_id  in number,
    p_quantidade  in number,
    p_observacao  in varchar2 default null
  );

end pkg_nf_processo;
/
