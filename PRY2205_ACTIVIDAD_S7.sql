CREATE OR REPLACE SYNONYM trab FOR TRABAJADOR;
CREATE OR REPLACE SYNONYM bono_ant FOR BONO_ANTIGUEDAD;
CREATE OR REPLACE SYNONYM tickets FOR TICKETS_CONCIERTO;


SELECT
    t.numrut AS "RUT",
    INITCAP(t.nombre) || ' ' || INITCAP(t.appaterno) || ' ' || INITCAP(t.apmaterno) AS "NOMBRE COMPLETO",
    TO_CHAR(t.sueldo_base, '$999G999G999') AS "SUELDO BASE",


    CASE
        WHEN tc.total_vendido IS NULL THEN 'No hay info'
        WHEN tc.total_vendido <= 50000 THEN TO_CHAR(0, '$999G999G999')
        WHEN tc.total_vendido > 50000 AND tc.total_vendido <= 100000 THEN TO_CHAR(ROUND(tc.total_vendido * 0.05), '$999G999G999')
        WHEN tc.total_vendido > 100000 THEN TO_CHAR(ROUND(tc.total_vendido * 0.07), '$999G999G999')
    END AS "BONIF. TICKET",


    TO_CHAR(
        CASE
            WHEN tc.total_vendido IS NULL THEN t.sueldo_base
            WHEN tc.total_vendido <= 50000 THEN t.sueldo_base
            WHEN tc.total_vendido > 50000 AND tc.total_vendido <= 100000 THEN t.sueldo_base + ROUND(tc.total_vendido * 0.05)
            WHEN tc.total_vendido > 100000 THEN t.sueldo_base + ROUND(tc.total_vendido * 0.07)
        END, '$999G999G999') AS "SIMUL. TICKET",


    ROUND(MONTHS_BETWEEN(SYSDATE, t.fecing) / 12) AS "AÑOS LABORAL",


    ROUND(ba.porcentaje * 100, 2) || '%' AS "% AUMENTO",

    TO_CHAR(ROUND(t.sueldo_base * (1 + ba.porcentaje)), '$999G999G999') AS "SIMUL. ANTIGUEDAD"

FROM
    trab t
    LEFT JOIN (
        SELECT
            numrut_t,
            SUM(monto_ticket) AS total_vendido
        FROM tickets
        GROUP BY numrut_t
    ) tc ON t.numrut = tc.numrut_t
    INNER JOIN bono_ant ba
        ON ROUND(MONTHS_BETWEEN(SYSDATE, t.fecing) / 12) BETWEEN ba.limite_inferior AND ba.limite_superior
    INNER JOIN ISAPRE i ON t.cod_isapre = i.cod_isapre

WHERE
    i.porc_descto_isapre > 4
    AND ROUND(MONTHS_BETWEEN(SYSDATE, t.fecnac) / 12) < 50

ORDER BY
    ROUND(t.sueldo_base * (1 + ba.porcentaje)) DESC,
    "NOMBRE COMPLETO" ASC;

DECLARE
    v_num NUMBER;
BEGIN
    FOR rec IN (
        SELECT
            t.numrut || '-' || t.dvrut AS rut_formateado,
            INITCAP(t.nombre) || ' ' || INITCAP(t.appaterno) || ' ' || INITCAP(t.apmaterno) AS nombre_completo,
            TO_CHAR(t.sueldo_base, '$999G999G999') AS sueldo_formateado,
            NVL(tc.num_tickets, 0) AS tickets_vendidos,
            INITCAP(t.direccion) AS direccion_trabajador,
            i.nombre_isapre AS isapre_nombre,
            TO_CHAR(NVL(tc.total_vendido, 0), '$999G999G999') AS monto_formateado,

   
            CASE
                WHEN tc.total_vendido IS NULL THEN 'No hay info'
                WHEN tc.total_vendido <= 50000 THEN TO_CHAR(0, '$999G999G999')
                WHEN tc.total_vendido > 50000 AND tc.total_vendido <= 100000 THEN TO_CHAR(ROUND(tc.total_vendido * 0.05), '$999G999G999')
                WHEN tc.total_vendido > 100000 THEN TO_CHAR(ROUND(tc.total_vendido * 0.07), '$999G999G999')
            END AS bonificacion_ticket,

      
            TO_CHAR(
                CASE
                    WHEN tc.total_vendido IS NULL THEN t.sueldo_base
                    WHEN tc.total_vendido <= 50000 THEN t.sueldo_base
                    WHEN tc.total_vendido > 50000 AND tc.total_vendido <= 100000 THEN t.sueldo_base + ROUND(tc.total_vendido * 0.05)
                    WHEN tc.total_vendido > 100000 THEN t.sueldo_base + ROUND(tc.total_vendido * 0.07)
                END, '$999G999G999') AS simulacion_ticket,


            TO_CHAR(ROUND(t.sueldo_base * (1 + ba.porcentaje)), '$999G999G999') AS simulacion_antiguedad,


            ROUND(t.sueldo_base * (1 + ba.porcentaje)) AS orden_antiguedad

        FROM
            trab t
            LEFT JOIN (
                SELECT
                    numrut_t,
                    SUM(monto_ticket) AS total_vendido,
                    COUNT(*) AS num_tickets
                FROM tickets
                GROUP BY numrut_t
            ) tc ON t.numrut = tc.numrut_t
            INNER JOIN bono_ant ba
                ON ROUND(MONTHS_BETWEEN(SYSDATE, t.fecing) / 12) BETWEEN ba.limite_inferior AND ba.limite_superior
            INNER JOIN ISAPRE i ON t.cod_isapre = i.cod_isapre

        WHERE
            i.porc_descto_isapre > 4
            AND ROUND(MONTHS_BETWEEN(SYSDATE, t.fecnac) / 12) < 50

        ORDER BY
            orden_antiguedad DESC,
            nombre_completo ASC
    )
    LOOP
        SELECT SEQ_DET_BONIF.NEXTVAL INTO v_num FROM DUAL;

        INSERT INTO DETALLE_BONIFICACIONES_TRABAJADOR (
            num,
            rut,
            nombre_trabajador,
            sueldo_base,
            num_ticket,
            direccion,
            sistema_salud,
            monto,
            bonif_x_ticket,
            simulacion_x_ticket,
            simulacion_antiguedad
        ) VALUES (
            v_num,
            rec.rut_formateado,
            rec.nombre_completo,
            rec.sueldo_formateado,
            rec.tickets_vendidos,
            rec.direccion_trabajador,
            rec.isapre_nombre,
            rec.monto_formateado,
            rec.bonificacion_ticket,
            rec.simulacion_ticket,
            rec.simulacion_antiguedad
        );
    END LOOP;

    COMMIT;
