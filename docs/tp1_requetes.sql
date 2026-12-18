-- =====================================================================
-- TP 1 · Requêtes (DuckDB, schéma raw). Chaque requête est suivie de son résultat.
-- Légende : [OBTENU] = résultat de ton exécution ; [À COMPLÉTER] = lance la requête et colle le résultat.
-- =====================================================================

-- ÉTAPE 1 · Liste des tables
select table_name from information_schema.tables where table_schema = 'raw';
-- [OBTENU]
-- table_name
-- category_translation
-- customers
-- geolocation
-- orders
-- order_items
--order_payments
--order_reviews
--products
--sellers

-- ÉTAPE 1 · Inventaire : lignes vs clés distinctes (si égaux, la clé est unique)
select 'orders' as tbl, 'order_id' as cle, count(*) as lignes, count(distinct order_id) as cles_distinctes from raw.orders
union all select 'customers', 'customer_id', count(*), count(distinct customer_id) from raw.customers
union all select 'order_items', 'order_id + order_item_id', count(*), count(distinct (order_id, order_item_id)) from raw.order_items
union all select 'order_payments', 'order_id + payment_sequential', count(*), count(distinct (order_id, payment_sequential)) from raw.order_payments
union all select 'order_reviews', 'review_id', count(*), count(distinct review_id) from raw.order_reviews
union all select 'order_reviews', 'review_id + order_id', count(*), count(distinct (review_id, order_id)) from raw.order_reviews
union all select 'products', 'product_id', count(*), count(distinct product_id) from raw.products
union all select 'sellers', 'seller_id', count(*), count(distinct seller_id) from raw.sellers
union all select 'category_translation', 'product_category_name', count(*), count(distinct product_category_name) from raw.category_translation
union all select 'geolocation', 'zip_code_prefix', count(*), count(distinct geolocation_zip_code_prefix) from raw.geolocation
union all select 'geolocation', 'zip + lat + lng', count(*), count(distinct (geolocation_zip_code_prefix, geolocation_lat, geolocation_lng)) from raw.geolocation
order by 1, 2;
-- [OBTENU]
-- category_translation  product_category_name      71       71
-- customers             customer_id               99441    99441
-- geolocation           zip + lat + lng           1000163  720154
-- geolocation           zip_code_prefix           1000163  19015
-- order_items           order_id + order_item_id  112650   112650
-- order_payments        order_id + payment_sequential 103886 103886
-- order_reviews         review_id                 99224    98410   <- pas unique
-- order_reviews         review_id + order_id      99224    99224
-- orders                order_id                  99441    99441
-- products              product_id                32951    32951
-- sellers               seller_id                 3095     3095

-- ÉTAPE 2 · Piège A : review_id n'est pas unique (touche « note par vendeur »)
select count(*) as avis, count(distinct review_id) as review_id_distincts,
       count(*) - count(distinct review_id) as lignes_en_trop
