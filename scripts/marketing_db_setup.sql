-- Marketing Engine Database Setup - Phase 1 Complete

-- Crear tabla marketing_adsets
CREATE TABLE marketing_engine.marketing_adsets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    campaign_id UUID NOT NULL REFERENCES marketing_engine.marketing_campaigns(id) ON DELETE CASCADE,
    meta_adset_id VARCHAR(100),
    name VARCHAR(255) NOT NULL,
    targeting JSONB NOT NULL DEFAULT '{}',
    daily_budget DECIMAL(10,2),
    lifetime_budget DECIMAL(10,2),
    schedule_start TIMESTAMP,
    schedule_end TIMESTAMP,
    status VARCHAR(20) DEFAULT 'active',
    impressions INTEGER DEFAULT 0,
    clicks INTEGER DEFAULT 0,
    conversions INTEGER DEFAULT 0,
    spend DECIMAL(10,2) DEFAULT 0,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Crear tabla marketing_assets
CREATE TABLE marketing_engine.marketing_assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    filename VARCHAR(255) NOT NULL,
    storage_path VARCHAR(500) NOT NULL,
    bucket VARCHAR(100) NOT NULL,
    source_type VARCHAR(20) NOT NULL,
    generated_by VARCHAR(50),
    image_style VARCHAR(50),
    copy_variant VARCHAR(50),
    copy_text TEXT,
    prompt_used TEXT,
    generation_date TIMESTAMP DEFAULT NOW(),
    model_used VARCHAR(50),
    campaign_id UUID REFERENCES marketing_engine.marketing_campaigns(id) ON DELETE SET NULL,
    adset_id UUID REFERENCES marketing_engine.marketing_adsets(id) ON DELETE SET NULL,
    status VARCHAR(30) DEFAULT 'pending',
    approved_by VARCHAR(100),
    approved_at TIMESTAMP,
    meta_ad_id VARCHAR(100),
    published_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Crear tabla marketing_approvals
CREATE TABLE marketing_engine.marketing_approvals (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    asset_id UUID NOT NULL REFERENCES marketing_engine.marketing_assets(id) ON DELETE CASCADE,
    action VARCHAR(20) NOT NULL,
    approved_by VARCHAR(100),
    previous_copy TEXT,
    new_copy TEXT,
    copy_was_modified BOOLEAN DEFAULT false,
    selected_campaign_id UUID REFERENCES marketing_engine.marketing_campaigns(id) ON DELETE SET NULL,
    selected_adset_id UUID REFERENCES marketing_engine.marketing_adsets(id) ON DELETE SET NULL,
    notes TEXT,
    result_status VARCHAR(30),
    meta_ad_id VARCHAR(100),
    published_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);

-- Crear tabla marketing_pulses
CREATE TABLE marketing_engine.marketing_pulses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    agent_type VARCHAR(50) NOT NULL,
    product_id VARCHAR(100),
    frequency VARCHAR(50) NOT NULL,
    cron_expression VARCHAR(100),
    images_per_run INTEGER DEFAULT 4,
    is_active BOOLEAN DEFAULT true,
    is_running BOOLEAN DEFAULT false,
    last_run TIMESTAMP,
    next_run TIMESTAMP,
    total_runs INTEGER DEFAULT 0,
    last_run_status VARCHAR(30),
    last_run_error TEXT,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Índices para marketing_itinerary
CREATE INDEX idx_itinerary_agent ON marketing_engine.marketing_itinerary(agent_type);
CREATE INDEX idx_itinerary_active ON marketing_engine.marketing_itinerary(is_active) WHERE is_active = true;
CREATE INDEX idx_itinerary_last_used ON marketing_engine.marketing_itinerary(last_used);

-- Índices para marketing_campaigns
CREATE INDEX idx_campaigns_status ON marketing_engine.marketing_campaigns(status);
CREATE INDEX idx_campaigns_meta ON marketing_engine.marketing_campaigns(meta_campaign_id);
CREATE INDEX idx_campaigns_name ON marketing_engine.marketing_campaigns(name);

