# Data dictionary of the table sales

| column | type | meaning |
|---|---|---|
| order_id | text | The order the line belongs to, for example M505-1041. One order has one to six lines. |
| order_date | date | The day the order was placed: 1 September to 21 November 2026. |
| customer_name | text | The customer's name, one spelling per customer (154 customers). |
| customer_email | text | The customer's e-mail address; it identifies the customer. |
| city | text | The customer's city: Madrid and seven towns of the Madrid region. |
| referred_by | text | The customer who recommended the shop; empty for customers nobody referred. |
| product | text | The product sold on this line (35 products). |
| category | text | Bakery, Crafts, Dairy and eggs, Drinks, Fruit and vegetables, Pantry. |
| producer | text | The local producer of the product. |
| unit_price | numeric(8,2) | Price of one unit in euros: from 1.20 (lettuce) to 18.50 (esparto basket). |
| quantity | integer | Units sold on the line; NULL on 10 lines where the file had no value. |
| payment_method | text | card, Bizum, transfer or cash on delivery. |
| status | text | delivered, shipped, cancelled or returned. |

IT 505 · Class 6 · Cyber.SoHo — results from PostgreSQL 16.15 on the table sales (fictional data). Terms: https://cyber-soho.github.io/prevmon/00.01.%20cyber.soho%20-%20legal.html
