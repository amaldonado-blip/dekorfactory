-- Migracion: usuarios con rol y acceso por barrio
-- Ejecutar UNA VEZ en el SQL Editor de tu proyecto Supabase ya existente
-- (el que ya tiene las tablas de schema.sql corriendo).

create table if not exists perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nombre text,
  rol text not null default 'padrino' check (rol in ('estaca','obispo','padrino')),
  barrio text,
  creado_en timestamptz not null default now()
);

alter table perfiles enable row level security;

create policy "perfiles_propio_select" on perfiles for select using (auth.uid() = id);
create policy "perfiles_propio_insert" on perfiles for insert with check (auth.uid() = id);

-- Quitar las politicas abiertas anteriores
drop policy if exists "padrinos_all" on padrinos;
drop policy if exists "misioneros_all" on misioneros;
drop policy if exists "curriculo_meses_read" on curriculo_meses;
drop policy if exists "progreso_meses_all" on progreso_meses;
drop policy if exists "metas_all" on metas;
drop policy if exists "reuniones_all" on reuniones;
drop policy if exists "reportes_mensuales_all" on reportes_mensuales;

-- Politicas nuevas basadas en rol y barrio
create policy "padrinos_autenticados" on padrinos for all
  using (exists (select 1 from perfiles p where p.id = auth.uid()))
  with check (exists (select 1 from perfiles p where p.id = auth.uid()));

create policy "curriculo_meses_autenticados" on curriculo_meses for select
  using (exists (select 1 from perfiles p where p.id = auth.uid()));

create policy "misioneros_por_barrio" on misioneros for all
  using (exists (
    select 1 from perfiles p where p.id = auth.uid()
    and (p.rol = 'estaca' or p.barrio = misioneros.barrio)
  ))
  with check (exists (
    select 1 from perfiles p where p.id = auth.uid()
    and (p.rol = 'estaca' or p.barrio = misioneros.barrio)
  ));

create policy "metas_por_barrio" on metas for all
  using (exists (
    select 1 from misioneros m join perfiles p on p.id = auth.uid()
    where m.id = metas.misionero_id and (p.rol = 'estaca' or p.barrio = m.barrio)
  ))
  with check (exists (
    select 1 from misioneros m join perfiles p on p.id = auth.uid()
    where m.id = metas.misionero_id and (p.rol = 'estaca' or p.barrio = m.barrio)
  ));

create policy "reuniones_por_barrio" on reuniones for all
  using (exists (
    select 1 from misioneros m join perfiles p on p.id = auth.uid()
    where m.id = reuniones.misionero_id and (p.rol = 'estaca' or p.barrio = m.barrio)
  ))
  with check (exists (
    select 1 from misioneros m join perfiles p on p.id = auth.uid()
    where m.id = reuniones.misionero_id and (p.rol = 'estaca' or p.barrio = m.barrio)
  ));

create policy "reportes_mensuales_por_barrio" on reportes_mensuales for all
  using (exists (
    select 1 from misioneros m join perfiles p on p.id = auth.uid()
    where m.id = reportes_mensuales.misionero_id and (p.rol = 'estaca' or p.barrio = m.barrio)
  ))
  with check (exists (
    select 1 from misioneros m join perfiles p on p.id = auth.uid()
    where m.id = reportes_mensuales.misionero_id and (p.rol = 'estaca' or p.barrio = m.barrio)
  ));

create policy "progreso_meses_por_barrio" on progreso_meses for all
  using (exists (
    select 1 from misioneros m join perfiles p on p.id = auth.uid()
    where m.id = progreso_meses.misionero_id and (p.rol = 'estaca' or p.barrio = m.barrio)
  ))
  with check (exists (
    select 1 from misioneros m join perfiles p on p.id = auth.uid()
    where m.id = progreso_meses.misionero_id and (p.rol = 'estaca' or p.barrio = m.barrio)
  ));