-- Índices para marketing_adsets
CREATE INDEX idx_adsets_campaign ON marketing_engine.marketing_adsets(campaign_id);
CREATE INDEX idx_adsets_status ON marketing_engine.marketing_adsets(status);
CREATE INDEX idx_adsets_meta ON marketing_engine.marketing_adsets(meta_adset_id);

-- Índices para marketing_assets
CREATE INDEX idx_assets_bucket ON marketing_engine.marketing_assets(bucket);
CREATE INDEX idx_assets_status ON marketing_engine.marketing_assets(status);
CREATE INDEX idx_assets_source_type ON marketing_engine.marketing_assets(source_type);
CREATE INDEX idx_assets_generated_by ON marketing_engine.marketing_assets(generated_by);
CREATE INDEX idx_assets_campaign ON marketing_engine.marketing_assets(campaign_id);
CREATE INDEX idx_assets_created ON marketing_engine.marketing_assets(created_at DESC);

-- Índices para marketing_approvals
CREATE INDEX idx_approvals_asset ON marketing_engine.marketing_approvals(asset_id);
CREATE INDEX idx_approvals_action ON marketing_engine.marketing_approvals(action);
CREATE INDEX idx_approvals_approved_by ON marketing_engine.marketing_approvals(approved_by);
CREATE INDEX idx_approvals_created ON marketing_engine.marketing_approvals(created_at DESC);

-- Índices para marketing_pulses
CREATE INDEX idx_pulses_active ON marketing_engine.marketing_pulses(is_active) WHERE is_active = true;
CREATE INDEX idx_pulses_next_run ON marketing_engine.marketing_pulses(next_run) WHERE next_run IS NOT NULL;
CREATE INDEX idx_pulses_agent ON marketing_engine.marketing_pulses(agent_type);

