-- 1 /CREATES

CREATE SCHEMA liga;

CREATE TYPE liga.posicao_enum AS ENUM (
    'ALA',
    'FIXO',
    'PIVO',
    'GOLEIRO'
);

CREATE TYPE liga.status_partida_enum AS ENUM (
    'REALIZADA',
    'AGENDADA',
    'ADIADA',
    'CANCELADA'
);

CREATE TABLE liga.times (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(100) UNIQUE NOT NULL,
    cidade VARCHAR(80) NOT NULL,
    data_fundacao DATE,
    ativo BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE liga.jogadores (
    id SERIAL PRIMARY KEY,
    nome VARCHAR(120) NOT NULL,
    camisa SMALLINT NOT NULL CHECK (camisa BETWEEN 1 AND 99),
    posicao liga.posicao_enum NOT NULL DEFAULT 'ALA',
    data_nascimento DATE,
    time_id INTEGER NOT NULL,

    CONSTRAINT fk_jogador_time
        FOREIGN KEY (time_id)
        REFERENCES liga.times(id),

    UNIQUE (time_id, camisa)
);

CREATE TABLE liga.partidas (
    id SERIAL PRIMARY KEY,
    rodada INTEGER NOT NULL CHECK (rodada > 0),
    data_partida DATE NOT NULL,
    local_jogo VARCHAR(100),
    status liga.status_partida_enum NOT NULL DEFAULT 'AGENDADA',
    time_mandante_id INTEGER NOT NULL,
    time_visitante_id INTEGER NOT NULL,

    CONSTRAINT fk_time_mandante_id
        FOREIGN KEY (time_mandante_id)
        REFERENCES liga.times(id),

    CONSTRAINT fk_time_visitante_id
        FOREIGN KEY (time_visitante_id)
        REFERENCES liga.times(id),

    CONSTRAINT ck_times_diferentes
        CHECK (time_mandante_id <> time_visitante_id)
);

----------------------------------------------------------------------------------
-- 2 /ALTERAÇÕES

ALTER TABLE liga.partidas
ADD COLUMN gols_mandante SMALLINT CHECK (gols_mandante >= 0),
ADD COLUMN gols_visitante SMALLINT CHECK (gols_visitante >= 0);

--2.2 a 2.3 /INSERTS

INSERT INTO liga.times
(nome, cidade, data_fundacao)
VALUES
('Unidos da Vila', 'Cataguases', '2012-03-10'),
('Estrela do Norte', 'Leopoldina', '2015-07-22'),
('Real Cataguases', 'Cataguases', '2009-11-05'),
('Atlético Industrial', 'Visconde do Rio Branco', '2018-02-14'),
('Garra Futsal', 'Ubá', '2020-05-30'),
('Sporting Bairro Novo', 'Leopoldina', NULL)


INSERT INTO liga.partidas
(rodada, data_partida, local_jogo, status, time_mandante_id, time_visitante_id, gols_mandante, gols_visitante)

VALUES
(1, '2026-08-01', 'Ginásio Municipal', 'REALIZADA',
 (SELECT id FROM liga.times WHERE nome = 'Unidos da Vila'),
 (SELECT id FROM liga.times WHERE nome = 'Sporting Bairro Novo'),
 3, 1),

(1, '2026-08-01', 'Quadra da Estrela', 'REALIZADA',
 (SELECT id FROM liga.times WHERE nome = 'Estrela do Norte'),
 (SELECT id FROM liga.times WHERE nome = 'Garra Futsal'),
 2, 2),

(1, '2026-08-01', 'Arena Real', 'REALIZADA',
 (SELECT id FROM liga.times WHERE nome = 'Real Cataguases'),
 (SELECT id FROM liga.times WHERE nome = 'Atlético Industrial'),
 4, 0),

(2, '2026-08-08', 'Quadra do Garra', 'REALIZADA',
 (SELECT id FROM liga.times WHERE nome = 'Garra Futsal'),
 (SELECT id FROM liga.times WHERE nome = 'Unidos da Vila'),
 1, 3),

(2, '2026-08-08', 'Quadra Bairro Novo', 'REALIZADA',
 (SELECT id FROM liga.times WHERE nome = 'Sporting Bairro Novo'),
 (SELECT id FROM liga.times WHERE nome = 'Atlético Industrial'),
 2, 2),

(2, '2026-08-08', 'Arena Real', 'REALIZADA',
 (SELECT id FROM liga.times WHERE nome = 'Real Cataguases'),
 (SELECT id FROM liga.times WHERE nome = 'Estrela do Norte'),
 3, 1),

(3, '2026-08-15', 'Ginásio Municipal', 'REALIZADA',
 (SELECT id FROM liga.times WHERE nome = 'Unidos da Vila'),
 (SELECT id FROM liga.times WHERE nome = 'Atlético Industrial'),
 2, 2),

(3, '2026-08-15', 'Quadra do Garra', 'REALIZADA',
 (SELECT id FROM liga.times WHERE nome = 'Garra Futsal'),
 (SELECT id FROM liga.times WHERE nome = 'Real Cataguases'),
 0, 1),

(3, '2026-08-15', 'Quadra da Estrela', 'ADIADA',
 (SELECT id FROM liga.times WHERE nome = 'Estrela do Norte'),
 (SELECT id FROM liga.times WHERE nome = 'Sporting Bairro Novo'),
 NULL, NULL);

--2.4 /CONSULTAS  (Quantidade de times e partidas)

SELECT
    (SELECT COUNT(*) FROM liga.times) AS quantidade_times,
    (SELECT COUNT(*) FROM liga.partidas) AS quantidade_partidas;
	
-- 2.5 /INSERTS NEW PLAYERS AND TRANSFER PLAYERS

INSERT INTO liga.jogadores (nome,camisa,posicao,data_nascimento,time_id)
VALUES
(
    'Rafael Moreira',1, 'GOLEIRO','1995-04-12',(SELECT id FROM liga.times WHERE nome = 'Unidos da Vila') --select para infomar o time por subconsulta
),
(
	'Diego Alves',10, 'PIVO','1998-09-30',(SELECT id FROM liga.times WHERE nome = 'Unidos da Vila')  --select para infomar o time por subconsulta
);

-- 3 / VIEW com JOIN

CREATE VIEW liga.vw_tabela_jogos AS
SELECT
    p.rodada,
    TO_CHAR(p.data_partida, 'DD/MM/YYYY') AS data,   		-- Formatar a data para DD/MM/AAAA
    tm.nome AS mandante,   									-- Nome do time mandante
    CASE			 										-- Montar o placar ou mostrar - quando não existir
        WHEN p.gols_mandante IS NULL
          OR p.gols_visitante IS NULL
        THEN '-'
        ELSE
            p.gols_mandante::TEXT || ' x ' ||
            p.gols_visitante::TEXT
    END AS placar,
    tv.nome AS visitante,	 								-- Nome do time visitante
    p.local_jogo AS local,
    p.status
	
FROM liga.partidas AS p
INNER JOIN liga.times AS tm									-- Relacionamento com o time mandante
    ON p.time_mandante_id = tm.id
	
INNER JOIN liga.times AS tv									-- Relacionamento com o time visitante
    ON p.time_visitante_id = tv.id
ORDER BY p.data_partida, p.id;

-- 4 / CLASSIFICACAO AUTOMATICA COM FUNCAO E TRIGGER

-- 4.1./CRIAR A TABELA CLASSIFICACAO

CREATE TABLE liga.classificacao (
    time_id INTEGER PRIMARY KEY REFERENCES liga.times(id),
    jogos INTEGER NOT NULL DEFAULT 0,
    vitorias INTEGER NOT NULL DEFAULT 0,
    empates INTEGER NOT NULL DEFAULT 0,
    derrotas INTEGER NOT NULL DEFAULT 0,
    gols_pro INTEGER NOT NULL DEFAULT 0,
    gols_contra INTEGER NOT NULL DEFAULT 0,
    pontos INTEGER NOT NULL DEFAULT 0,
    data_atualizacao TIMESTAMP NOT NULL DEFAULT NOW()
);

-- 4.2. CARGA INICIAL DA CLASSIFICACAO

INSERT INTO liga.classificacao (time_id)
SELECT id
FROM liga.times;

-- Conferir a carga inicial
SELECT *
FROM liga.classificacao;

-- 4.3. CRIAR A FUNCAO QUE ATUALIZA A CLASSIFICACAO

CREATE OR REPLACE FUNCTION liga.fn_atualiza_classificacao()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    pontos_mandante INTEGER := 0;
    pontos_visitante INTEGER := 0;

    vitoria_mandante INTEGER := 0;
    vitoria_visitante INTEGER := 0;

    empate_mandante INTEGER := 0;
    empate_visitante INTEGER := 0;

    derrota_mandante INTEGER := 0;
    derrota_visitante INTEGER := 0;

BEGIN

    -- Verificar se os times e o placar foram informados
    IF NEW.time_mandante_id IS NULL
       OR NEW.time_visitante_id IS NULL
       OR NEW.gols_mandante IS NULL
       OR NEW.gols_visitante IS NULL THEN

        RETURN NEW;
    END IF;

    -- Verificar o resultado da partida
    IF NEW.gols_mandante > NEW.gols_visitante THEN

        pontos_mandante := 3;
        vitoria_mandante := 1;
        derrota_visitante := 1;

    ELSIF NEW.gols_mandante < NEW.gols_visitante THEN

        pontos_visitante := 3;
        vitoria_visitante := 1;
        derrota_mandante := 1;

    ELSE

        pontos_mandante := 1;
        pontos_visitante := 1;
        empate_mandante := 1;
        empate_visitante := 1;

    END IF;


    -- Atualizar a classificacao do mandante
    UPDATE liga.classificacao
    SET
        jogos = jogos + 1,
        vitorias = vitorias + vitoria_mandante,
        empates = empates + empate_mandante,
        derrotas = derrotas + derrota_mandante,
        gols_pro = gols_pro + NEW.gols_mandante,
        gols_contra = gols_contra + NEW.gols_visitante,
        pontos = pontos + pontos_mandante,
        data_atualizacao = NOW()
    WHERE time_id = NEW.time_mandante_id;


    -- Atualizar a classificacao do visitante
    UPDATE liga.classificacao
    SET
        jogos = jogos + 1,
        vitorias = vitorias + vitoria_visitante,
        empates = empates + empate_visitante,
        derrotas = derrotas + derrota_visitante,
        gols_pro = gols_pro + NEW.gols_visitante,
        gols_contra = gols_contra + NEW.gols_mandante,
        pontos = pontos + pontos_visitante,
        data_atualizacao = NOW()
    WHERE time_id = NEW.time_visitante_id;
    RETURN NEW;
END;
$$;


-- 4.4. CRIAR O TRIGGER

CREATE TRIGGER trg_atualiza_classificacao
AFTER INSERT ON liga.partidas
FOR EACH ROW
EXECUTE FUNCTION liga.fn_atualiza_classificacao();


-- 4.5. INSERIR AS PARTIDAS DE TESTE

INSERT INTO liga.partidas
(
    rodada,
    data_partida,
    local_jogo,
    status,
    time_mandante_id,
    time_visitante_id,
    gols_mandante,
    gols_visitante
)
VALUES

-- Unidos da Vila 2 x 0 Real Cataguases
(
    4, '2026-08-22', 'Ginásio Municipal', 'REALIZADA',
    (SELECT id FROM liga.times WHERE nome = 'Unidos da Vila'),
    (SELECT id FROM liga.times WHERE nome = 'Real Cataguases'),
    2, 0
),

-- Estrela do Norte 3 x 1 Atlético Industrial
(
    4, '2026-08-22', 'Quadra da Estrela', 'REALIZADA',
    (SELECT id FROM liga.times WHERE nome = 'Estrela do Norte'),
    (SELECT id FROM liga.times WHERE nome = 'Atlético Industrial'),
    3, 1
),

-- Garra Futsal 2 x 2 Sporting Bairro Novo
(
    4, '2026-08-22', 'Quadra do Garra', 'REALIZADA',
    (SELECT id FROM liga.times WHERE nome = 'Garra Futsal'),
    (SELECT id FROM liga.times WHERE nome = 'Sporting Bairro Novo'),
    2, 2
),

-- Unidos da Vila 1 x 2 Estrela do Norte
(
    5, '2026-08-29', 'Ginásio Municipal', 'REALIZADA',
    (SELECT id FROM liga.times WHERE nome = 'Unidos da Vila'),
    (SELECT id FROM liga.times WHERE nome = 'Estrela do Norte'),
    1, 2
),

-- Real Cataguases 5 x 1 Sporting Bairro Novo
(
    5, '2026-08-29', 'Arena Real', 'REALIZADA',
    (SELECT id FROM liga.times WHERE nome = 'Real Cataguases'),
    (SELECT id FROM liga.times WHERE nome = 'Sporting Bairro Novo'),
    5, 1
),

-- Atlético Industrial x Garra Futsal sem placar
(
    5, '2026-08-29', 'Quadra do Industrial', 'AGENDADA',
    (SELECT id FROM liga.times WHERE nome = 'Atlético Industrial'),
    (SELECT id FROM liga.times WHERE nome = 'Garra Futsal'),
    NULL, NULL
);


-- 4.6. CONSULTAR A CLASSIFICACAO COM JOIN

SELECT
    t.nome,
    c.jogos,
    c.vitorias,
    c.empates,
    c.derrotas,
    c.gols_pro,
    c.gols_contra,
    (c.gols_pro - c.gols_contra) AS saldo_gols,
    c.pontos
FROM liga.classificacao AS c
INNER JOIN liga.times AS t
ON c.time_id = t.id
ORDER BY
    c.pontos DESC,
    saldo_gols DESC,
    c.gols_pro DESC;


-- 4.7. SOMAR AS ESTATISTICAS DA CLASSIFICACAO

SELECT
    SUM(jogos) AS total_jogos,
    SUM(vitorias) AS total_vitorias,
    SUM(empates) AS total_empates,
    SUM(derrotas) AS total_derrotas,
    SUM(gols_pro) AS total_gols_pro,
    SUM(gols_contra) AS total_gols_contra,
    SUM(pontos) AS total_pontos
FROM liga.classificacao;

/*
O total de vitorias e igual ao total de derrotas porque
toda vitoria de um time representa uma derrota do adversario.

O total de gols pro e igual ao total de gols contra porque
os gols marcados por um time sao sofridos pelo adversario.

O total de jogos e o dobro do numero de partidas consideradas
porque cada partida envolve dois times.
*/


-- 4.8. CONSULTA COM GROUP BY POR RODADA

SELECT
    rodada,
    COUNT(*) AS quantidade_partidas,
    COUNT(gols_mandante) AS partidas_com_placar,
    SUM(
        COALESCE(gols_mandante, 0) +
        COALESCE(gols_visitante, 0)
    ) AS total_gols

FROM liga.partidas
GROUP BY rodada
ORDER BY rodada;

/*
COUNT(*) conta todas as linhas da tabela, mesmo quando
existem valores NULL.

COUNT(coluna) conta somente as linhas em que aquela coluna
nao possui valor NULL.
*/


-- 9. EXPLICACAO SOBRE UPDATE E DELETE

/*
Se uma partida sofrer UPDATE ou DELETE, a classificacao
nao sera atualizada automaticamente, pois o trigger criado
executa somente depois de INSERT.

Para manter a classificacao correta, seria necessario criar
triggers para UPDATE e DELETE, revertendo os dados anteriores
e aplicando os novos resultados, ou recalcular toda a
classificacao a partir das partidas consideradas.
*/