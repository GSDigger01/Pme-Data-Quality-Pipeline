{% macro audit_columns() %}
    CURRENT_TIMESTAMP AS loaded_at,
    CURRENT_TIMESTAMP AS updated_at
{% endmacro %}
