CREATE SCHEMA contabil;

CREATE TYPE contabil.tipo_conta_enum as ENUM('ATIVO','PASSIVO','PATRIMONIO_LIQUIDO','RECEITA','DESPESA');
CREATE TYPE contabil.natureza_conta_enum as ENUM('DEVEDORA','CREDORA');

CREATE TABLE contabil.plano_contas(
	id_plano_contas serial,
	codigo varchar(40) not null,
	nome_conta varchar(255) not null,
	tipo_conta contabil.tipo_conta_enum not null,
	natureza_conta contabil.natureza_conta_enum not null DEFAULT 'DEVEDORA',
	CONSTRAINT pk_plano_contas PRIMARY KEY(id_plano_contas)
);

CREATE TABLE contabil.lancamentos(
    id_lancamento serial,
    data_lancamento date NOT NULL,
    historico varchar(255),
    conta_debito_id integer,
    conta_credito_id integer,
    valor numeric(10,2) NOT NULL,
    CONSTRAINT pk_lancamentos PRIMARY KEY (id_lancamento),
    CONSTRAINT fk_conta_debito
        FOREIGN KEY (conta_debito_id)
        REFERENCES contabil.plano_contas(id_plano_contas)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_conta_credito
        FOREIGN KEY (conta_credito_id)
        REFERENCES contabil.plano_contas(id_plano_contas)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);


CREATE TABLE contabil.saldo_contas (
    conta_id SERIAL PRIMARY KEY,
    saldo NUMERIC (14,2) DEFAULT 0 NOT NULL,
    data_atualizacao TIMESTAMP DEFAULT now() NOT NULL,

    CONSTRAINT fk_saldo_contas
    FOREIGN KEY (id_conta)
    REFERENCES contabil.plano_contas (id_plano_contas)
);