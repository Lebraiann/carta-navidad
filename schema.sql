-- ===== Carta de Navidad: dos cartas, una de cada persona para la otra =====
drop table if exists public.marcas;
drop table if exists public.regalos;
drop table if exists public.cartas;

create or replace function public.es_permitido() returns boolean
language sql stable as $$
  select lower(coalesce(auth.jwt() ->> 'email','')) in
    ('diazparedesdamaris@gmail.com','camilo2005ps4@gmail.com');
$$;

create or replace function public.mi_correo() returns text
language sql stable as $$ select lower(coalesce(auth.jwt() ->> 'email','')); $$;

-- La carta de cada persona (mensaje y firma)
create table public.cartas (
  autor text primary key default public.mi_correo(),
  firma text check (char_length(firma) <= 40),
  mensaje text check (char_length(mensaje) <= 4000),
  updated_at timestamptz not null default now()
);

-- Los deseos que cada persona pone en su carta
create table public.regalos (
  id uuid primary key default gen_random_uuid(),
  autor text not null default public.mi_correo(),
  titulo text not null check (char_length(titulo) <= 120),
  nota text check (char_length(nota) <= 300),
  enlace text,
  created_at timestamptz not null default now()
);

-- Marcas privadas: quien lee la carta marca "ya lo tengo" y el autor NO lo ve
create table public.marcas (
  regalo_id uuid references public.regalos(id) on delete cascade,
  marcador text not null default public.mi_correo(),
  primary key (regalo_id, marcador)
);

alter table public.cartas  enable row level security;
alter table public.regalos enable row level security;
alter table public.marcas  enable row level security;

-- Ambos pueden LEER las dos cartas; cada quien solo ESCRIBE la suya
create policy "leer cartas"    on public.cartas for select to authenticated using (public.es_permitido());
create policy "crear mi carta" on public.cartas for insert to authenticated with check (public.es_permitido() and autor = public.mi_correo());
create policy "editar mi carta" on public.cartas for update to authenticated using (autor = public.mi_correo()) with check (autor = public.mi_correo());

create policy "leer regalos"   on public.regalos for select to authenticated using (public.es_permitido());
create policy "crear mis regalos" on public.regalos for insert to authenticated with check (public.es_permitido() and autor = public.mi_correo());
create policy "editar mis regalos" on public.regalos for update to authenticated using (autor = public.mi_correo()) with check (autor = public.mi_correo());
create policy "borrar mis regalos" on public.regalos for delete to authenticated using (autor = public.mi_correo());

create policy "mis marcas ver"    on public.marcas for select to authenticated using (marcador = public.mi_correo());
create policy "mis marcas crear"  on public.marcas for insert to authenticated with check (public.es_permitido() and marcador = public.mi_correo());
create policy "mis marcas borrar" on public.marcas for delete to authenticated using (marcador = public.mi_correo());

revoke all on public.cartas, public.regalos, public.marcas from anon;
grant select, insert, update, delete on public.cartas, public.regalos, public.marcas to authenticated;

-- Solo esos dos correos pueden crear cuenta
create or replace function public.solo_dos_correos() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if lower(new.email) not in ('diazparedesdamaris@gmail.com','camilo2005ps4@gmail.com') then
    raise exception 'Correo no autorizado';
  end if;
  return new;
end; $$;
drop trigger if exists solo_dos_correos on auth.users;
create trigger solo_dos_correos before insert on auth.users
  for each row execute function public.solo_dos_correos();
