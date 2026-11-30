BEGIN;
CREATE SCHEMA IF NOT EXISTS dw_floco;
CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;
SET LOCAL search_path TO dw_floco, public;

CREATE TABLE dw_floco.dim_tempo (
    sk_tempo integer PRIMARY KEY,
    data date NOT NULL UNIQUE,
    dia smallint NOT NULL CHECK (dia = extract(day FROM data)),
    mes smallint NOT NULL CHECK (mes = extract(month FROM data)),
    nome_mes varchar(10) NOT NULL,
    trimestre smallint NOT NULL CHECK (trimestre = extract(quarter FROM data)),
    semestre smallint NOT NULL CHECK (semestre = (mes - 1) / 6 + 1),
    ano smallint NOT NULL CHECK (ano = extract(year FROM data)),
    dia_semana smallint NOT NULL CHECK (dia_semana = extract(dow FROM data) + 1),
    nome_dia_semana varchar(15) NOT NULL,
    fim_de_semana boolean NOT NULL CHECK (fim_de_semana = (dia_semana IN (1,7))),
    CONSTRAINT ck_tempo_chave CHECK (sk_tempo = ano * 10000 + mes * 100 + dia)
);

CREATE TABLE dw_floco.dim_cliente (
    sk_cliente serial PRIMARY KEY,
    id_cliente bigint NOT NULL,
    nome varchar(100) NOT NULL,
    sexo varchar(15) NOT NULL,
    faixa_etaria varchar(15) NOT NULL,
    bairro varchar(60) NOT NULL,
    cidade varchar(60) NOT NULL,
    uf char(2) NOT NULL,
    data_cadastro date NOT NULL,
    versao smallint NOT NULL CHECK (versao > 0),
    data_inicio_vigencia date NOT NULL,
    data_fim_vigencia date NOT NULL,
    atual boolean NOT NULL,
    CONSTRAINT uq_cliente_versao UNIQUE (id_cliente, versao),
    CONSTRAINT ck_cliente_vigencia CHECK (data_inicio_vigencia <= data_fim_vigencia AND atual = (data_fim_vigencia = DATE '9999-12-31')),
    CONSTRAINT ex_cliente_vigencia EXCLUDE USING gist (id_cliente WITH =, daterange(data_inicio_vigencia, data_fim_vigencia, '[]') WITH &&)
);

CREATE TABLE dw_floco.dim_departamento (
    sk_departamento serial PRIMARY KEY,
    nome varchar(20) NOT NULL UNIQUE
);

CREATE TABLE dw_floco.dim_categoria (
    sk_categoria serial PRIMARY KEY,
    nome varchar(60) NOT NULL UNIQUE,
    sk_departamento integer NOT NULL REFERENCES dim_departamento(sk_departamento)
);
CREATE INDEX ix_dim_categoria_sk_departamento ON dw_floco.dim_categoria (sk_departamento);

CREATE TABLE dw_floco.dim_item (
    sk_item serial PRIMARY KEY,
    id_item bigint NOT NULL UNIQUE,
    codigo varchar(10) NOT NULL,
    nome varchar(80) NOT NULL,
    duracao_meses smallint NOT NULL CHECK (duracao_meses >= 0),
    preco_tabela numeric(10,2) NOT NULL CHECK (preco_tabela >= 0),
    sk_categoria integer NOT NULL REFERENCES dim_categoria(sk_categoria)
);
CREATE INDEX ix_dim_item_sk_categoria ON dw_floco.dim_item (sk_categoria);

CREATE TABLE dw_floco.dim_estado (
    sk_estado serial PRIMARY KEY,
    uf char(2) NOT NULL UNIQUE,
    nome_estado varchar(30) NOT NULL,
    regiao varchar(15) NOT NULL
);

CREATE TABLE dw_floco.dim_cidade (
    sk_cidade serial PRIMARY KEY,
    nome varchar(60) NOT NULL,
    sk_estado integer NOT NULL REFERENCES dim_estado(sk_estado),
    CONSTRAINT uq_cidade_estado UNIQUE (nome, sk_estado)
);
CREATE INDEX ix_dim_cidade_sk_estado ON dw_floco.dim_cidade (sk_estado);

CREATE TABLE dw_floco.dim_unidade (
    sk_unidade serial PRIMARY KEY,
    id_unidade bigint NOT NULL UNIQUE,
    nome varchar(60) NOT NULL,
    bairro varchar(60) NOT NULL,
    sk_cidade integer NOT NULL REFERENCES dim_cidade(sk_cidade)
);
CREATE INDEX ix_dim_unidade_sk_cidade ON dw_floco.dim_unidade (sk_cidade);

CREATE TABLE dw_floco.fato_matricula (
    sk_fato bigserial PRIMARY KEY,
    sk_tempo integer NOT NULL REFERENCES dim_tempo(sk_tempo),
    sk_cliente integer NOT NULL REFERENCES dim_cliente(sk_cliente),
    sk_item integer NOT NULL REFERENCES dim_item(sk_item),
    sk_unidade integer NOT NULL REFERENCES dim_unidade(sk_unidade),
    id_matricula bigint NOT NULL,
    id_item_matricula bigint NOT NULL UNIQUE,
    forma_pagamento varchar(15) NOT NULL CHECK (forma_pagamento IN ('DINHEIRO','PIX','CARTAO_DEBITO','CARTAO_CREDITO','BOLETO','NAO_INFORMADO')),
    quantidade integer NOT NULL CHECK (quantidade > 0),
    valor_bruto numeric(12,2) NOT NULL CHECK (valor_bruto >= 0),
    valor_desconto numeric(12,2) NOT NULL CHECK (valor_desconto BETWEEN 0 AND valor_bruto),
    valor_liquido numeric(12,2) NOT NULL CHECK (valor_liquido = valor_bruto - valor_desconto)
);
CREATE INDEX ix_fato_matricula_sk_tempo ON dw_floco.fato_matricula (sk_tempo);
CREATE INDEX ix_fato_matricula_sk_cliente ON dw_floco.fato_matricula (sk_cliente);
CREATE INDEX ix_fato_matricula_sk_item ON dw_floco.fato_matricula (sk_item);
CREATE INDEX ix_fato_matricula_sk_unidade ON dw_floco.fato_matricula (sk_unidade);

CREATE UNIQUE INDEX uq_cliente_atual ON dw_floco.dim_cliente (id_cliente) WHERE atual;
CREATE INDEX ix_fato_matricula_origem ON dw_floco.fato_matricula (id_matricula);

COMMIT;
