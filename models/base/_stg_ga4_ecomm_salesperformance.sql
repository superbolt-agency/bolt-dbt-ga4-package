{{ config(materialized='incremental', incremental_strategy='delete+insert', unique_key=['date', 'profile'], on_schema_change='sync_all_columns') }}


{%- set schema_name, table_name = 'ga4_raw', 'ecomm_salesperformance' -%}   

{%- set exclude_fields = [
   "_fivetran_id"
]
-%}

{%- set fields = adapter.get_columns_in_relation(source(schema_name, table_name))
                    |map(attribute="name")
                    |reject("in",exclude_fields)
                    |list
                    -%}  

WITH staging AS 
    (SELECT date, 
            SPLIT_PART(property,'/',2) as profile, 
            first_user_source_medium as source_medium, 
            first_user_campaign_name as campaign_name,
            first_user_campaign_id as campaign_id, 
            transaction_id,
            ecommerce_purchases as transactions,
            total_revenue as transaction_revenue
    
     FROM {{ source(schema_name, table_name) }}
    {{ ga4_incremental_filter() }}
        
        
    )

SELECT *,
    profile||'_'||transaction_id as unique_key
FROM staging
