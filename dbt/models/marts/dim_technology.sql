-- Every technology REE reports, with the group and renewable flag used throughout.
--
-- Groups come from the technology_groups seed. A technology REE publishes before
-- the seed lists it is kept rather than dropped: it is grouped as other_renewable
-- or other_non_renewable according to REE's own label and flagged is_mapped = false,
-- and the staging relationships test warns about it until the seed is updated.
-- Totals still have to reconcile with REE's (assert_technologies_add_up_to_reported_total),
-- so a category split out of an existing one cannot be double-counted unnoticed.

with mapped as (
    select
        technology_id,
        technology          as technology_name,
        technology_group,
        is_renewable,
        true                as is_mapped
    from {{ ref('technology_groups') }}
    where technology_group <> 'total'
),

unmapped as (
    select distinct on (s.technology_id)
        s.technology_id,
        s.technology_name,
        case when s.renewable_class = 'Renovable' then 'other_renewable'
             else 'other_non_renewable' end   as technology_group,
        s.renewable_class = 'Renovable'       as is_renewable,
        false                                 as is_mapped
    from {{ ref('stg_ree__generation_daily') }} as s
    left join {{ ref('technology_groups') }} as g using (technology_id)
    where g.technology_id is null
      and not s.is_reported_total
    order by s.technology_id, s.generation_day desc   -- latest name REE used
)

select * from mapped
union all
select * from unmapped
