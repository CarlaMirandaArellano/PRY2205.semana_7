---- aa

-- calculo por bonificacion por ticket
-- calculo de antiguedad
-- calcular el sueldo + bonif

--- bb
-- usar sinonimos privados para las tables 
-- TRABAJADOR, BONO_ANTIGUEDAD, TICKETS_CONCIERTO
CREATE SYNONYM IF NOT EXISTS trabs FOR trabajador;

CREATE SYNONYM IF NOT EXISTS bant FOR bono_antiguedad;

CREATE SYNONYM IF NOT EXISTS tcon FOR tickets_concierto;

-- simular remuneraciones
-- determinar montos por concepto de tickets vendidos
-- comprarlo con bono de antiguedad

-- no ticket >> no info
-- ticket <= 50k >> 0
-- 50001 < ticket <= 100k >> 1.05 sobre ticket
-- 1000001 < ticket >> 1.07 sobre ticket

-- sim de ticket == sueldo base + bonif x ticket

-- sim por antiguedad // BONO_ANTIGUEDAD
-- sueldo base * bono en tabla
-- comparando cantidad de annos laborales de cada trabajador con los limites
-- calcular antiguedad con la formula de months between

-- reglas de filtro
-- todo los trabajadores 
-- tengan un descuento asociado a plan de salud de mas del 4%
-- tengan menos de 50 annos

-- usar formato figura 3
-- insertar en table DETALLE_BONIFICACIONES_TRABAJADOR
-- usar sequencia SEQ_DET_BONIF para id

-- considerar alias
-- respetar formatos fig 3
-- ordernar por monto desc y nombre completo asc
-- no usar with
INSERT INTO detalle_bonificaciones_trabajador as
    SELECT
        seq_det_bonif.NEXTVAL,
        to_char(t.numrut, '999g999g999', 'NLS_NUMERIC_CHARACTERS = '',.''')
        || '-'
        || t.dvrut                                                                AS "RUT",
        initcap(t.nombre
                || ' '
                || t.appaterno
                || ' '
                || t.apmaterno)                                                           AS "NOMBRE_TRABAJADOR",
        to_char(t.sueldo_base, 'l999g999g999', 'NLS_NUMERIC_CHARACTERS = '',.''') AS "SUELDO_BASE",
        nvl(
            to_char(tc.nro_ticket),
            'No hay info'
        )                                                                         AS "NUM_TICKET",
        initcap(t.direccion)                                                      AS "DIRECCION",
        isa.nombre_isapre                                                         AS "SISTEMA SALUD",
        to_char(
            nvl(tc.monto_ticket, 0),
            'l999g999g999',
            'NLS_NUMERIC_CHARACTERS = '',.'''
        )                                                                         AS "MONTO",
        to_char(
            CASE
                WHEN tc.monto_ticket IS NULL THEN
                    0
                WHEN tc.monto_ticket <= 50000 THEN
                    0
                WHEN
                    50001 < tc.monto_ticket
                    AND monto_ticket <= 100000
                THEN
                    (tc.monto_ticket * 0.05)
                WHEN 100001 < tc.monto_ticket THEN
                    (tc.monto_ticket * 0.07)
            END, 'l999g999g999', 'NLS_NUMERIC_CHARACTERS = '',.''')                      AS "BONIF_X_TICKET",
        to_char(
            CASE
                WHEN tc.monto_ticket IS NULL THEN
                    t.sueldo_base
                WHEN tc.monto_ticket <= 50000 THEN
                    t.sueldo_base
                WHEN
                    50001 < tc.monto_ticket
                    AND monto_ticket <= 100000
                THEN
                    ((tc.monto_ticket * 0.05) + t.sueldo_base)
                WHEN 100001 < tc.monto_ticket THEN
                    ((tc.monto_ticket * 0.07) + t.sueldo_base)
            END, 'l999g999g999', 'NLS_NUMERIC_CHARACTERS = '',.''')                      AS "SIMULACION_X_TICKET",
        to_char(
            round(t.sueldo_base * ban.porcentaje, 0),
            'l999g999g999',
            'NLS_NUMERIC_CHARACTERS = '',.'''
        )                                                                         AS "SIMULACION_ANTIGUEDAD"
    FROM
        trabs  t
        LEFT JOIN tcon   tc ON t.numrut = tc.numrut_t
        LEFT JOIN isapre isa ON t.cod_isapre = isa.cod_isapre
        JOIN bant   ban ON round((months_between(sysdate, t.fecing) / 12),
                               0) BETWEEN ban.limite_inferior AND ban.limite_superior
    WHERE
            isa.porc_descto_isapre > 4
        AND round((months_between(sysdate, t.fecnac) / 12),
                  0) < 50
    ORDER BY
        nvl(tc.monto_ticket, 0) DESC,
        ( t.nombre
          || ' '
          || t.appaterno
          || ' '
          || t.apmaterno ) ASC;
                   
                   
