-- Revertir el sistema de usuarios/roles: volver a acceso abierto
-- (cualquiera con el link + anon key puede ver y editar todo).
-- Ejecutar UNA VEZ en el SQL Editor.

drop policy if exists "misioneros_por_barrio" on misioneros;
drop policy if exists "metas_por_barrio" on metas;
drop policy if exists "reuniones_por_barrio" on reuniones;
drop policy if exists "reportes_mensuales_por_barrio" on reportes_mensuales;
drop policy if exists "progreso_meses_por_barrio" on progreso_meses;
drop policy if exists "padrinos_autenticados" on padrinos;
drop policy if exists "curriculo_meses_autenticados" on curriculo_meses;

create policy "padrinos_all" on padrinos for all using (true) with check (true);
create policy "misioneros_all" on misioneros for all using (true) with check (true);
create policy "curriculo_meses_read" on curriculo_meses for select using (true);
create policy "progreso_meses_all" on progreso_meses for all using (true) with check (true);
create policy "metas_all" on metas for all using (true) with check (true);
create policy "reuniones_all" on reuniones for all using (true) with check (true);
create policy "reportes_mensuales_all" on reportes_mensuales for all using (true) with check (true);

-- Ya no se usa la tabla de perfiles/roles.
drop table if exists perfiles;