from raw.order_reviews;
-- [OBTENU via l'inventaire] 99224 avis, 98410 review_id distincts, 814 lignes en trop
-- (le cours indique 789 review_id concernés par des doublons)

-- ÉTAPE 2 · Piège C : catégories vides ou absentes de la traduction (touche « CA par catégorie »)
select
  count(*) filter (where p.product_category_name is null) as produits_sans_categorie,
  count(distinct p.product_category_name) filter (
    where p.product_category_name is not null and t.product_category_name is null) as categories_non_traduites
from raw.products p
left join raw.category_translation t using (product_category_name);

-- [OBTENU] 610 produits sans catégorie, 2 catégories non traduites

-- ÉTAPE 2 · Piège D : dates de livraison vides (touche « délai par État »)
select order_status, count(*) as commandes,
       count(*) filter (where order_delivered_customer_date is null) as sans_date_livraison
from raw.orders group by 1 order by 2 desc;
-- [OBTENU]
-- delivered 96478 8 | shipped 1107 1107 | canceled 625 619 | unavailable 609 609
-- invoiced 314 314 | processing 301 301 | created 5 5 | approved 2 2

-- ÉTAPE 2 · Piège D (suite) : les 8 commandes « delivered » sans date de livraison
select order_id, order_status, order_purchase_timestamp,
       order_delivered_carrier_date, order_delivered_customer_date
from raw.orders
where order_status = 'delivered' and order_delivered_customer_date is null;
-- [OBTENU]
-- order_id	order_status	order_purchase_timestamp	order_delivered_carrier_date	order_delivered_customer_date
-- 2d1e2d5bf4dc7227b3bfebb81328c15f	delivered	2017-11-28 17:44:07	2017-11-30 18:12:23	
-- f5dd62b788049ad9fc0526e3ad11a097	delivered	2018-06-20 06:58:43	2018-06-25 08:05:00	
-- 2ebdfc4f15f23b91474edf87475f108e	delivered	2018-07-01 17:05:11	2018-07-03 13:57:00	
-- e69f75a717d64fc5ecdfae42b2e8e086	delivered	2018-07-01 22:05:55	2018-07-03 13:57:00	
-- 0d3268bad9b086af767785e3f0fc0133	delivered	2018-07-01 21:14:02	2018-07-０３ ０９:２８:００
--2d858f451373b04fb5c984a1cc2defaf	delivered	2017-05-25 23:22:43		
--ab7c89dc1bf4a1ead9d6ec1ec8968a84	delivered	2018-06-08 12:09:39	2018-06-12 14:10:00	
--20edc82cf5400ce95e1afacc25798b31	delivered	2018-06-27 16:09:12	2018-07-03 19:26:00	

-- ÉTAPE 3 · V1 : commandes à plusieurs catégories (justifie le grain « article » pour le CA)
select count(*) as commandes_multi_categories from (
  select i.order_id from raw.order_items i join raw.products p using (product_id)
  group by 1 having count(distinct p.product_category_name) > 1);
--[OBTENU] 
--commandes_multi_categories
--727

-- ÉTAPE 3 · V2 : commandes à plusieurs vendeurs (impact sur la note par vendeur)
select count(*) as commandes_multi_vendeurs from (
  select order_id from raw.order_items group by 1 having count(distinct seller_id) > 1);
-- [OBTENU]
--commandes_multi_vendeurs
--1278


-- ÉTAPE 3 · V3 : commandes à plusieurs avis
select count(*) as commandes_multi_avis from (
  select order_id from raw.order_reviews group by 1 having count(*) > 1);
-- [OBTENU]
--commandes_multi_avis
--547


-- ÉTAPE 3 · V4 : clients uniques présents dans plusieurs États (le « client qui déménage »)
select count(*) as clients_multi_etats from (
  select customer_unique_id from raw.customers group by 1 having count(distinct customer_state) > 1);
-- [OBTENU]
--clients_multi_etats
--39


-- ÉTAPE 3 · V5 : fan-out de la note (jointure naïve avis x articles vs bon grain)
select
  (select round(avg(r.review_score), 3) from raw.order_items i join raw.order_reviews r using (order_id)) as moyenne_avec_fanout,
  (select round(avg(review_score), 3) from raw.order_reviews) as moyenne_au_grain_avis;
-- [OBTENU]
--moyenne_avec_fanout	moyenne_au_grain_avis
--4.032	4.086

-- ÉTAPE 3 · RÉPONSE Q1 : CA par catégorie et par mois (grain article, commandes livrées)
select date_trunc('month', o.order_purchase_timestamp)::date as mois,
       coalesce(t.product_category_name_english, p.product_category_name, 'inconnue') as categorie,
       round(sum(i.price), 2) as ca
from raw.order_items i
join raw.orders o using (order_id)
left join raw.products p using (product_id)
left join raw.category_translation t on t.product_category_name = p.product_category_name
where o.order_status = 'delivered'
group by 1, 2
order by 1, ca desc;
-- [OBTENU]
--2016-09-01	health_beauty	134.97
--2016-10-01	furniture_decor	5690.52
--2016-10-01	perfumery	4829.1


-- ÉTAPE 3 · RÉPONSE Q2 : délai de livraison par État du client (grain commande)
select c.customer_state,
       round(avg(date_diff('day', o.order_purchase_timestamp, o.order_delivered_customer_date)), 1) as delai_moyen_jours,
       count(*) as commandes
from raw.orders o
join raw.customers c using (customer_id)
where o.order_status = 'delivered' and o.order_delivered_customer_date is not null
group by 1
order by 2 desc;
-- [OBTENU]
--customer_state	delai_moyen_jours	commandes
--RR	29.3	41
--AP	27.2	67
--AM	26.4	145
--AL	24.5	397
--PA	23.7	946
--MA	21.5	717
--SE	21.5	335
--CE	21.2	1279
--AC	21.0	80
--PB	20.4	517
--PI	19.4	476
--RO	19.3	243
--BA	19.3	3256
--RN	19.2	474
--PE	18.4	1593
--MT	18.0	886
--TO	17.6	274
--ES	15.7	1995
--GO	15.5	1957
--MS	15.5	701
--RJ	15.2	12350
--RS	15.2	5344
--SC	14.9	3546
--DF	12.9	2080
--MG	11.9	11354
--PR	11.9	4923
--SP	8.7	40494

-- ÉTAPE 3 · RÉPONSE Q3 : note moyenne par vendeur (grain avis x vendeur de la commande)
select v.seller_id, round(avg(r.review_score), 2) as note_moyenne, count(*) as nb_avis
from raw.order_reviews r
join (select distinct order_id, seller_id from raw.order_items) v using (order_id)
group by 1
order by nb_avis desc;
-- [OBTENU]
--seller_id	note_moyenne	nb_avis
--6560211a19b47992c3666cc44a7e94c0	3.94	1844
--4a3ca9315b744ce9f8e9374361493884	3.83	1801
--cc419e0650a3c5ba77189a1882b7556a	4.08	1740
--1f50f920176fa81dab994f9023523100	4.13	1404
--da8622b14eb17ae2831f4ac5b9dab84a	4.18	1325
--955fee9216a65b617aa5c0531780ce60	4.16	1279
--7a67c85e85bb2ce8582c35f2203ad736	4.24	1155