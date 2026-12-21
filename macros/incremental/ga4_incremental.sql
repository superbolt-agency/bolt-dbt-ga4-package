{#- Incremental GA4 models (2026-12-21). The GA4 loader replaces the last 7 days of ga4_raw on every load, so each
    run rebuilds the last var('ga4_incremental_days') days (14: twice the reload window) and the reporting periods
    that contain them. Older rows only change on a backfill: the weekly --full-refresh rotation rebuilds everything. -#}

{%- macro ga4_incremental_days() -%}{{ var('ga4_incremental_days', 14) }}{%- endmacro -%}

{#- staging and base models: delete+insert on date, so every day in the window is replaced whole -#}
{%- macro ga4_incremental_filter(date_col='date') -%}
{%- if is_incremental() %}
    WHERE {{ date_col }} >= current_date - {{ ga4_incremental_days() }}
{%- endif -%}
{%- endmacro -%}

{#- reporting models: recompute every period (week, month, quarter, year) that holds a day in the window -#}
{%- macro ga4_incremental_period_filter(date_granularity, relation) -%}
{%- if is_incremental() %}
    WHERE {{ date_granularity }} >= (SELECT MIN({{ date_granularity }}) FROM {{ relation }}
                                     WHERE date >= current_date - {{ ga4_incremental_days() }})
{%- endif -%}
{%- endmacro -%}
