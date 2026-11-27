-- =========================================================================
-- MIGRACAO: CONTROLE DE SERIE E PROXIMO NUMERO DA NF-E POR FILIAL
-- Execute este script no Supabase SQL Editor (Settings > SQL Editor)
-- =========================================================================

-- 1. Adicionar colunas de numeração fiscal por filial (public.filiais)
ALTER TABLE public.filiais
  ADD COLUMN IF NOT EXISTS nfe_serie integer NOT NULL DEFAULT 2,
  ADD COLUMN IF NOT EXISTS nfe_proximo_numero integer NOT NULL DEFAULT 1;

-- 2. Adicionar fallback de numeração em public.configuracoes_fiscais
ALTER TABLE public.configuracoes_fiscais
  ADD COLUMN IF NOT EXISTS nfe_serie integer NOT NULL DEFAULT 2,
  ADD COLUMN IF NOT EXISTS nfe_proximo_numero integer NOT NULL DEFAULT 1;

-- 3. Garantir colunas de número e série da NF-e na tabela public.vendas
ALTER TABLE public.vendas
  ADD COLUMN IF NOT EXISTS nfe_numero integer,
  ADD COLUMN IF NOT EXISTS nfe_serie integer;

-- 4. Inicializar o próximo número nas filiais existentes com base na última NF-e emitida
UPDATE public.filiais f
SET nfe_proximo_numero = COALESCE(
  (
    SELECT MAX(nf.numero_nfe) + 1
    FROM public.notas_fiscais nf
    WHERE (nf.filial_id = f.id OR (nf.filial_id IS NULL AND nf.empresa_id = f.empresa_id))
      AND COALESCE(nf.serie, f.nfe_serie, 2) = COALESCE(f.nfe_serie, 2)
  ),
  918
)
WHERE COALESCE(f.nfe_proximo_numero, 1) <= 1;

UPDATE public.configuracoes_fiscais cf
SET nfe_proximo_numero = COALESCE(
  (
    SELECT MAX(nf.numero_nfe) + 1
    FROM public.notas_fiscais nf
    WHERE nf.empresa_id = cf.tenant_id
      AND COALESCE(nf.serie, cf.nfe_serie, 2) = COALESCE(cf.nfe_serie, 2)
  ),
  918
)
WHERE COALESCE(cf.nfe_proximo_numero, 1) <= 1;