-- Insertar datos del Itinerary (16 estilos)
INSERT INTO marketing_engine.marketing_itinerary (agent_type, style, copy_variant, prompt_template, copy_template) VALUES
('nexIQ', 'ProductoHero', 'Técnico', 'Professional commercial product photography of Nexiq USB Link diagnostic scanner, no people, isolated on clean background, 4:5 vertical format, sharp focus, studio lighting, automotive diagnostic tool, black and blue color scheme, commercial photography style', 'Professional diagnostic scanner for truck technicians. Specifications: {especificaciones_tecnicas} Compatibility: {compatibilidad} Guarantee: {garantia} Order now: {precio}'),
('nexIQ', 'ProductoEnUso', 'Comparativo', 'Nexiq diagnostic scanner connected to truck engine bay, no people, workshop setting, diagnostic equipment, clean professional shot, 4:5 vertical format, technical product photography', 'Transform your truck diagnosis process. Main benefit: {beneficio_principal} Results comparison: {comparacion_resultados} Use cases: {casos_uso} Client data: {data_cliente}'),
('nexIQ', 'DetalleTecnico', 'Beneficio', 'Close-up detail shot of Nexiq scanner interface screen showing diagnostic codes, no people, technical precision, clean lighting, 4:5 vertical format, macro product photography', 'Decode every fault code with precision. Technical details: {detalles_tecnicos} Precision: {precision} OEM Compatibility: {compatibilidad_oem} Technical support: {soporte_tecnico}'),
('nexIQ', 'Lifestyle', 'Urgencia', 'Flat lay arrangement of Nexiq scanner with truck diagnostic cables and tools, no people, clean workspace, professional setup, 4:5 vertical format, minimal aesthetic', 'Diagnose faster, fix sooner. Urgency: {urgencia} Quick diagnosis: {diagnostico_rapido} Availability: {disponibilidad} Call to action: {llamada_accion}'),
('caterpillar', 'ProductoHero', 'Industrial', 'Professional product photography of Caterpillar diagnostic equipment, no people, yellow and black colors, isolated on clean background, 4:5 vertical format, heavy equipment tools, commercial photography', 'CAT-grade diagnostic power. Capacity: {capacidad} Compatibility: {compatibilidad} CAT Guarantee: {garantia_cat} Promotion: {promo}'),
('caterpillar', 'ProductoEnUso', 'Potencia', 'CAT diagnostic tool near heavy machinery engine, no people, industrial workshop setting, technical equipment, 4:5 vertical format, clean professional shot', 'Heavy-duty diagnostics for heavy-duty machines. Performance: {rendimiento} Engine specs: {especificaciones_motor} Durability: {durabilidad} Support: {soporte}'),
('caterpillar', 'Especificaciones', 'Confiabilidad', 'Caterpillar equipment diagnostic display showing technical specs and readings, no people, clean interface, data visualization, 4:5 vertical format, technical product', 'Precision data, reliable results. Metrics: {metricas} Reports: {reportes} Updates: {actualizaciones} Accuracy: {exactitud}'),
('caterpillar', 'Comparativa', 'Datos', 'Before and after diagnostic scan results display, no people, clean technical visualization, CAT equipment interface, 4:5 vertical format, data-driven imagery', 'See the difference CAT makes. Comparison: {comparacion} Results: {resultados} Efficiency: {eficiencia} Cost benefit: {costo_beneficio}'),
('johndeere', 'ProductoHero', 'Rural', 'Professional product photography of John Deere diagnostic equipment, no people, green and yellow colors, clean background, 4:5 vertical format, agricultural technology tools, commercial photography', 'JD precision for your farm. Tradition: {tradicion} Innovation: {innovacion} Precision: {precision} Productivity: {productividad}'),
('johndeere', 'ProductoEnUso', 'Productividad', 'John Deere tractor diagnostic tool in agricultural workshop, no people, farm equipment setting, clean technical shot, 4:5 vertical format', 'Maximize your harvest efficiency. Yield increase: {aumento_rendimiento} Time reduction: {reduccion_tiempo} Fuel savings: {ahorro_combustible} Results: {resultado}'),
('johndeere', 'Tecnologia', 'Innovación', 'John Deere precision agriculture technology display showing GPS and diagnostic data, no people, clean interface, modern farming equipment, 4:5 vertical format', 'Technology that works as hard as you do. Technology: {tecnologia} GPS: {gps} Automation: {automatizacion} Connectivity: {conectividad}'),
('johndeere', 'Especificaciones', 'Tradición', 'JD equipment diagnostic screen with technical specifications and farming data, no people, clean visualization, agricultural technology, 4:5 vertical format', 'Built on tradition, powered by innovation. Heritage: {herencia} Quality: {calidad} Local support: {soporte_local} Community: {comunidad}'),
('case', 'ProductoHero', 'Constructor', 'Professional product photography of Case construction diagnostic equipment, no people, orange and black colors, isolated on clean background, 4:5 vertical format, heavy equipment tools, commercial photography', 'Built rugged for construction. Resistance: {resistencia} Capacity: {capacidad} Versatility: {versatilidad} Guarantee: {garantia}'),
('case', 'ProductoEnUso', 'Resistente', 'Case equipment diagnostic tool in construction workshop setting, no people, industrial environment, clean technical shot, 4:5 vertical format', 'Equipment that can handle the job. Terrain: {terreno} Conditions: {condiciones} Durability: {durabilidad} Maintenance: {mantenimiento}'),
('case', 'Potencia', 'Rendimiento', 'Case construction equipment components and diagnostic tools, no people, robust industrial design, clean product staging, 4:5 vertical format', 'More power, more productivity. Speed: {velocidad} Power: {potencia} Efficiency: {eficiencia} Output: {output}'),
('case', 'Durabilidad', 'Valor', 'Case equipment built tough diagnostic interface showing durability specs, no people, clean industrial design, 4:5 vertical format, technical product', 'Invest in lasting value. Investment: {inversion} Operating cost: {costo_operacion} Lifetime: {tiempo_vida} Resale: {resale}');