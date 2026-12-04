-- A passing test returns zero rows.
select order_id, sales_amount
from {{ ref('fct_orders') }}
where sales_amount < 0
   or quantity <= 0
   or unit_price < 0
