
-- ------------------------------------------------------------------ informe
select case when ok then 'ok    ' else 'FALLA ' end || ' · ' || prueba as prueba,
       case when ok then '' else 'esperaba [' || esperado || '] y obtuvo [' || obtenido || ']' end as detalle
  from resultados order by n;

select count(*) filter (where ok) || ' de ' || count(*) || ' pruebas pasan' as resumen from resultados;

-- ------------------------------------------------------------------ limpieza
-- La base queda vacía y lista para la migración de datos reales.
-- El orden importa: borrar documentos deja su propia huella en la bitácora.
delete from hilos.docs;
delete from hilos.bitacora;
delete from hilos.personas;
delete from hilos.puestos;

do $$
declare fallas int;
begin
  select count(*) into fallas from resultados where not ok;
  if fallas > 0 then
    raise exception 'Hay % prueba(s) de permisos en rojo. No se continúa.', fallas;
  end if;
  raise notice 'Verificación completa: todas las pruebas pasan y la base quedó vacía.';
end $$;
