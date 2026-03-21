===============================
-------Показатели игры 1-------
===============================

---Количество пользователей в игре
Select count(*)
from skygame.users

---Количество игровых сессий и количество игровых сессий дольше 5 минут
Select    count (*) as all_session
        , sum (case when end_session - start_session > '5 minute' then 1 else 0 end) as session_more_5min
from skygame.game_sessions


----Первая и последняя дата регистрации
Select    min (reg_date) as min_reg
        , max (reg_date) as max_reg
from skygame.users


-----Динамика регистраций
Select  date_trunc ('month', reg_date) as mm
      , count (id_user) as cnt_reg
from skygame.users
group by mm
order by mm

-----Динамика сессий по месяцам
Select    date_trunc ('month', start_session) as mm
        , count (*) as all_session -----количество игровых сессий,
        , sum (case when end_session - start_session > '5 minute' then 1 else 0 end) as session_more_5min -----количества сессий дольше 5 минут,
        , sum (case when end_session - start_session > '5 minute' then 1.0 else .00 end)/count (*) as share_sessions ---- доли сессий дольше 5 минут среди всех сессий
from skygame.game_sessions
group by mm


===============================
-------Показатели игры 2-------
===============================

----Динамика средней длительности одной игровой сессии по месяцам
--- В дальнейшем анализе отсеиваем все сессии меньше 5 минут
Select    date_trunc ('month', start_session) as mm
        , avg (end_session - start_session) as avg_session
from skygame.game_sessions
where end_session - start_session > '5 minute'
group by mm
order by mm


----Динамика доли «длинных» сессий (> 1 часа) среди всех сессий
Select    date_trunc ('month', start_session) as mm
        , sum (case when end_session - start_session > '1 hour' then 1.0 else 0.0 end)/count (*) as share_sessions
from skygame.game_sessions
where end_session - start_session > '5 minute'
group by mm
order by mm


----Какой месяц показал наибольшее количество зарегистрированных пользователей?
Select  date_trunc ('month', reg_date) as mm
      , count (id_user) as cnt_reg
from skygame.users
group by mm
order by cnt_reg desc



----Общее количество разосланных приглашений | Количество пользователей, которые рассылали приглашения | Доля пользователей установивших игру
Select    count (*) as all_user
        , count (distinct id_user) as cnt_user
	, sum (ref_reg)/count (*) as share_reg
from skygame.referral


=====================================
---------Технические проблемы--------
=====================================

-----Количество и доля записей без времени окончания сессии
select    sum (case when end_session is null then 1 else 0 end) as cnt_null_session
        , sum (case when end_session is null then 1.0 else 0.0 end)/count (*) as shere_null_session
from skygame.game_sessions a
    join skygame.users b
        on a.id_user = b.id_user

-----Доля и количество проблемных записей для каждого типа устройства
select    b.dev_type
        , sum (case when end_session is null then 1 else 0 end) as cnt_null_session
        , sum (case when end_session is null then 1.0 else 0.0 end)/count (*) as shere_null_session
from skygame.game_sessions a
    join skygame.users b
        on a.id_user = b.id_user
group by b.dev_type

-----Процент проблемных записей для каждого устройства от общего числа проблем.
select    b.dev_type
        , sum (case when end_session is null then 1.0 else 0.0 end)/count (*)*100 as procent_null_session
from skygame.game_sessions a
    join skygame.users b
        on a.id_user = b.id_user
group by b.dev_type


===========================================
--------Маркетинговая активность игры------
===========================================

----В марте 2023 года маркетинг провёл акцию: чем чаще игрок заходил в игру, тем больше получал бесплатных кристаллов. Акция шла первые 3 недели марта.
---Эффект этой акции в метриках
---DAU (количество уникальных пользователей за день)
Select     date_trunc ('day', start_session) as date
       	 , count (distinct id_user) as DAU
from skygame.game_sessions
group by day
order by day

----WAU (количество уникальных пользователей за неделю)
Select    extract ('week' from start_session) as week
, count (distinct id_user) as WAU
from skygame.game_sessions
group by week
order by week

----MAU (количество уникальных пользователей за месяц)
Select      date_trunc ('month', start_session) as month
 , count (distinct id_user) as MAU
from skygame.game_sessions
group by month
order by month


==================================
-------Финансовые показатели------
==================================

----Динамика выручки в разрезе по типам продукта
select    type
        , date_trunc ('month', dtime_pay) as mm
        , sum (a.cnt_buy*b.price) as rev
from skygame.monetary a
    join skygame.log_prices b
        on a.id_item_buy = b.id_item
        and dtime_pay between valid_from and coalesce (valid_to, to_date ('01-01-3000','DD-MM-YYYY'))
    join skygame.item_list c
        on a.id_item_buy = c.id_item
group by type
        , mm
order by mm


----Динамика среднего количества приобретаемых кристалов на одну покупку и выручки от кристалов
select    date_trunc ('month', dtime_pay) as mm
        , avg (cnt_buy) as avg_cnt_buy
        , sum (a.cnt_buy*b.price) as rev
       -- , coalesce (valid_to, to_date ('01-01-3000','DD-MM-YYYY')) as valid_to_fild
