-- Tabla de regalos
create table if not exists public.regalos (
  id uuid primary key default gen_random_uuid(),
  titulo text not null check (char_length(titulo) <= 120),
  nota text check (char_length(nota) <= 300),
  enlace text,
  para text not null check (para in ('Damaris','Camilo')),
  comprado boolean not null default false,
  creado_por text default (auth.jwt() ->> 'email'),
  created_at timestamptz not null default now()
);

-- Solo estos dos correos
create or replace function public.es_permitido() returns boolean
language sql stable as $$
  select lower(coalesce(auth.jwt() ->> 'email','')) in
    ('diazparedesdamaris@gmail.com','camilo2005ps4@gmail.com');
$$;

alter table public.regalos enable row level security;
drop policy if exists "ver" on public.regalos;
drop policy if exists "crear" on public.regalos;
drop policy if exists "editar" on public.regalos;
drop policy if exists "borrar" on public.regalos;
create policy "ver"    on public.regalos for select to authenticated using (public.es_permitido());
create policy "crear"  on public.regalos for insert to authenticated with check (public.es_permitido());
create policy "editar" on public.regalos for update to authenticated using (public.es_permitido()) with check (public.es_permitido());
create policy "borrar" on public.regalos for delete to authenticated using (public.es_permitido());
revoke all on public.regalos from anon;

-- Impedir que cualquier otro correo cree cuenta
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
