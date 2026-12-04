{#- Delete+insert by (date, profile): each run replaces whole days per property, as the loader does in raw, so a row whose campaign or source changed (new composite key) does not leave its old row behind. -#}
{{ config( 
        materialized='incremental',
        unique_key=['date','profile']
) }}

{%- set schema_name, table_name = 'ga4_raw', 'pages' -%}

{%- set exclude_fields = [
   "_fivetran_id"
]
-%}

{%- set fields = adapter.get_columns_in_relation(source(schema_name, table_name))
                    |map(attribute="name")
                    |reject("in",exclude_fields)
                    -%}  

WITH raw_table AS 
    (SELECT 
        {%- for field in fields %}
        {{ get_googleanalytics_clean_field(table_name, field) }}
        {%- if not loop.last %},{%- endif %}
        {%- endfor %}
    FROM {{ source(schema_name, table_name) }}
    )

SELECT *,
    {{ get_date_parts('date') }},
    MAX(_fivetran_synced) over () as last_updated,
    date||'_'||profile||'_'||hostname||'_'||landing_page as unique_key
FROM raw_table
{% if is_incremental() -%}

  -- this filter will only be applied on an incremental run
where date >= (select max(date)-7 from {{ this }})

{% endif %}