END;

---Caso 2

CREATE OR REPLACE SYNONYM asig_fam FOR ASIGNACION_FAMILIAR;
CREATE OR REPLACE SYNONYM bono_esc FOR BONO_ESCOLAR;
CREATE OR REPLACE SYNONYM tipo_trab FOR TIPO_TRABAJADOR;

CREATE OR REPLACE VIEW V_AUMENTOS_ESTUDIOS AS
SELECT
    t.numrut || '-' || t.dvrut AS "RUT",
    INITCAP(t.nombre) || ' ' || INITCAP(t.appaterno) || ' ' || INITCAP(t.apmaterno) AS "NOMBRE Y APELLIDOS",
    be.descrip AS "NIVEL EDUCACION",
    be.porc_bono || '%' AS "% BONO ESTUDIO",
    TO_CHAR(t.sueldo_base, '$999G999G999') AS "SUELDO ACTUAL",
    TO_CHAR(ROUND(t.sueldo_base * be.porc_bono / 100), '$999G999G999') AS "AUMENTO",
    TO_CHAR(ROUND(t.sueldo_base * (1 + be.porc_bono / 100)), '$999G999G999') AS "SIMULACION SUELDO"

FROM
    trab t
    INNER JOIN bono_esc be ON t.id_escolaridad_t = be.id_escolar
    INNER JOIN tipo_trab tt ON t.id_categoria_t = tt.id_categoria

WHERE
    (tt.desc_categoria = 'CAJERO'
    OR t.numrut IN (
        SELECT numrut_t
        FROM asig_fam
        GROUP BY numrut_t
        HAVING COUNT(*) IN (1, 2)
    ))

ORDER BY
    be.porc_bono ASC,
    "NOMBRE Y APELLIDOS" ASC;

SELECT * FROM V_AUMENTOS_ESTUDIOS;

CREATE INDEX IDX_TRABAJADOR_APMATERNO
ON TRABAJADOR(apmaterno);


CREATE INDEX IDX_TRABAJADOR_APMATERNO_UPPER
ON TRABAJADOR(UPPER(apmaterno));


SELECT
    T.NUMRUT AS RUT,
    T.APPATERNO || ' ' || T.APMATERNO || ' ' || T.NOMBRE AS "NOMBRE COMPLETO",
    I.NOMBRE_ISAPRE AS ISAPRE,
    I.PORC_DESCTO_ISAPRE AS "% DESCTO"
FROM
    TRABAJADOR T
    JOIN ISAPRE I ON(T.COD_ISAPRE = I.COD_ISAPRE)
WHERE
    T.APMATERNO = 'CASTILLO';


SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);


EXPLAIN PLAN FOR
SELECT
    T.NUMRUT AS RUT,
    T.APPATERNO || ' ' || T.APMATERNO || ' ' || T.NOMBRE AS "NOMBRE COMPLETO",
    I.NOMBRE_ISAPRE AS ISAPRE,
    I.PORC_DESCTO_ISAPRE AS "% DESCTO"
FROM
    TRABAJADOR T
    JOIN ISAPRE I ON(T.COD_ISAPRE = I.COD_ISAPRE)
WHERE
    UPPER(T.APMATERNO) = 'CASTILLO';

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);


BEGIN
    DBMS_STATS.GATHER_INDEX_STATS(
        ownname => USER,
        indname => 'IDX_TRABAJADOR_APMATERNO'
    );

    DBMS_STATS.GATHER_INDEX_STATS(
        ownname => USER,
        indname => 'IDX_TRABAJADOR_APMATERNO_UPPER'
    );
END;
