-- EXPONER TABLAS EBAY EN LA API
-- =========================================

-- compras_ebay
GRANT USAGE ON SCHEMA public TO web_anon;
ALTER TABLE public.compras_ebay ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS compras_ebay_all ON public.compras_ebay;
CREATE POLICY compras_ebay_all ON public.compras_ebay FOR ALL USING (true) WITH CHECK (true);
GRANT ALL ON public.compras_ebay TO web_anon;
GRANT ALL ON public.compras_ebay TO anon;

-- compras_ebay2
GRANT USAGE ON SCHEMA public TO web_anon;
ALTER TABLE public.compras_ebay2 ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS compras_ebay2_all ON public.compras_ebay2;
CREATE POLICY compras_ebay2_all ON public.compras_ebay2 FOR ALL USING (true) WITH CHECK (true);
GRANT ALL ON public.compras_ebay2 TO web_anon;
GRANT ALL ON public.compras_ebay2 TO anon;

-- Recargar PostgREST
NOTIFY pgrst, 'reload';