from skygame.monetary a
    left join skygame.log_prices b
        on a.id_item_buy = b.id_item
        and dtime_pay between valid_from and coalesce (valid_to, to_date ('01-01-3000','DD-MM-YYYY'))
    join skygame.item_list c
        on a.id_item_buy = c.id_item
where name_item = 'Crystal'
group by  mm
order by mm


----Когортный анализ
select    *
        , extract ('day' from to_date ('28-04-2023','DD-MM-YYYY') - mm)/30 as inter
        , avg_rev/extract ('day' from to_date ('28-04-2023','DD-MM-YYYY') - mm)/30 as rev_cor
from (select  
                  date_trunc ('month', reg_date) as mm
                , count (distinct a.id_user) as cnt_users
                , sum (a.cnt_buy*b.price) as rev
                , sum (a.cnt_buy*b.price)/count (distinct a.id_user) as avg_rev
        from skygame.monetary a
             join skygame.log_prices b
                on a.id_item_buy = b.id_item
                and dtime_pay between valid_from and coalesce (valid_to, to_date ('01-01-3000','DD-MM-YYYY'))
              join skygame.users t 
               on a.id_user = t.id_user
        where reg_date < (select max (dtime_pay)  as max_pay
                            from skygame.monetary) - interval '1 month'
        group by mm) r


=============================
------Монетарные расчеты-----
=============================

----Гипотеза: в ноябре и декабре 2022 года из-за более дорогой и таргетированной рекламы приобрели более «лояльных» игроков, которые больше времени посвящают нашей игре
select case when date_trunc ('month', reg_date) in ('2022-11-01','2022-12-01')  then '11-12.2022' else 'everything else' end as cogor
        , count(distinct a.id_user) as cnt_user
        , avg (end_session - start_session) as avg_time_session
    from skygame.users a
        join (select *
                    , end_session - start_session as time_session
            from skygame.game_sessions b
            where end_session - start_session > '5 minute'
            ) b
            on a.id_user = b.id_user
group by cogor


-----Рассчитан K-factor | рассчитано сколько пользователей нам принесет одна будущая среднестатистическая когорта в результате
with k_factor as
(select cnt_ref_1user*chance_reg as k_factor
from (select count (*)/ count (distinct a.id_user)::float as cnt_ref_1user
, sum (ref_reg)/count (*) as chance_reg
from skygame.referral a
join skygame.users b
on a.id_user = b.id_user
)t
),

cogorta as
(select date_trunc ('month', reg_date) as mm
, count (distinct id_user) as cnt_user
from skygame.users
group by mm
)
select avg (c.cnt_user) as avg_user
, avg (c.cnt_user)*k.k_factor as future_user
from cogorta c
cross join k_factor k
group by k.k_factor


===================================
--------Лояльные пользователи------
===================================

-----Динамика LMAU по критерию crit_invite 
with crit_invite as 
(
select    id_user
from skygame.referral
group by id_user
having count(*) >= 3
  and sum(ref_reg) >= 1
)

select    count(distinct id_user) as cnt_user
        , date_trunc('month', start_session) as mm
from skygame.game_sessions
where id_user in (select * from crit_invite)
group by mm


-----Динамика LMAU по критерию crit_1000
with crit_1000 as 
(select id_user
from skygame.monetary a
 left join skygame.log_prices b
        on a.id_item_buy = b.id_item
        and dtime_pay between valid_from and coalesce (valid_to, to_date ('01-01-3000','DD-MM-YYYY'))
group by id_user
having sum (a.cnt_buy*b.price) >= 1000)


select    count(distinct id_user) as cnt_user
        , date_trunc('month', start_session) as mm
from skygame.game_sessions
where id_user in (select * from crit_1000)
group by mm


-----Динамика LMAU по критерию crit_invite AND crit_1000 
with crit_invite as 
(
select    id_user
from skygame.referral
group by id_user
having count(*) >= 3
  and sum(ref_reg) >= 1
),

crit_1000 as 
(select id_user
from skygame.monetary a
 left join skygame.log_prices b
        on a.id_item_buy = b.id_item
        and dtime_pay between valid_from and coalesce (valid_to, to_date ('01-01-3000','DD-MM-YYYY'))
group by id_user
having sum (a.cnt_buy*b.price) >= 1000)


select    count(distinct id_user) as cnt_user
        , date_trunc('month', start_session) as mm
from skygame.game_sessions
where id_user in (select * from crit_invite)
    and id_user in (select * from crit_1000)
group by mm


-----Динамика LMAU по критерию crit_invite OR crit_1000
with crit_invite as 
(
select    id_user
from skygame.referral
group by id_user
having count(*) >= 3
  and sum(ref_reg) >= 1
),

crit_1000 as 
(select id_user
from skygame.monetary a
 left join skygame.log_prices b
        on a.id_item_buy = b.id_item
        and dtime_pay between valid_from and coalesce (valid_to, to_date ('01-01-3000','DD-MM-YYYY'))
group by id_user
having sum (a.cnt_buy*b.price) >= 1000)


select    count(distinct id_user) as cnt_user
        , date_trunc('month', start_session) as mm
from skygame.game_sessions
where id_user in (select * from crit_invite)
    or id_user in (select * from crit_1000)
group by mm









