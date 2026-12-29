-- =====================================================================
-- Script  : 02a_validacao_spec.sql
-- Objetivo: lista do que a package de validação oferece (CNPJ, chave, nota)
-- =====================================================================

create or replace package pkg_nf_validacao authid definer as

  -- Estrutura da chave de acesso da NF-e (44 posições)
  type t_chave is record (
    codigo_uf        varchar2(2),   -- 01-02  código IBGE da UF
    ano_mes          varchar2(4),   -- 03-06  AAMM da emissão
    cnpj             varchar2(14),  -- 07-20  CNPJ do emitente
    modelo           varchar2(2),   -- 21-22  55 ou 65
    serie            varchar2(3),   -- 23-25
    numero           varchar2(9),   -- 26-34
    tipo_emissao     varchar2(1),   -- 35
    codigo_numerico  varchar2(8),   -- 36-43
    dv               varchar2(1)    -- 44
  );

  -- Remove máscara (pontos, barras, espaços) e coloca em maiúsculas
  function limpar(p_texto in varchar2) return varchar2 deterministic;

  -- CNPJ (numérico ou alfanumérico)
  function calcular_dv_cnpj(p_base in varchar2) return varchar2;
  function cnpj_valido(p_cnpj in varchar2) return boolean;
  function cnpj_valido_sn(p_cnpj in varchar2) return varchar2;   -- 'S'/'N' para usar em SQL
  function formatar_cnpj(p_cnpj in varchar2) return varchar2;

  -- Chave de acesso
  function codigo_uf(p_uf in varchar2) return varchar2;
  function calcular_dv_chave(p_base in varchar2) return varchar2;
  function chave_valida(p_chave in varchar2) return boolean;
  function chave_valida_sn(p_chave in varchar2) return varchar2;
  function decompor_chave(p_chave in varchar2) return t_chave;
  function montar_chave(
    p_uf               in varchar2,
    p_data_emissao     in date,
    p_cnpj             in varchar2,
    p_modelo           in varchar2,
    p_serie            in number,
    p_numero           in number,
    p_tipo_emissao     in varchar2 default '1',
    p_codigo_numerico  in varchar2 default null
  ) return varchar2;

  -- Valida a nota inteira e grava o resultado em NF_INCONSISTENCIA.
  -- p_qtd_erros = quantidade de inconsistências com severidade ERRO.
  procedure validar_nota(p_nota_id in number, p_qtd_erros out number);

end pkg_nf_validacao;
/
