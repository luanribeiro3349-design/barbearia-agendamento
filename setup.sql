-- Execute uma vez no Editor SQL do novo projeto.
create table if not exists public.agendamentos (
 id uuid primary key default gen_random_uuid(),
 nome text not null check(char_length(trim(nome)) between 2 and 100),
 telefone text not null check(char_length(trim(telefone)) between 8 and 25),
 servico text not null,
 data date not null,
 horario time not null,
 criado_em timestamptz not null default now(),
 constraint agendamentos_data_horario_unico unique(data,horario)
);
alter table public.agendamentos enable row level security;
revoke all on public.agendamentos from anon,authenticated;
create or replace function public.horarios_ocupados(p_data date)
returns text[] language sql security definer set search_path=public as $$
 select coalesce(array_agg(to_char(horario,'HH24:MI') order by horario),array[]::text[])
 from public.agendamentos where data=p_data;
$$;
create or replace function public.reservar_horario(p_nome text,p_telefone text,p_servico text,p_data date,p_horario text)
returns uuid language plpgsql security definer set search_path=public as $$
declare novo_id uuid; hora_escolhida time;
begin
 if length(trim(coalesce(p_nome,'')))<2 then raise exception 'NOME_INVALIDO'; end if;
 if length(trim(coalesce(p_telefone,'')))<8 then raise exception 'TELEFONE_INVALIDO'; end if;
 if length(trim(coalesce(p_servico,'')))<2 then raise exception 'SERVICO_INVALIDO'; end if;
 hora_escolhida:=p_horario::time;
 if p_data<current_date then raise exception 'DATA_INVALIDA'; end if;
 if hora_escolhida not in(time '09:00',time '09:30',time '10:00',time '10:30',time '11:00',time '11:30',time '13:00',time '13:30',time '14:00',time '14:30',time '15:00',time '15:30',time '16:00',time '16:30',time '17:00',time '17:30') then raise exception 'HORARIO_INVALIDO'; end if;
 insert into public.agendamentos(nome,telefone,servico,data,horario) values(trim(p_nome),trim(p_telefone),trim(p_servico),p_data,hora_escolhida) returning id into novo_id;
 return novo_id;
exception when unique_violation then raise exception 'HORARIO_OCUPADO';
end;$$;
grant execute on function public.horarios_ocupados(date) to anon,authenticated;
grant execute on function public.reservar_horario(text,text,text,date,text) to anon,authenticated;