-- caso 2
-- realizar consulta compleja a partir de los datos de los trabajadores y sus niveles de estudio
-- calcular simulacion de aumento salarial considerando el porcentaje que se encuentra en la tabla de parametros BONO_ESCOLAR fig 4
-- generar vista V_ALIMENTOS_ESTUDIOS
-- rut
-- nombre y apellidos
-- nivel de educacion
-- porcentaje de bono asociado
-- simulacion de aumento incorporado
-- considerar formatos fig 5
-- considerar solo a los trabajadores que son CAJEROS
-- ademas incorporar en el listado a los que tienen 1 o 2 cargas familiares
-- para el calculo de la cantidad de cargas o hijos por trabajador subconsulta usando los datos de la tabla asig familiar
-- usa 2 sinonimos privados segun quieras
-- porcentaje bono estudio asc
-- nombre completo asc


-- fase 1
CREATE OR REPLACE VIEW v_aumentos_estudio AS
    SELECT
        to_char(t.numrut, '999g999g999', 'NLS_NUMERIC_CHARACTERS = '',.''')
        || '-'
        || t.dvrut                                                                                                  AS "RUT_TRABAJADOR"
        ,
        initcap(t.nombre
                || ' '
                || t.appaterno
                || ' '
                || t.apmaterno)                                                                                             AS "TRABAJADOR"
                ,
        besc.descrip,
        to_char(besc.porc_bono, '0000000')                                                                          AS "PCT_ESTUDIOS"
        ,
        t.sueldo_base                                                                                               AS "SUELDO_ACTUAL"
        ,
        t.sueldo_base * besc.porc_bono                                                                              AS "AUMENTO",
        to_char(t.sueldo_base +(t.sueldo_base * besc.porc_bono), 'l999g999g999', 'NLS_NUMERIC_CHARACTERS = '',.''') AS "SUELDO_AUMENTO"
    FROM
             trabs t
        INNER JOIN bono_escolar    besc ON t.id_escolaridad_t = besc.id_escolar
        INNER JOIN tipo_trabajador ttra ON t.id_categoria_t = ttra.id_categoria
    WHERE
        ttra.desc_categoria = 'CAJERO'
        OR t.numrut IN (
            SELECT
                asf.numrut_t
            FROM
                asignacion_familiar asf
            HAVING COUNT(asf.numrut_t) = 2
                   OR COUNT(asf.numrut_t) = 1
            GROUP BY
                asf.numrut_t
        )
    ORDER BY
        besc.porc_bono ASC,
        t.nombre
        || ' '
        || t.appaterno
        || ' '
        || t.apmaterno ASC;

SELECT
    *
FROM
    v_aumentos_estudio;

SELECT
    numrut,
    fecnac,
    t.nombre,
    appaterno,
    t.apmaterno
FROM
    trabajador t
--    JOIN isapre i ON ( i.cod_isapre = t.cod_isapre )
WHERE
    t.apmaterno = 'CASTILLO'
ORDER BY
    3;

SELECT
    numrut,
    fecnac,
    nombre,
    appaterno,
    apmaterno
FROM
    trabajador t
WHERE
    upper(t.apmaterno) = 'CASTILLO'
ORDER BY
    3;

DROP INDEX i_apellidos;
create index i_apellidos on trabajador(upper(apmaterno), nombre);