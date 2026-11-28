-- =====================================================================
-- CONSULTAS DA APRESENTAÇÃO (ordem do pitch)
-- Como usar no Letos: selecione o texto de UMA consulta (do SELECT ou WITH até o ponto e vírgula)
-- e aperte F9. As linhas que começam com -- são só comentários e não são executadas.
-- Todas usam IDEB 2023 da rede pública (cod_rede = 4).
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1) CONTAGEM DAS TABELAS
-- ---------------------------------------------------------------------
-- Pergunta ao banco: quantas linhas existem em cada tabela?
-- Serve para provar que o banco foi carregado.
-- Resultado esperado: municipio 5571 | escola 137914 | infraestrutura_escola 137914 | ideb_municipio 40682.

SELECT 'municipio' AS tabela, COUNT(*) AS linhas FROM municipio
UNION ALL SELECT 'escola',                COUNT(*) FROM escola
UNION ALL SELECT 'infraestrutura_escola', COUNT(*) FROM infraestrutura_escola
UNION ALL SELECT 'ideb_municipio',        COUNT(*) FROM ideb_municipio;


-- ---------------------------------------------------------------------
-- 2) PERGUNTA 3 - LABORATÓRIO DE INFORMÁTICA x IDEB
-- ---------------------------------------------------------------------
-- Municípios com mais escolas com laboratório de informática têm IDEB maior?
-- Separa os municípios em 3 grupos (nenhuma escola, até 50%, mais de 50%) e tira a média do IDEB de cada grupo.
-- Resultado esperado: 6 linhas. Anos finais: 4,32 -> 4,72 -> 5,08. Anos iniciais: 5,22 -> 5,75 -> 6,31.
-- Cuidado: mostra associação, não prova causa (municípios ricos podem ter as duas coisas).

SELECT e.nome AS etapa,
       CASE WHEN v.pct_lab_informatica = 0  THEN 'a) nenhuma escola'
            WHEN v.pct_lab_informatica <= 50 THEN 'b) até 50% das escolas'
            ELSE 'c) mais de 50% das escolas' END AS escolas_com_lab_informatica,
       COUNT(*)            AS municipios,
       ROUND(AVG(d.ideb), 2) AS ideb_medio
FROM ideb_municipio d
JOIN etapa e ON e.cod_etapa = d.cod_etapa
JOIN vw_infra_municipio v ON v.cod_municipio = d.cod_municipio AND v.cod_rede = d.cod_rede AND v.ano = d.ano
WHERE d.cod_etapa IN (1, 2) AND d.cod_rede = 4 AND d.ano = 2023 AND d.ideb IS NOT NULL
GROUP BY e.cod_etapa, e.nome, 2
ORDER BY e.cod_etapa, 2;


-- ---------------------------------------------------------------------
-- 3) PERGUNTA 1 - SÓ A METADE MAIS POBRE DOS MUNICÍPIOS
-- ---------------------------------------------------------------------
-- Entre os municípios com PIB per capita abaixo da mediana, quem tem mais infraestrutura tem IDEB maior?
-- Mais infraestrutura = laboratório de informática e banda larga em pelo menos 50% das escolas (anos finais, rede pública).
-- Resultado esperado: 2 linhas. Mais infraestrutura: 367 municípios, IDEB 4,84. Menos infraestrutura: 2324 municípios, IDEB 4,46.

WITH base AS (
    SELECT d.cod_municipio, d.ideb, v.pct_lab_informatica, v.pct_banda_larga,
           p.pib_mil_reais * 1000.0 / pop.populacao AS pib_per_capita     -- PIB 2023 / população 2022
    FROM ideb_municipio d
    JOIN vw_infra_municipio v ON v.cod_municipio = d.cod_municipio AND v.cod_rede = d.cod_rede AND v.ano = d.ano
    JOIN pib_municipio p      ON p.cod_municipio = d.cod_municipio AND p.ano = 2023
    JOIN populacao_municipio pop ON pop.cod_municipio = d.cod_municipio AND pop.ano = 2022
    WHERE d.cod_etapa = 2 AND d.cod_rede = 4 AND d.ano = 2023 AND d.ideb IS NOT NULL
),
metades AS (
    SELECT *, NTILE(2) OVER (ORDER BY pib_per_capita) AS metade_renda   -- 1 = abaixo da mediana
    FROM base
)
SELECT CASE WHEN pct_lab_informatica >= 50 AND pct_banda_larga >= 50
            THEN 'Mais infraestrutura' ELSE 'Menos infraestrutura' END AS grupo,
       COUNT(*)            AS municipios,
       ROUND(AVG(ideb), 2) AS ideb_medio
FROM metades
WHERE metade_renda = 1
GROUP BY 1;


