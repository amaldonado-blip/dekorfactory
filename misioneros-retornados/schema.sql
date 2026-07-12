-- CRM "Fortalecidos para el Futuro" - Programa de Mentoria para Misioneros Retornados
-- Ejecutar completo en el SQL Editor de un proyecto Supabase nuevo.

create extension if not exists pgcrypto;

create type area_tipo as enum ('espiritual','academico','profesional','personal');
create type estado_general as enum ('activo','pausado','graduado','inactivo');
create type meta_estado as enum ('pendiente','en_progreso','cumplida');
create type formato_reunion as enum ('presencial','virtual');

-- Padrinos / Mentores
create table padrinos (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  telefono text,
  email text,
  perfil text,
  activo boolean not null default true,
  creado_en timestamptz not null default now()
);

-- Misioneros retornados (mentoreados)
create table misioneros (
  id uuid primary key default gen_random_uuid(),
  nombre text not null,
  telefono text,
  email text,
  mision text,
  fecha_regreso date,
  fecha_nacimiento date,
  foto_url text,
  barrio text,
  estaca text,
  padrino_id uuid references padrinos(id) on delete set null,
  fecha_inicio_programa date not null default current_date,
  estado estado_general not null default 'activo',
  inscrito_instituto boolean not null default false,
  hoja_vida_lista boolean not null default false,
  empleo_conseguido boolean not null default false,
  tiene_llamamiento boolean not null default false,
  tiene_recomendacion_templo boolean not null default false,
  meta_instituto text,
  meta_estudio text,
  meta_trabajo text,
  meta_llamamiento text,
  meta_recomendacion text,
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);

-- Plantilla fija del curriculo de 12 meses (ver Plan de Mentoria)
create table curriculo_meses (
  mes int primary key check (mes between 1 and 12),
  titulo text not null,
  actividades text[] not null
);

insert into curriculo_meses (mes, titulo, actividades) values
(1,  'Adaptacion',            array['Conversacion sobre el regreso','Organizacion de rutina','Definir metas personales','Inscripcion en Instituto']),
(2,  'Educacion',              array['Explorar carreras o cursos','Buscar opciones de estudio','Crear plan academico']),
(3,  'Empleo',                 array['Crear hoja de vida','Tomarse foto profesional','Simulacion de entrevistas']),
(4,  'Finanzas Personales',    array['Presupuesto basico','Ahorro','Organizacion financiera']),
(5,  'Crecimiento Personal',   array['Lectura de libros','Habitos productivos','Manejo del tiempo']),
(6,  'Liderazgo',              array['Servicio','Comunicacion','Metas de liderazgo']),
(7,  'Relaciones y Familia',   array['Relaciones saludables','Comunicacion interpersonal','Proyecto de vida']),
(8,  'Desarrollo Profesional', array['Networking','LinkedIn','Marca personal']),
(9,  'Servicio y Proposito',   array['Proyecto de servicio','Participacion activa']),
(10, 'Metas de Largo Plazo',   array['Plan de 5 anos','Metas espirituales y economicas']),
(11, 'Evaluacion',             array['Revisar avances','Ajustar metas']),
(12, 'Graduacion',             array['Reconocimiento','Testimonios','Entrega de certificados']);

-- Progreso de cada misionero contra el curriculo mes a mes
create table progreso_meses (
  id uuid primary key default gen_random_uuid(),
  misionero_id uuid not null references misioneros(id) on delete cascade,
  mes int not null references curriculo_meses(mes),
  completado boolean not null default false,
  notas text,
  completado_en timestamptz,
  unique (misionero_id, mes)
);

-- Metas por area (Espiritual / Academico / Profesional / Personal)
create table metas (
  id uuid primary key default gen_random_uuid(),
  misionero_id uuid not null references misioneros(id) on delete cascade,
  area area_tipo not null,
  titulo text not null,
  descripcion text,
  fecha_objetivo date,
  estado meta_estado not null default 'pendiente',
  progreso int not null default 0 check (progreso between 0 and 100),
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);

-- Bitacora de reuniones individuales padrino-misionero
create table reuniones (
  id uuid primary key default gen_random_uuid(),
  misionero_id uuid not null references misioneros(id) on delete cascade,
  fecha date not null default current_date,
  formato formato_reunion not null default 'presencial',
  duracion_min int,
  temas text,
  creado_en timestamptz not null default now()
);

-- Reporte mensual que cada padrino entrega (seccion 12 del plan)
create table reportes_mensuales (
  id uuid primary key default gen_random_uuid(),
  misionero_id uuid not null references misioneros(id) on delete cascade,
  mes int not null,
  anio int not null,
  reuniones_realizadas int not null default 0,
  metas_alcanzadas text,
  desafios text,
  necesidades_especiales text,
  creado_en timestamptz not null default now(),
  unique (misionero_id, mes, anio)
);

create index on misioneros(padrino_id);
create index on progreso_meses(misionero_id);
create index on metas(misionero_id);
create index on reuniones(misionero_id);
create index on reportes_mensuales(misionero_id);

-- Perfiles de usuario: vincula cada cuenta de Supabase Auth con un rol y un barrio.
-- rol = 'estaca'  -> ve y edita todos los barrios.
-- rol = 'obispo'  -> ve y edita solo su barrio.
-- rol = 'padrino' -> ve y edita solo su barrio.
-- El rol/barrio de cada usuario lo asigna manualmente el administrador de la
-- estaca desde el Table Editor de Supabase (tabla "perfiles"), despues de que
-- la persona cree su cuenta desde la app.
create table perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nombre text,
  rol text not null default 'padrino' check (rol in ('estaca','obispo','padrino')),
  barrio text,
  creado_en timestamptz not null default now()
);

-- Row Level Security
alter table padrinos enable row level security;
alter table misioneros enable row level security;
alter table curriculo_meses enable row level security;
alter table progreso_meses enable row level security;
alter table metas enable row level security;
alter table reuniones enable row level security;
alter table reportes_mensuales enable row level security;
alter table perfiles enable row level security;

-- Cada usuario solo puede ver/editar su propio perfil (el rol/barrio lo cambia
-- el administrador directamente en el Table Editor, no desde la app).
create policy "perfiles_propio_select" on perfiles for select using (auth.uid() = id);
create policy "perfiles_propio_insert" on perfiles for insert with check (auth.uid() = id);

-- Cualquier usuario con perfil (estaca, obispo o padrino) puede ver/editar padrinos.
create policy "padrinos_autenticados" on padrinos for all
  using (exists (select 1 from perfiles p where p.id = auth.uid()))
  with check (exists (select 1 from perfiles p where p.id = auth.uid()));

-- El curriculo de 12 meses es de solo lectura para cualquier usuario con perfil.
create policy "curriculo_meses_autenticados" on curriculo_meses for select
  using (exists (select 1 from perfiles p where p.id = auth.uid()));

-- Misioneros: estaca ve todo, obispo/padrino solo su barrio.
create policy "misioneros_por_barrio" on misioneros for all
  using (exists (
    select 1 from perfiles p where p.id = auth.uid()
    and (p.rol = 'estaca' or p.barrio = misioneros.barrio)
  ))
  with check (exists (
    select 1 from perfiles p where p.id = auth.uid()
    and (p.rol = 'estaca' or p.barrio = misioneros.barrio)
  ));

-- Metas, reuniones, reportes y progreso: mismo alcance por barrio, via el misionero.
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
