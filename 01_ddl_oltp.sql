BEGIN;
CREATE SCHEMA IF NOT EXISTS oltp;
SET LOCAL search_path TO oltp, public;

CREATE TABLE oltp.pessoa (
    id bigserial PRIMARY KEY,
    tipo_pessoa varchar(20) NOT NULL CHECK (tipo_pessoa IN ('CLIENTE','FUNCIONARIO')),
    nome varchar(100) NOT NULL,
    cpf varchar(14) NOT NULL UNIQUE,
    email varchar(100),
    telefone varchar(20),
    data_nascimento date,
    sexo varchar(10) CHECK (sexo IN ('MASCULINO','FEMININO')),
    logradouro varchar(120),
    numero varchar(10),
    bairro varchar(60),
    cidade varchar(60),
    uf varchar(2),
    cep varchar(9)
);

CREATE TABLE oltp.cliente (
    id bigint PRIMARY KEY REFERENCES pessoa(id),
    data_cadastro date NOT NULL
);

CREATE TABLE oltp.unidade (
    id bigserial PRIMARY KEY,
    nome varchar(60) NOT NULL,
    cnpj varchar(18) NOT NULL UNIQUE,
    data_inauguracao date,
    logradouro varchar(120),
    numero varchar(10),
    bairro varchar(60),
    cidade varchar(60),
    uf varchar(2),
    cep varchar(9)
);

CREATE TABLE oltp.funcionario (
    id bigint PRIMARY KEY REFERENCES pessoa(id),
    cargo varchar(20) NOT NULL CHECK (cargo IN ('ATENDENTE','INSTRUTOR','GERENTE')),
    salario numeric(10,2) CHECK (salario >= 0),
    data_admissao date,
    unidade_id bigint NOT NULL REFERENCES unidade(id)
);
CREATE INDEX ix_funcionario_unidade_id ON oltp.funcionario (unidade_id);

CREATE TABLE oltp.categoria (
    id bigserial PRIMARY KEY,
    nome varchar(60) NOT NULL UNIQUE
);

CREATE TABLE oltp.item (
    id bigserial PRIMARY KEY,
    codigo varchar(10) NOT NULL UNIQUE,
    nome varchar(80) NOT NULL,
    tipo varchar(10) NOT NULL CHECK (tipo IN ('PLANO','SERVICO','PRODUTO')),
    preco numeric(10,2) NOT NULL CHECK (preco >= 0),
    duracao_meses integer CHECK (duracao_meses > 0),
    ativo boolean NOT NULL DEFAULT true,
    categoria_id bigint NOT NULL REFERENCES categoria(id)
);
CREATE INDEX ix_item_categoria_id ON oltp.item (categoria_id);

CREATE TABLE oltp.matricula (
    id bigserial PRIMARY KEY,
    data_matricula date NOT NULL,
    status varchar(10) NOT NULL CHECK (status IN ('ATIVA','ENCERRADA','CANCELADA')),
    cliente_id bigint NOT NULL REFERENCES cliente(id),
    unidade_id bigint NOT NULL REFERENCES unidade(id),
    vendedor_id bigint  REFERENCES funcionario(id)
);
CREATE INDEX ix_matricula_cliente_id ON oltp.matricula (cliente_id);
CREATE INDEX ix_matricula_unidade_id ON oltp.matricula (unidade_id);
CREATE INDEX ix_matricula_vendedor_id ON oltp.matricula (vendedor_id);

CREATE TABLE oltp.item_matricula (
    id bigserial PRIMARY KEY,
    matricula_id bigint NOT NULL REFERENCES matricula(id),
    item_id bigint NOT NULL REFERENCES item(id),
    quantidade integer NOT NULL CHECK (quantidade > 0),
    valor_unitario numeric(10,2) NOT NULL CHECK (valor_unitario >= 0),
    desconto numeric(10,2) CHECK (desconto >= 0 AND desconto <= quantidade * valor_unitario),
    CONSTRAINT ck_item_bruto_dw CHECK (quantidade * valor_unitario <= 9999999999.99)
);
CREATE INDEX ix_item_matricula_matricula_id ON oltp.item_matricula (matricula_id);
CREATE INDEX ix_item_matricula_item_id ON oltp.item_matricula (item_id);

CREATE TABLE oltp.pagamento (
    id bigserial PRIMARY KEY,
    matricula_id bigint NOT NULL UNIQUE REFERENCES matricula(id),
    data_pagamento date NOT NULL,
    valor_pago numeric(10,2) NOT NULL CHECK (valor_pago >= 0),
    forma_pagamento varchar(15) CHECK (forma_pagamento IN ('DINHEIRO','PIX','CARTAO_DEBITO','CARTAO_CREDITO','BOLETO')),
    parcelas integer NOT NULL DEFAULT 1 CHECK (parcelas >= 1)
);

COMMIT;