-- ---------------------------------------------------------------------
-- 4) PERGUNTA 4 - MUNICÍPIOS QUE FOGEM DA REGRA
-- ---------------------------------------------------------------------
-- Quais municípios têm pouca infraestrutura (índice abaixo de 30%) mas IDEB acima da média da sua região?
-- Índice = média de 5 percentuais: biblioteca, internet, banda larga, lab. de informática e lab. de ciências.
-- Resultado esperado: 20 linhas. Topo: Betânia (PE) 6,4 | Panelas (PE) 6,4 | Feliz Deserto (AL) 5,9 | Vargem Grande (MA) 5,8. Média do Nordeste: 4,41.
-- Mostrar só as primeiras linhas e dizer que são 20 no total.

WITH base AS (
    SELECT m.cod_municipio, m.nome AS municipio, es.sigla AS uf, r.nome AS regiao,
           v.n_escolas, d.ideb,
           (v.pct_biblioteca + v.pct_internet + v.pct_banda_larga
            + v.pct_lab_informatica + v.pct_lab_ciencias) / 5.0 AS indice_infra,
           AVG(d.ideb) OVER (PARTITION BY r.cod_regiao) AS ideb_medio_regiao
    FROM ideb_municipio d
    JOIN municipio m ON m.cod_municipio = d.cod_municipio
    JOIN estado es   ON es.cod_uf = m.cod_uf
    JOIN regiao r    ON r.cod_regiao = es.cod_regiao
    JOIN vw_infra_municipio v ON v.cod_municipio = d.cod_municipio AND v.cod_rede = d.cod_rede AND v.ano = d.ano
    WHERE d.cod_etapa = 2 AND d.cod_rede = 4 AND d.ano = 2023 AND d.ideb IS NOT NULL
)
SELECT municipio, uf, regiao, n_escolas,
       ROUND(indice_infra, 1)       AS indice_infra,
       ideb,
       ROUND(ideb_medio_regiao, 2)  AS ideb_medio_regiao
FROM base
WHERE indice_infra < 30 AND ideb > ideb_medio_regiao
ORDER BY ideb - ideb_medio_regiao DESC
LIMIT 20;


-- ---------------------------------------------------------------------
-- 5) PERGUNTA 2 - RESERVA: TRÊS FAIXAS DE RENDA
-- ---------------------------------------------------------------------
-- Separando os municípios em 3 faixas de renda (1 = mais pobres, 2 = meio, 3 = mais ricos), qual item mais acompanha o IDEB?
-- Compara o IDEB de quem tem o item em pelo menos 50% das escolas com o de quem tem menos.
-- Resultado esperado: 12 linhas. O IDEB é maior onde o item existe, nas 3 faixas e nos 4 itens.
-- Destacar o laboratório de informática. O de ciências tem poucos municípios no grupo 'com item'.

WITH base AS (
    SELECT d.cod_municipio, d.ideb,
           v.pct_biblioteca, v.pct_banda_larga, v.pct_lab_informatica, v.pct_lab_ciencias,
           NTILE(3) OVER (ORDER BY p.pib_mil_reais * 1000.0 / pop.populacao) AS faixa_renda
    FROM ideb_municipio d
    JOIN vw_infra_municipio v ON v.cod_municipio = d.cod_municipio AND v.cod_rede = d.cod_rede AND v.ano = d.ano
    JOIN pib_municipio p      ON p.cod_municipio = d.cod_municipio AND p.ano = 2023
    JOIN populacao_municipio pop ON pop.cod_municipio = d.cod_municipio AND pop.ano = 2022
    WHERE d.cod_etapa = 2 AND d.cod_rede = 4 AND d.ano = 2023 AND d.ideb IS NOT NULL
)
SELECT faixa_renda, 'Biblioteca' AS item,
       ROUND(AVG(CASE WHEN pct_biblioteca >= 50 THEN ideb END), 2) AS ideb_com_item,
       ROUND(AVG(CASE WHEN pct_biblioteca <  50 THEN ideb END), 2) AS ideb_sem_item
FROM base GROUP BY faixa_renda
UNION ALL
SELECT faixa_renda, 'Banda larga',
       ROUND(AVG(CASE WHEN pct_banda_larga >= 50 THEN ideb END), 2),
       ROUND(AVG(CASE WHEN pct_banda_larga <  50 THEN ideb END), 2)
FROM base GROUP BY faixa_renda
UNION ALL
SELECT faixa_renda, 'Laboratório de informática',
       ROUND(AVG(CASE WHEN pct_lab_informatica >= 50 THEN ideb END), 2),
       ROUND(AVG(CASE WHEN pct_lab_informatica <  50 THEN ideb END), 2)
FROM base GROUP BY faixa_renda
UNION ALL
SELECT faixa_renda, 'Laboratório de ciências',
       ROUND(AVG(CASE WHEN pct_lab_ciencias >= 50 THEN ideb END), 2),
       ROUND(AVG(CASE WHEN pct_lab_ciencias <  50 THEN ideb END), 2)
FROM base GROUP BY faixa_renda
ORDER BY faixa_renda, item;
