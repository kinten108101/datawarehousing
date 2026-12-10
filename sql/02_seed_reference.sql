-- =============================================================================
-- Reference Dimension Seeds & Default DSS Configuration
-- Aligned with ui/DssStore.qml and docs/star_schema_dalat_dss.drawio
-- =============================================================================

INSERT INTO dw.dim_segment (
    segment_code, segment_name, age_bracket, travel_party_type, preferred_channels, booking_lead_days
) VALUES
    ('teenagers', 'Giới trẻ / Gen Z', '18-25', 'Friends / Solo', 'TikTok, Instagram, OTA App', 7),
    ('adults',    'Người lớn / Cặp đôi', '26-40', 'Couple / Remote', 'Instagram, Google, OTA App', 14),
    ('families',  'Gia đình', '30-55', 'Family / Group', 'Facebook, Google, Direct Web', 21)
ON CONFLICT (segment_code) DO UPDATE SET
    segment_name       = EXCLUDED.segment_name,
    age_bracket        = EXCLUDED.age_bracket,
    travel_party_type  = EXCLUDED.travel_party_type,
    preferred_channels = EXCLUDED.preferred_channels,
    booking_lead_days  = EXCLUDED.booking_lead_days;

INSERT INTO dw.dim_theme (
    theme_code, theme_name, theme_category, primary_keywords,
    is_outdoor, ideal_temp_min_c, ideal_temp_max_c, rain_sensitivity, is_active
) VALUES
    ('cloud_glamping', 'Săn mây & Glamping', 'Nature / Outdoor', 'săn mây đa phú, glamping, cắm trại thông',
     TRUE, 12.0, 19.0, 'high', TRUE),
    ('flower_checkin', 'Mùa hoa & Check-in', 'Seasonal Sightseeing', 'hoa dã quỳ, mai anh đào, đồi cỏ hồng',
     TRUE, 14.0, 22.0, 'medium', TRUE),
    ('hilltop_cafe', 'Cafe view đồi', 'Relaxation / Lifestyle', 'cafe rừng thông, tiệm bánh, săn hoàng hôn',
     FALSE, 13.0, 23.0, 'low', TRUE),
    ('night_hotpot', 'Lẩu gà & Chợ đêm', 'Culinary / Indoor', 'lẩu gà lá é, chợ đêm, ẩm thực lạnh',
     FALSE, 10.0, 20.0, 'low', TRUE)
ON CONFLICT (theme_code) DO UPDATE SET
    theme_name        = EXCLUDED.theme_name,
    theme_category    = EXCLUDED.theme_category,
    primary_keywords  = EXCLUDED.primary_keywords,
    is_outdoor        = EXCLUDED.is_outdoor,
    ideal_temp_min_c  = EXCLUDED.ideal_temp_min_c,
    ideal_temp_max_c  = EXCLUDED.ideal_temp_max_c,
    rain_sensitivity  = EXCLUDED.rain_sensitivity;

INSERT INTO dw.dim_weather (
    weather_code, condition_label, temp_band, rain_band, outdoor_risk_level, recommended_setting
) VALUES
    ('crisp_dry',   'Se lạnh khô ráo', '12-17C', '0-1mm',   'low',    'outdoor'),
    ('cool_clear',  'Mát mẻ nắng nhẹ', '17-22C', '0-2mm',   'low',    'outdoor'),
    ('mist_drizzle','Sương mù / mưa nhẹ', '13-18C', '2-8mm', 'medium', 'hybrid'),
    ('heavy_rain',  'Mưa rào / ẩm ướt', '14-19C', '>8mm',   'high',   'indoor')
ON CONFLICT (weather_code) DO UPDATE SET
    condition_label     = EXCLUDED.condition_label,
    temp_band           = EXCLUDED.temp_band,
    rain_band           = EXCLUDED.rain_band,
    outdoor_risk_level  = EXCLUDED.outdoor_risk_level,
    recommended_setting = EXCLUDED.recommended_setting;

INSERT INTO dw.dss_model_weights (
    profile_name, w1_seasonal, w2_momentary, w3_sentiment, w4_weather
) VALUES
    ('balanced', 0.2500, 0.3000, 0.2500, 0.2000),
    ('viral',    0.1500, 0.4500, 0.2500, 0.1500),
    ('safe',     0.3000, 0.1500, 0.2000, 0.3500)
ON CONFLICT (profile_name) DO NOTHING;

INSERT INTO dw.dss_events (
    event_code, event_name, start_date, end_date, boost, theme_code, is_enabled
) VALUES
    ('ev_daquy',    'Hoa Dã Quỳ & Cỏ Hồng', '2026-11-01', '2026-11-22', 0.1800, 'flower_checkin', TRUE),
    ('ev_festival', 'Festival Hoa & Noel',  '2026-12-15', '2027-01-01', 0.2200, 'cloud_glamping', TRUE),
    ('ev_cherry',   'Mai Anh Đào',          '2027-01-08', '2027-02-01', 0.2000, 'flower_checkin', TRUE)
ON CONFLICT (event_code) DO NOTHING;
